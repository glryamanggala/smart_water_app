import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PaymentService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Midtrans Configuration
  final String _midtransClientKey = dotenv.env['MIDTRANS_CLIENT_KEY'] ?? '';
  final String _midtransServerKey = dotenv.env['MIDTRANS_SERVER_KEY'] ?? '';
  final String _midtransEnvironment =
      dotenv.env['MIDTRANS_ENVIRONMENT'] ?? 'sandbox';

  PaymentService() {
    _initMidtrans();
  }

  void _initMidtrans() {
    print('🔵 Initializing Midtrans...');
    print('   Environment: $_midtransEnvironment');
    print('   Client Key: ${_midtransClientKey.substring(0, 10)}...');

    if (_midtransClientKey.isEmpty || _midtransServerKey.isEmpty) {
      print('❌ ERROR: Midtrans keys not configured in .env');
      return;
    }

    print('✅ Midtrans initialized');
  }

  // ============================================
  // MIDTRANS PAYMENT METHODS (via Edge Function)
  // ============================================

  /// Get Midtrans Snap token via Supabase Edge Function
  Future<String?> createSnapToken({
    required String orderId,
    required double amount,
    required String email,
    required String name,
    required String phone,
    required String userId,
  }) async {
    try {
      print('🔵 Creating Snap Token via Edge Function...');
      print('   Order ID: $orderId');
      print('   Amount: $amount');
      print('   User ID: $userId');

      final response = await _supabase.functions.invoke(
        'midtrans_create_transaction',
        body: {
          'orderId': orderId,
          'amount': amount,
          'email': email,
          'name': name,
          'phone': phone,
          'userId': userId,
        },
      );

      print('✅ Edge Function response: ${response.data}');

      final data = response.data;
      if (data['success'] == true && data['token'] != null) {
        print('✅ Snap token created: ${data['token']}');
        return data['token'];
      } else {
        print('❌ Error: ${data['error']}');
        return null;
      }
    } catch (e) {
      print('❌ Error creating snap token: $e');
      return null;
    }
  }

  /// ✅ Create Virtual Account via Edge Function (Native)
  Future<Map<String, dynamic>?> createVirtualAccount({
    required String orderId,
    required double amount,
    required String email,
    required String name,
    required String phone,
    required String userId,
    required String bankCode,
  }) async {
    try {
      print('🔵 Creating Virtual Account via Edge Function...');
      print('   Order ID: $orderId');
      print('   Amount: $amount');
      print('   Bank: $bankCode');
      print('   User ID: $userId');
      print('   Email: $email');

      // Validasi input
      if (orderId.isEmpty) {
        print('❌ Error: orderId is empty');
        return null;
      }
      if (amount <= 0) {
        print('❌ Error: amount is invalid');
        return null;
      }
      if (bankCode.isEmpty) {
        print('❌ Error: bankCode is empty');
        return null;
      }
      if (userId.isEmpty) {
        print('❌ Error: userId is empty');
        return null;
      }

      final response = await _supabase.functions.invoke(
        'midtrans_create_va',
        body: {
          'orderId': orderId,
          'amount': amount,
          'email': email.isNotEmpty ? email : 'customer@example.com',
          'name': name.isNotEmpty ? name : 'Customer',
          'phone': phone.isNotEmpty ? phone : '',
          'userId': userId,
          'bankCode': bankCode,
        },
      );

      print('✅ Edge Function response: ${response.data}');

      final data = response.data;
      if (data['success'] == true && data['va_number'] != null) {
        print('✅ VA created: ${data['va_number']}');
        return {
          'va_number': data['va_number'],
          'order_id': data['order_id'],
          'expiry': data['expiry'] ?? '23:59',
        };
      } else {
        print('❌ Error: ${data['error']}');
        return null;
      }
    } catch (e) {
      print('❌ Error creating VA: $e');
      return null;
    }
  }

  /// ✅ Check payment status via Edge Function
  Future<bool> checkPaymentStatus(String orderId) async {
    try {
      print('🔵 Checking payment status for order: $orderId');

      final response = await _supabase.functions.invoke(
        'midtrans_check_status',
        body: {'orderId': orderId},
      );

      final data = response.data;
      if (data['success'] == true) {
        final status = data['transaction_status'];
        final isPaid = status == 'settlement' || status == 'capture';
        print('✅ Payment status: $status, isPaid: $isPaid');
        return isPaid;
      }
      print('❌ Check status failed: ${data['error']}');
      return false;
    } catch (e) {
      print('❌ Error checking payment status: $e');
      return false;
    }
  }

  /// Get client key (untuk webview)
  String get clientKey => _midtransClientKey;

  // ============================================
  // WALLET & BALANCE METHODS (SUPABASE)
  // ============================================

  /// Top up saldo wallet (dipanggil setelah payment sukses)
  Future<bool> topUpWallet({
    required String userId,
    required double amount,
    required String paymentMethod,
  }) async {
    try {
      print('🔵 Top up wallet for user: $userId');
      print('   Amount: $amount');
      print('   Method: $paymentMethod');

      // Ambil saldo sekarang
      final currentUser =
          await _supabase.from('users').select().eq('id', userId).single();

      final currentBalance =
          (currentUser['wallet_balance'] as num?)?.toDouble() ?? 0.0;
      final newBalance = currentBalance + amount;

      print('   Current balance: $currentBalance');
      print('   New balance: $newBalance');

      // Update wallet balance
      await _supabase
          .from('users')
          .update({'wallet_balance': newBalance}).eq('id', userId);

      // Record transaction
      await _supabase.from('transactions').insert({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'user_id': userId,
        'type': 'top_up',
        'amount': amount,
        'payment_method': paymentMethod,
        'status': 'completed',
        'created_at': DateTime.now().toIso8601String(),
      });

      print('✅ Top up successful: Rp ${amount.toStringAsFixed(0)}');
      return true;
    } catch (e) {
      print('❌ Top up error: $e');
      return false;
    }
  }

  /// Validate saldo cukup
  Future<bool> validateBalance({
    required String userId,
    required double requiredAmount,
  }) async {
    try {
      final user =
          await _supabase.from('users').select().eq('id', userId).single();

      final balance = (user['wallet_balance'] as num?)?.toDouble() ?? 0.0;
      return balance >= requiredAmount;
    } catch (e) {
      print('❌ Validate balance error: $e');
      return false;
    }
  }

  /// Get current wallet balance
  Future<double> getWalletBalance(String userId) async {
    try {
      final user =
          await _supabase.from('users').select().eq('id', userId).single();

      return (user['wallet_balance'] as num?)?.toDouble() ?? 0.0;
    } catch (e) {
      print('❌ Get wallet balance error: $e');
      return 0.0;
    }
  }

  /// Deduct balance untuk pembayaran
  Future<bool> deductBalance({
    required String userId,
    required double amount,
  }) async {
    try {
      final user =
          await _supabase.from('users').select().eq('id', userId).single();

      final currentBalance =
          (user['wallet_balance'] as num?)?.toDouble() ?? 0.0;

      if (currentBalance < amount) {
        print('❌ Insufficient balance: $currentBalance < $amount');
        return false;
      }

      final newBalance = currentBalance - amount;

      await _supabase
          .from('users')
          .update({'wallet_balance': newBalance}).eq('id', userId);

      print('✅ Balance deducted: $amount, new balance: $newBalance');
      return true;
    } catch (e) {
      print('❌ Deduct balance error: $e');
      return false;
    }
  }

  /// Get transaction history
  Future<List<Map<String, dynamic>>> getTransactionHistory(
      String userId) async {
    try {
      final response = await _supabase
          .from('transactions')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return response as List<Map<String, dynamic>>;
    } catch (e) {
      print('❌ Get transaction history error: $e');
      return [];
    }
  }

  /// ✅ Update transaction status (untuk callback dari webhook)
  Future<bool> updateTransactionStatus({
    required String orderId,
    required String status,
  }) async {
    try {
      await _supabase.from('transactions').update({
        'status': status,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', orderId);

      print('✅ Transaction status updated: $orderId -> $status');
      return true;
    } catch (e) {
      print('❌ Update transaction status error: $e');
      return false;
    }
  }
}
