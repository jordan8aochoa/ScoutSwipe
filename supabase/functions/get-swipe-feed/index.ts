// Supabase Edge Function: get-swipe-feed
// Returns paginated, unseen athlete cards for a scout.
//
// POST /functions/v1/get-swipe-feed
// Body: { sport?, positions?, grad_years?, state?, cursor?, limit? }

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

interface FeedRequest {
  sport?: string;
  positions?: string[];
  grad_years?: number[];
  state?: string;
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

    // Verify the calling user is authenticated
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

    // Fetch scout profile — no verification required
    const { data: scoutProfile, error: scoutError } = await supabase
      .from("scout_profiles")
      .select("id, sport")
      .eq("user_id", user.id)
      .single();

    if (scoutError || !scoutProfile) {
      return new Response(JSON.stringify({ error: "Scout profile not found" }), {
        status: 404,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const body: FeedRequest = await req.json().catch(() => ({}));
    const limit = Math.min(body.limit ?? 20, 50);
    const offset = body.cursor ?? 0;

    // Build athlete query — exclude already-swiped athletes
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
      .not("id", "in", `(SELECT athlete_id FROM swipe_actions WHERE coach_id = '${scoutProfile.id}')`);

    // Apply sport filter — default to scout's sport
    const sport = body.sport ?? scoutProfile.sport;
    query = query.eq("sport", sport);

    if (body.positions && body.positions.length > 0) {
      query = query.in("position", body.positions);
    }
    if (body.grad_years && body.grad_years.length > 0) {
      query = query.in("graduation_year", body.grad_years);
    }
    if (body.state) {
      query = query.eq("school_state", body.state);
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
