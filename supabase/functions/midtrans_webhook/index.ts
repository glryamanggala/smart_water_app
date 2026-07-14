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
    const notificationData = await req.json();
    console.log("Midtrans webhook received:", notificationData);

    const { transaction_id, order_id, transaction_status } = notificationData;

    if (!transaction_id || !order_id) {
      throw new Error("Missing transaction_id or order_id");
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const supabaseKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (!supabaseUrl || !supabaseKey) {
      throw new Error("Supabase credentials not found");
    }

    const supabase = createClient(supabaseUrl, supabaseKey);

    const paymentStatus = transaction_status === "settlement" ? "paid" : "pending";
    const orderStatus = transaction_status === "settlement" ? "processing" : "pending";

    console.log(`Updating order ${order_id} status to ${orderStatus}`);

    const { error: paymentError } = await supabase
      .from("payments")
      .update({
        payment_status: paymentStatus,
        midtrans_response: notificationData,
        updated_at: new Date().toISOString(),
        ...(paymentStatus === "paid" && { settled_at: new Date().toISOString() }),
      })
      .eq("transaction_id", transaction_id);

    if (paymentError) {
      throw new Error(`Payment update error: ${paymentError.message}`);
    }

    if (transaction_status === "settlement") {
      const { error: orderError } = await supabase
        .from("orders")
        .update({
          payment_status: "paid",
          order_status: "processing",
          updated_at: new Date().toISOString(),
        })
        .eq("id", order_id);

      if (orderError) {
        throw new Error(`Order update error: ${orderError.message}`);
      }

      console.log(`Order ${order_id} payment confirmed!`);
    }

    return new Response(
      JSON.stringify({
        status: "ok",
        message: "Webhook processed successfully",
      }),
      {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
        status: 200,
      }
    );
  } catch (error: any) {
    console.error("Webhook error:", error.message);

    return new Response(
      JSON.stringify({
        status: "error",
        message: error.message,
      }),
      {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
        status: 400,
      }
    );
  }
});