// Supabase Edge Function: verify-coach
// Checks coach email domain against .edu list and sets is_verified flag.
//
// POST /functions/v1/verify-coach
// Body: {} (uses JWT to identify coach)
// Returns: { verified: boolean, reason?: string }

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

// Known school/organization email domains that are not .edu but valid for coaching
const ALLOWLIST_DOMAINS = [
  "nfhs.org",
  "usafootball.com",
  "naia.org",
  "njcaa.org",
];

function isVerifiableEmail(email: string): boolean {
  const domain = email.split("@")[1]?.toLowerCase();
  if (!domain) return false;
  // Accept .edu domains
  if (domain.endsWith(".edu")) return true;
  // Accept known coaching org domains
  if (ALLOWLIST_DOMAINS.includes(domain)) return true;
  // Accept k12 patterns: *.k12.*.us
  if (/\.k12\.\w+\.us$/.test(domain)) return true;
  return false;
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

    const email = user.email ?? "";
    const domain = email.split("@")[1]?.toLowerCase() ?? "";
    const isVerifiable = isVerifiableEmail(email);

    if (isVerifiable) {
      // Auto-verify
      const { error: updateError } = await supabase
        .from("coach_profiles")
        .update({ is_verified: true, email_domain: domain })
        .eq("user_id", user.id);

      if (updateError) {
        console.error("Update error:", updateError);
        return new Response(JSON.stringify({ error: "Failed to update verification status" }), {
          status: 500,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        });
      }

      return new Response(
        JSON.stringify({
          verified: true,
          reason: "Email domain auto-verified",
          domain,
        }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    } else {
      // Store domain for manual review — admin will set is_verified manually
      await supabase
        .from("coach_profiles")
        .update({ email_domain: domain })
        .eq("user_id", user.id);

      return new Response(
        JSON.stringify({
          verified: false,
          reason: "Email domain requires manual review. You will be notified when approved.",
          domain,
        }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }
  } catch (err) {
    console.error("Unexpected error:", err);
    return new Response(JSON.stringify({ error: "Internal server error" }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
