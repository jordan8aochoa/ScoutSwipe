// Supabase Edge Function: mux-upload-url
// Returns a signed Mux direct upload URL for athlete video uploads.
//
// POST /functions/v1/mux-upload-url
// Body: { athlete_id: string }
// Returns: { upload_url: string, upload_id: string }

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    // Authenticate user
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

    const { athlete_id } = await req.json();

    // Verify the athlete belongs to this user
    const { data: profile, error: profileError } = await supabase
      .from("athlete_profiles")
      .select("id")
      .eq("id", athlete_id)
      .eq("user_id", user.id)
      .single();

    if (profileError || !profile) {
      return new Response(JSON.stringify({ error: "Athlete profile not found or unauthorized" }), {
        status: 403,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Check current video count (max 3)
    const { count } = await supabase
      .from("highlight_videos")
      .select("id", { count: "exact", head: true })
      .eq("athlete_id", athlete_id);

    if ((count ?? 0) >= 3) {
      return new Response(JSON.stringify({ error: "Maximum 3 videos allowed per athlete" }), {
        status: 422,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Request signed upload URL from Mux
    const muxTokenId = Deno.env.get("MUX_TOKEN_ID")!;
    const muxTokenSecret = Deno.env.get("MUX_TOKEN_SECRET")!;
    const credentials = btoa(`${muxTokenId}:${muxTokenSecret}`);

    const muxResponse = await fetch("https://api.mux.com/video/v1/uploads", {
      method: "POST",
      headers: {
        "Authorization": `Basic ${credentials}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        cors_origin: "*",
        new_asset_settings: {
          playback_policy: ["public"],
          mp4_support: "none",
          master_access: "none",
          test: Deno.env.get("MUX_ENV") === "development",
          passthrough: athlete_id,  // echoed back in webhook so we know which athlete
        },
        timeout: 3600,  // 1 hour to complete upload
      }),
    });

    if (!muxResponse.ok) {
      const muxError = await muxResponse.text();
      console.error("Mux error:", muxError);
      return new Response(JSON.stringify({ error: "Failed to create upload URL" }), {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const muxData = await muxResponse.json();
    const upload = muxData.data;

    return new Response(
      JSON.stringify({
        upload_url: upload.url,
        upload_id: upload.id,
      }),
      {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  } catch (err) {
    console.error("Unexpected error:", err);
    return new Response(JSON.stringify({ error: "Internal server error" }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
