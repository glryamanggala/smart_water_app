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
    // ✅ Untuk Top Up, hanya butuh field ini
    const { orderId, amount, email, name, phone, userId } = await req.json();

    console.log("🔵 Creating Midtrans transaction for Top Up");
    console.log("   Order ID:", orderId);
    console.log("   Amount:", amount);
    console.log("   Email:", email);
    console.log("   User ID:", userId);

    const MIDTRANS_SERVER_KEY = Deno.env.get("MIDTRANS_SERVER_KEY");
    if (!MIDTRANS_SERVER_KEY) {
      throw new Error("MIDTRANS_SERVER_KEY environment variable is not set.");
    }

    // ✅ SNAP PAYLOAD untuk Top Up (tanpa orderItems)
    const snapPayload = {
      transaction_details: {
        order_id: orderId,
        gross_amount: Math.round(amount),
      },
      customer_details: {
        email: email,
        first_name: name || "Customer",
        phone: phone || "",
      },
      item_details: [
        {
          id: "TOP_UP_SALDO",
          price: Math.round(amount),
          quantity: 1,
          name: "Top Up Saldo Smart Water",
        },
      ],
    };

    console.log("Sending payload to Midtrans Snap:", JSON.stringify(snapPayload, null, 2));

    const midtransResponse = await fetch(
      "https://app.sandbox.midtrans.com/snap/v1/transactions",
      {
        method: "POST",
        headers: {
          "Authorization": `Basic ${btoa(MIDTRANS_SERVER_KEY + ":")}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify(snapPayload),
      }
    );

    const midtransData = await midtransResponse.json();

    if (!midtransResponse.ok) {
      console.error("Midtrans Error Response:", midtransData);
      throw new Error(`Midtrans Error: ${midtransData.error_messages?.join(', ') || 'Unknown error'}`);
    }

    console.log("✅ Midtrans transaction created");
    console.log("   Token:", midtransData.token);

    // ✅ Simpan ke tabel transactions (status pending)
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (supabaseUrl && supabaseServiceKey && userId) {
      const supabase = createClient(supabaseUrl, supabaseServiceKey);
      
      const { error: insertError } = await supabase
        .from("transactions")
        .insert({
          id: orderId,
          user_id: userId,
          type: "top_up",
          amount: amount,
          payment_method: "midtrans",
          status: "pending",
          description: `Top up saldo via Midtrans - Order ID: ${orderId}`,
          created_at: new Date().toISOString(),
        });

      if (insertError) {
        console.error("❌ DB Insert Error:", insertError.message);
      } else {
        console.log("✅ Transaction record created (pending)");
      }
    }

    return new Response(
      JSON.stringify({
        success: true,
        token: midtransData.token,
        redirect_url: midtransData.redirect_url,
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