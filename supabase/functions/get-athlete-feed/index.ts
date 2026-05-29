// Supabase Edge Function: get-athlete-feed
// Returns paginated, unseen athlete profiles for an athlete to browse.
// Excludes the calling athlete's own profile and any they've already liked/skipped.
//
// POST /functions/v1/get-athlete-feed
// Body: { sport?, cursor?, limit? }

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

interface FeedRequest {
  sport?: string;
  cursor?: number;
  limit?: number;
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

    // Get the calling athlete's own profile
    const { data: myProfile, error: profileError } = await supabase
      .from("athlete_profiles")
      .select("id")
      .eq("user_id", user.id)
      .single();

    if (profileError || !myProfile) {
      return new Response(JSON.stringify({ error: "Athlete profile not found" }), {
        status: 404,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const body: FeedRequest = await req.json().catch(() => ({}));
    const limit = Math.min(body.limit ?? 20, 50);
    const offset = body.cursor ?? 0;

    // Fetch published athletes, excluding self and already-liked profiles
    let query = supabase
      .from("athlete_profiles")
      .select(`
        id,
        first_name,
        last_name,
        sport,
        position,
        school_name,
        school_state,
        graduation_year,
        height_inches,
        weight_lbs,
        stats,
        profile_image_url,
        bio,
        contact_info,
        created_at,
        highlight_videos (
          id,
          mux_asset_id,
          mux_playback_id,
          thumbnail_url,
          title,
          duration_seconds,
          sort_order
        )
      `)
      .eq("is_published", true)
      .neq("id", myProfile.id)
      .not("id", "in", `(SELECT liked_id FROM athlete_likes WHERE liker_id = '${myProfile.id}')`);

    if (body.sport) {
      query = query.eq("sport", body.sport);
    }

    query = query
      .order("created_at", { ascending: false })
      .range(offset, offset + limit - 1);

    const { data: athletes, error: queryError } = await query;

    if (queryError) {
      console.error("Feed query error:", queryError);
      return new Response(JSON.stringify({ error: "Failed to fetch feed" }), {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Sort: athletes with videos first
    const sorted = (athletes ?? []).sort((a: any, b: any) => {
      const aHasVideo = (a.highlight_videos?.length ?? 0) > 0 ? 1 : 0;
      const bHasVideo = (b.highlight_videos?.length ?? 0) > 0 ? 1 : 0;
      return bHasVideo - aHasVideo;
    });

    return new Response(
      JSON.stringify({
        athletes: sorted,
        cursor: offset + limit,
        has_more: (athletes?.length ?? 0) === limit,
      }),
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
