// Supabase Edge Function: mux-webhook
// Receives Mux webhook events and saves completed video assets to highlight_videos.
//
// Configure in Mux Dashboard → Settings → Webhooks:
//   URL: https://oniekmsldhmsgaxaxqzd.supabase.co/functions/v1/mux-webhook
//   Events: video.asset.ready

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

    const body = await req.json();
    const { type, data } = body;

    // Only handle asset.ready events
    if (type !== "video.asset.ready") {
      return new Response(JSON.stringify({ ignored: true, type }), {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const athleteId = data.passthrough;
    const muxAssetId = data.id;
    const playbackId = data.playback_ids?.[0]?.id;
    const duration = Math.round(data.duration ?? 0);
    const thumbnailUrl = playbackId
      ? `https://image.mux.com/${playbackId}/thumbnail.jpg?time=1`
      : null;

    if (!athleteId || !muxAssetId || !playbackId) {
      console.error("Missing fields:", { athleteId, muxAssetId, playbackId });
      return new Response(JSON.stringify({ error: "Missing required fields" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Get current video count to assign sort_order
    const { count } = await supabase
      .from("highlight_videos")
      .select("id", { count: "exact", head: true })
      .eq("athlete_id", athleteId);

    const sortOrder = Math.min((count ?? 0) + 1, 3);

    // Insert video record
    const { data: video, error } = await supabase
      .from("highlight_videos")
      .insert({
        athlete_id: athleteId,
        mux_asset_id: muxAssetId,
        mux_playback_id: playbackId,
        thumbnail_url: thumbnailUrl,
        duration_seconds: duration,
        sort_order: sortOrder,
      })
      .select()
      .single();

    if (error) {
      console.error("DB insert error:", error);
      return new Response(JSON.stringify({ error: error.message }), {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    console.log("Video saved:", video.id, "athlete:", athleteId);
    return new Response(JSON.stringify({ success: true, video_id: video.id }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });

  } catch (err) {
    console.error("Unexpected error:", err);
    return new Response(JSON.stringify({ error: "Internal server error" }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
