import { serve } from "https://deno.land/std@0.208.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  // Handle CORS preflight
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    // Parse request body
    const body = await req.json();
    
    const { orderId, amount, email, name, phone, userId, bankCode } = body;

    console.log("🔵 Creating Virtual Account");
    console.log("   Order ID:", orderId);
    console.log("   Amount:", amount);
    console.log("   Bank:", bankCode);
    console.log("   User ID:", userId);
    console.log("   Email:", email);

    // Validasi input
    if (!orderId || !amount || !bankCode || !userId) {
      return new Response(
        JSON.stringify({ success: false, error: "Missing required fields" }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 400 }
      );
    }

    const MIDTRANS_SERVER_KEY = Deno.env.get("MIDTRANS_SERVER_KEY");
    if (!MIDTRANS_SERVER_KEY) {
      console.error("❌ MIDTRANS_SERVER_KEY not set");
      return new Response(
        JSON.stringify({ success: false, error: "Server key not configured" }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 500 }
      );
    }

    // ✅ VA Payload
    const vaPayload = {
      payment_type: "bank_transfer",
      bank_transfer: { bank: bankCode },
      transaction_details: {
        order_id: orderId,
        gross_amount: Math.round(amount),
      },
      customer_details: {
        email: email || "customer@example.com",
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

    console.log("📤 Sending payload to Midtrans:", JSON.stringify(vaPayload, null, 2));

    // ✅ Panggil Midtrans API
    const authString = btoa(`${MIDTRANS_SERVER_KEY}:`);
    
    const midtransResponse = await fetch(
      "https://api.sandbox.midtrans.com/v2/charge",
      {
        method: "POST",
        headers: {
          "Accept": "application/json",
          "Content-Type": "application/json",
          "Authorization": `Basic ${authString}`,
        },
        body: JSON.stringify(vaPayload),
      }
    );

    // ✅ Baca response sebagai text dulu
    const responseText = await midtransResponse.text();
    console.log("📥 Raw Midtrans response:", responseText);

    // ✅ Parse JSON
    let midtransData;
    try {
      midtransData = JSON.parse(responseText);
    } catch (e) {
      console.error("❌ Failed to parse Midtrans response:", e);
      return new Response(
        JSON.stringify({ success: false, error: "Invalid response from Midtrans: " + responseText }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 500 }
      );
    }

    // ✅ Cek error dari Midtrans
    if (midtransData.status_code && midtransData.status_code !== "201" && midtransData.status_code !== "200") {
      console.error("❌ Midtrans Error:", midtransData);
      return new Response(
        JSON.stringify({ 
          success: false, 
          error: midtransData.status_message || "Midtrans payment failed" 
        }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 400 }
      );
    }

    // ✅ Cek apakah ada va_numbers
    if (!midtransData.va_numbers || midtransData.va_numbers.length === 0) {
      console.error("❌ No VA number in response:", midtransData);
      return new Response(
        JSON.stringify({ success: false, error: "No VA number received" }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" }, status: 500 }
      );
    }

    const vaNumber = midtransData.va_numbers[0].va_number;
    console.log("✅ VA Created Successfully!");
    console.log("   VA Number:", vaNumber);
    console.log("   Status Code:", midtransData.status_code);

    // ✅ Simpan ke database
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
          payment_method: `va_${bankCode}`,
          status: "pending",
          va_number: vaNumber,
          created_at: new Date().toISOString(),
        });

      if (insertError) {
        console.error("❌ DB Insert Error:", insertError.message);
      } else {
        console.log("✅ Transaction record created");
      }
    }

    // ✅ Return success response
    return new Response(
      JSON.stringify({
        success: true,
        va_number: vaNumber,
        order_id: orderId,
        expiry: midtransData.expiry_time || "23:59",
      }),
      {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
        status: 200,
      }
    );
    
  } catch (error) {
    console.error("❌ Function Error:", error.message);
    console.error("   Stack:", error.stack);
    
    return new Response(
      JSON.stringify({
        success: false,
        error: error.message || "Internal server error",
      }),
      {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
        status: 500,
      }
    );
  }
});