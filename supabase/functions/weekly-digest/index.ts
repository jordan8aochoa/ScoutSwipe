// Supabase Edge Function: weekly-digest
//
// Runs every Monday via pg_cron (see migration 013).
// Sends each published athlete a push notification summarizing their weekly activity.
// Uses OneSignal. If not configured, logs and exits cleanly.
//
// Setup:
//   Set ONESIGNAL_APP_ID and ONESIGNAL_REST_API_KEY in Supabase project secrets.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: { "Access-Control-Allow-Origin": "*" } });
  }

  const oneSignalAppId = Deno.env.get("ONESIGNAL_APP_ID");
  const oneSignalKey   = Deno.env.get("ONESIGNAL_REST_API_KEY");

  if (!oneSignalAppId || !oneSignalKey) {
    console.log("OneSignal not configured — skipping weekly digest");
    return new Response(JSON.stringify({ ok: true, skipped: true }), {
      headers: { "Content-Type": "application/json" },
    });
  }

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  );

  // Get the start of the current week (Monday)
  const now = new Date();
  const dayOfWeek = now.getUTCDay(); // 0=Sun, 1=Mon...
  const daysToMonday = dayOfWeek === 0 ? 6 : dayOfWeek - 1;
  const weekStart = new Date(now);
  weekStart.setUTCDate(now.getUTCDate() - daysToMonday);
  weekStart.setUTCHours(0, 0, 0, 0);
  const weekStartStr = weekStart.toISOString().split("T")[0];

  // Fetch all published athletes
  const { data: athletes, error: athleteError } = await supabase
    .from("athlete_profiles")
    .select("id, user_id, first_name")
    .eq("is_published", true);

  if (athleteError || !athletes?.length) {
    console.log("No published athletes or error:", athleteError);
    return new Response(JSON.stringify({ ok: true, sent: 0 }), {
      headers: { "Content-Type": "application/json" },
    });
  }

  let sent = 0;

  for (const athlete of athletes) {
    // Get this week's engagement signals
    const { data: signals } = await supabase
      .from("engagement_signals")
      .select("signal_type, count")
      .eq("athlete_id", athlete.id)
      .eq("week_start", weekStartStr);

    const saves = signals?.filter(s => s.signal_type === "swipe_right").reduce((acc, s) => acc + s.count, 0) ?? 0;
    const views = signals?.filter(s => s.signal_type === "profile_view").reduce((acc, s) => acc + s.count, 0) ?? 0;

    // Only notify if they had at least some activity
    if (saves === 0 && views === 0) continue;

    let message = "";
    if (saves > 0 && views > 0) {
      message = `This week: ${saves} coach${saves === 1 ? "" : "es"} saved your profile and ${views} view${views === 1 ? "" : "s"} — keep it up, ${athlete.first_name}!`;
    } else if (saves > 0) {
      message = `${saves} coach${saves === 1 ? "" : "es"} saved your profile this week, ${athlete.first_name}. Scouts are watching!`;
    } else {
      message = `Your profile got ${views} view${views === 1 ? "" : "s"} this week, ${athlete.first_name}. Keep your profile up to date!`;
    }

    const pushRes = await fetch("https://onesignal.com/api/v1/notifications", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Authorization": `Basic ${oneSignalKey}`,
      },
      body: JSON.stringify({
        app_id: oneSignalAppId,
        include_aliases: { external_id: [athlete.user_id] },
        target_channel: "push",
        headings: { en: "Your Weekly Activity" },
        contents: { en: message },
        data: { type: "weekly_digest" },
      }),
    });

    if (pushRes.ok) {
      sent++;
      console.log(`Digest sent to athlete ${athlete.id}`);
    } else {
      console.error(`Failed to send to ${athlete.id}:`, await pushRes.text());
    }
  }

  return new Response(JSON.stringify({ ok: true, sent }), {
    headers: { "Content-Type": "application/json" },
  });
});
