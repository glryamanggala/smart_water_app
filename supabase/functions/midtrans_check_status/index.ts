import { serve } from "https://deno.land/std@0.208.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const { orderId } = await req.json();

    console.log("🔵 Checking payment status for order:", orderId);

    const MIDTRANS_SERVER_KEY = Deno.env.get("MIDTRANS_SERVER_KEY");
    if (!MIDTRANS_SERVER_KEY) {
      throw new Error("MIDTRANS_SERVER_KEY environment variable is not set.");
    }

    const midtransResponse = await fetch(
      `https://api.sandbox.midtrans.com/v2/${orderId}/status`,
      {
        method: "GET",
        headers: {
          "Authorization": `Basic ${btoa(MIDTRANS_SERVER_KEY + ":")}`,
          "Content-Type": "application/json",
        },
      }
    );

    const midtransData = await midtransResponse.json();

    if (!midtransResponse.ok) {
      console.error("Midtrans Error Response:", midtransData);
      throw new Error(`Midtrans Error: ${midtransData.status_message || 'Unknown error'}`);
    }

    const transactionStatus = midtransData.transaction_status;
    const isSuccess = transactionStatus === "settlement" || transactionStatus === "capture";

    console.log("✅ Payment status:", transactionStatus);
    console.log("   Is success:", isSuccess);

    // ✅ Update status di database jika success
    if (isSuccess) {
      const supabaseUrl = Deno.env.get("SUPABASE_URL");
      const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

      if (supabaseUrl && supabaseServiceKey) {
        const supabase = createClient(supabaseUrl, supabaseServiceKey);
        
        const { error: updateError } = await supabase
          .from("transactions")
          .update({ status: "completed", updated_at: new Date().toISOString() })
          .eq("id", orderId);

        if (updateError) {
          console.error("❌ DB Update Error:", updateError.message);
        } else {
          console.log("✅ Transaction status updated to completed");
        }
      }
    }

    return new Response(
      JSON.stringify({
        success: true,
        transaction_status: transactionStatus,
        is_paid: isSuccess,
      }),
      {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
        status: 200,
      }
    );
  } catch (error: any) {
    console.error("❌ Function Error:", error.message);
    return new Response(
      JSON.stringify({
        success: false,
        error: error.message,
      }),
      {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
        status: 400,
      }
    );
  }
});