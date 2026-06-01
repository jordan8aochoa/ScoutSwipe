// Supabase Edge Function: record-engagement
// Atomically increments engagement_signals for an athlete.
// Called by the swipe service after a coach swipes right.
//
// POST /functions/v1/record-engagement
// Body: { athlete_id: string, signal_type: "profile_view" | "swipe_right" }

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

async function sendSaveNotification(supabase: any, athleteId: string) {
  try {
    const oneSignalAppId = Deno.env.get("ONESIGNAL_APP_ID");
    const oneSignalApiKey = Deno.env.get("ONESIGNAL_REST_API_KEY");
    if (!oneSignalAppId || !oneSignalApiKey) return;

    // Look up the athlete's user_id so we can target the right device
    const { data: athlete } = await supabase
      .from("athlete_profiles")
      .select("user_id")
      .eq("id", athleteId)
      .single();

    if (!athlete?.user_id) return;

    await fetch("https://api.onesignal.com/notifications", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Authorization": `Key ${oneSignalApiKey}`,
      },
      body: JSON.stringify({
        app_id: oneSignalAppId,
        include_aliases: { external_id: [athlete.user_id] },
        target_channel: "push",
        headings: { en: "New Save!" },
        contents: { en: "A scout just saved your profile. Keep your film updated!" },
        data: { type: "new_save", athlete_id: athleteId },
      }),
    });
  } catch (err) {
    // Never let a notification failure break the main request
    console.error("Push notification error:", err);
  }
}

function getMondayOfWeek(date: Date): string {
  const d = new Date(date);
  const day = d.getUTCDay();
  const diff = (day === 0 ? -6 : 1 - day); // Monday = 1
  d.setUTCDate(d.getUTCDate() + diff);
  return d.toISOString().split("T")[0];
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    // This function is called internally — verify with service role or valid user JWT
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const token = authHeader.replace("Bearer ", "");
    const { data: { user }, error: authError } = await supabase.auth.getUser(token);
    if (authError || !user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { athlete_id, signal_type } = await req.json();

    if (!athlete_id || !["profile_view", "swipe_right"].includes(signal_type)) {
      return new Response(JSON.stringify({ error: "Invalid request body" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const weekStart = getMondayOfWeek(new Date());

    // Upsert: increment count atomically
    const { error: upsertError } = await supabase.rpc("increment_engagement_signal", {
      p_athlete_id: athlete_id,
      p_signal_type: signal_type,
      p_week_start: weekStart,
    });

    // Fallback if RPC doesn't exist yet: manual upsert
    if (upsertError) {
      const { data: existing } = await supabase
        .from("engagement_signals")
        .select("id, count")
        .eq("athlete_id", athlete_id)
        .eq("signal_type", signal_type)
        .eq("week_start", weekStart)
        .single();

      if (existing) {
        await supabase
          .from("engagement_signals")
          .update({ count: existing.count + 1 })
          .eq("id", existing.id);
      } else {
        await supabase
          .from("engagement_signals")
          .insert({ athlete_id, signal_type, week_start: weekStart, count: 1 });
      }
    }

    // If swipe_right, also increment save_count and send push notification
    if (signal_type === "swipe_right") {
      await supabase.rpc("increment_save_count", { p_athlete_id: athlete_id });
      await sendSaveNotification(supabase, athlete_id);
    }

    return new Response(
      JSON.stringify({ success: true }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  } catch (err) {
    console.error("Unexpected error:", err);
    return new Response(JSON.stringify({ error: "Internal server error" }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
