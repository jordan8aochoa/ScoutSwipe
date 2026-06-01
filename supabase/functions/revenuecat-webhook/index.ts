// Supabase Edge Function: revenuecat-webhook
// Handles subscription events from RevenueCat.
//
// Priority Plan ($4.99/month):
//   Product ID: com.scoutswipe.priority
//   Updates: athlete_profiles.is_priority
//
// Setup in RevenueCat:
//   Integrations → Webhooks
//   URL: https://oniekmsldhmsgaxaxqzd.supabase.co/functions/v1/revenuecat-webhook

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const PRIORITY_PRODUCT_ID = "com.scoutswipe.priority";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: { "Access-Control-Allow-Origin": "*" } });
  }

  try {
    const payload = await req.json();
    const eventBody = payload.event;
    if (!eventBody) {
      return new Response(JSON.stringify({ error: "Invalid payload" }), { status: 400 });
    }

    const eventType: string = eventBody.type;
    const appUserId: string = eventBody.app_user_id; // Supabase auth user UUID
    const productId: string = eventBody.product_id ?? "";

    if (productId !== PRIORITY_PRODUCT_ID) {
      return new Response(JSON.stringify({ ok: true, skipped: true }), {
        headers: { "Content-Type": "application/json" },
      });
    }

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    let isPriority: boolean | null = null;

    if (["INITIAL_PURCHASE", "RENEWAL", "UNCANCELLATION"].includes(eventType)) {
      isPriority = true;
    } else if (["EXPIRATION", "BILLING_ISSUE"].includes(eventType)) {
      isPriority = false;
    }
    // CANCELLATION: no change — stays active until EXPIRATION fires

    if (isPriority !== null) {
      const { error } = await supabase
        .from("athlete_profiles")
        .update({ is_priority: isPriority })
        .eq("user_id", appUserId);

      if (error) console.error("Priority update error:", error);
      else console.log(`PRIORITY ${eventType} → user ${appUserId} → ${isPriority}`);
    }

    return new Response(JSON.stringify({ ok: true }), {
      headers: { "Content-Type": "application/json" },
    });

  } catch (err) {
    console.error("Webhook error:", err);
    return new Response(JSON.stringify({ error: "Internal server error" }), { status: 500 });
  }
});
