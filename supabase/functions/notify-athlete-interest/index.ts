// Supabase Edge Function: notify-athlete-interest
//
// Called by the iOS app after a coach swipes "interested" on an athlete.
// Sends a OneSignal push notification to the athlete.
//
// The DB trigger (migration 012) handles inserting the athlete_notification row.
// This function handles the push notification only.
//
// Setup:
//   Set ONESIGNAL_APP_ID and ONESIGNAL_REST_API_KEY in Supabase project secrets.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: { "Access-Control-Allow-Origin": "*" } });
  }

  try {
    const { athlete_id, school_name, school_state, sport } = await req.json();

    if (!athlete_id || !school_name || !school_state || !sport) {
      return new Response(JSON.stringify({ error: "Missing required fields" }), { status: 400 });
    }

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    // Look up the athlete's user_id (OneSignal uses Supabase user UUID as external_id)
    const { data: profile, error: profileError } = await supabase
      .from("athlete_profiles")
      .select("user_id")
      .eq("id", athlete_id)
      .single();

    if (profileError || !profile) {
      return new Response(JSON.stringify({ error: "Athlete not found" }), { status: 404 });
    }

    const oneSignalAppId = Deno.env.get("ONESIGNAL_APP_ID");
    const oneSignalKey   = Deno.env.get("ONESIGNAL_REST_API_KEY");

    if (!oneSignalAppId || !oneSignalKey) {
      // OneSignal not configured yet — log and return success so the app doesn't error
      console.log("OneSignal not configured — skipping push for athlete", athlete_id);
      return new Response(JSON.stringify({ ok: true, pushed: false }), {
        headers: { "Content-Type": "application/json" },
      });
    }

    const sportDisplay = sport.charAt(0).toUpperCase() + sport.slice(1);
    const message = `A ${sportDisplay} coach from ${school_name}, ${school_state} saved your profile.`;

    const pushRes = await fetch("https://onesignal.com/api/v1/notifications", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Authorization": `Basic ${oneSignalKey}`,
      },
      body: JSON.stringify({
        app_id: oneSignalAppId,
        include_aliases: { external_id: [profile.user_id] },
        target_channel: "push",
        headings: { en: "New Interest" },
        contents: { en: message },
        data: { type: "coach_interest" },
      }),
    });

    const pushJson = await pushRes.json();
    console.log("OneSignal response:", JSON.stringify(pushJson));

    return new Response(JSON.stringify({ ok: true, pushed: true }), {
      headers: { "Content-Type": "application/json" },
    });

  } catch (err) {
    console.error("notify-athlete-interest error:", err);
    return new Response(JSON.stringify({ error: "Internal server error" }), { status: 500 });
  }
});
