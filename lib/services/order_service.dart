import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/order_model.dart';

class OrderService {
  final _supabase = Supabase.instance.client;

  // ============================================
  // CREATE ORDER (Customer)
  // ============================================
  Future<bool> createOrder(OrderModel order) async {
    try {
      print('🔵 Creating order...');
      print('   receiverName: "${order.receiverName}"');
      print('   receiverPhone: "${order.receiverPhone}"');

      await _supabase.from('orders').insert({
        'id': order.id,
        'order_number': order.orderNumber,
        'customer_id': order.customerId,
        'kurir_id': null,
        'package_id': order.packageId,
        'quantity': order.quantity,
        'items': {
          'package_id': order.packageId,
          'quantity': order.quantity,
          'price': order.totalAmount - order.shippingCost
        },
        'pickup_method': order.pickupMethod,
        'receiver_name': order.receiverName,
        'receiver_phone': order.receiverPhone,
        'delivery_address': order.deliveryAddress,
        'delivery_latitude': order.deliveryLat,
        'delivery_longitude': order.deliveryLng,
        'shipping_cost': order.shippingCost,
        'distance': order.distance,
        'final_amount': order.totalAmount,
        'order_status': order.orderStatus,
        'payment_status': order.paymentStatus,
        'payment_method': order.paymentMethod,
        'notes': order.notes,
        'created_at': DateTime.now().toIso8601String(),
      });

      return true;
    } catch (e) {
      print('❌ Error: $e');
      return false;
    }
  }

  // ============================================
  // GET ORDERS BY CUSTOMER
  // ============================================
  Future<List<OrderModel>> getOrdersByCustomer(String customerId) async {
    try {
      final response = await _supabase
          .from('orders')
          .select()
          .eq('customer_id', customerId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => OrderModel.fromJson(json))
          .toList();
    } catch (e) {
      print('❌ Error getting customer orders: $e');
      return [];
    }
  }

  Future<List<OrderModel>> getCustomerOrders(String customerId) =>
      getOrdersByCustomer(customerId);

  // ============================================
  // GET PENDING ORDERS (Kurir - Available)
  // ============================================
  Future<List<OrderModel>> getPendingOrders() async {
    try {
      final response = await _supabase
          .from('orders')
          .select()
          .eq('order_status', 'pending')
          .eq('pickup_method', 'diantar_kurir')
          .filter('kurir_id', 'is', null)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => OrderModel.fromJson(json))
          .toList();
    } catch (e) {
      print('❌ Error getting pending orders: $e');
      return [];
    }
  }

  Future<List<OrderModel>> getAvailableOrders() => getPendingOrders();

  // ============================================
  // GET KURIR ACTIVE ORDERS (processing + delivering)
  // ============================================
  Future<List<OrderModel>> getKurirActiveOrders(String kurirId) async {
    try {
      final response = await _supabase
          .from('orders')
          .select()
          .eq('kurir_id', kurirId)
          .inFilter('order_status', ['processing', 'delivering']).order(
              'created_at',
              ascending: false);

      return (response as List)
          .map((json) => OrderModel.fromJson(json))
          .toList();
    } catch (e) {
      print('❌ Error getting kurir active orders: $e');
      return [];
    }
  }

  Future<List<OrderModel>> getKurirOrders(String kurirId) =>
      getKurirActiveOrders(kurirId);

  // ============================================
  // GET KURIR COMPLETED ORDERS
  // ============================================
  Future<List<OrderModel>> getKurirCompletedOrders(String kurirId) async {
    try {
      final response = await _supabase
          .from('orders')
          .select()
          .eq('kurir_id', kurirId)
          .eq('order_status', 'completed')
          .order('completed_at', ascending: false);

      return (response as List)
          .map((json) => OrderModel.fromJson(json))
          .toList();
    } catch (e) {
      print('❌ Error getting kurir completed orders: $e');
      return [];
    }
  }

  // ============================================
  // KURIR ACCEPT ORDER (pending → processing)
  // ============================================
  Future<bool> kurirAcceptOrder(String orderId, String kurirId) async {
    try {
      print('🔵 Kurir accepting order: $orderId');
      await _supabase.from('orders').update({
        'kurir_id': kurirId,
        'order_status': 'processing',
      }).eq('id', orderId);
      print('✅ Order accepted → processing');
      return true;
    } catch (e) {
      print('❌ Error accepting order: $e');
      return false;
    }
  }

  Future<bool> acceptOrder(String orderId, String kurirId) =>
      kurirAcceptOrder(orderId, kurirId);

  // ============================================
  // KURIR ARRIVE AT STATION (processing → delivering)
  // ============================================
  Future<bool> kurirArriveAtStation(String orderId) async {
    try {
      print('🔵 Kurir arrived at station: $orderId');
      await _supabase.from('orders').update({
        'order_status': 'delivering',
      }).eq('id', orderId);
      print('✅ Status updated → delivering');
      return true;
    } catch (e) {
      print('❌ Error updating to delivering: $e');
      return false;
    }
  }

  Future<bool> kurirStartDelivery(String orderId) =>
      kurirArriveAtStation(orderId);

  // ============================================
  // KURIR COMPLETE DELIVERY (delivering → completed)
  // ============================================
  Future<bool> kurirCompleteDelivery(String orderId) async {
    try {
      await _supabase.from('orders').update({
        'order_status': 'completed',
        'completed_at': DateTime.now().toIso8601String(),
      }).eq('id', orderId);
      print('✅ Delivery completed → completed');
      return true;
    } catch (e) {
      print('❌ Error completing delivery: $e');
      return false;
    }
  }

  // ============================================
  // ✅ UPDATE PAYMENT STATUS (TAMBAHKAN)
  // ============================================
  Future<bool> updatePaymentStatus(String orderId, String status) async {
    try {
      await _supabase
          .from('orders')
          .update({'payment_status': status}).eq('id', orderId);
      print('✅ Payment status updated: $status');
      return true;
    } catch (e) {
      print('❌ Error updating payment status: $e');
      return false;
    }
  }

  // ============================================
  // GET ALL ORDERS (Admin & Petugas)
  // ============================================
  Future<List<OrderModel>> getAllOrders() async {
    try {
      final response = await _supabase
          .from('orders')
          .select()
          .order('created_at', ascending: false);
      return (response as List)
          .map((json) => OrderModel.fromJson(json))
          .toList();
    } catch (e) {
      print('❌ Error getting all orders: $e');
      return [];
    }
  }

  // ============================================
  // GET ORDERS BY STATUS (Petugas)
  // ============================================
  Future<List<OrderModel>> getOrdersByStatus(List<String> statuses) async {
    try {
      final response = await _supabase
          .from('orders')
          .select()
          .inFilter('order_status', statuses)
          .order('created_at', ascending: false);
      return (response as List)
          .map((json) => OrderModel.fromJson(json))
          .toList();
    } catch (e) {
      print('❌ Error getting orders by status: $e');
      return [];
    }
  }

  // ============================================
  // UPDATE ORDER STATUS (Admin/Petugas)
  // ============================================
  Future<bool> updateOrderStatus(String orderId, String status) async {
    try {
      final Map<String, dynamic> updates = {'order_status': status};
      if (status == 'completed') {
        updates['completed_at'] = DateTime.now().toIso8601String();
      }
      await _supabase.from('orders').update(updates).eq('id', orderId);
      print('✅ Order status updated: $status');
      return true;
    } catch (e) {
      print('❌ Error updating order status: $e');
      return false;
    }
  }

  // ============================================
  // GET ORDER BY ID
  // ============================================
  Future<OrderModel?> getOrderById(String orderId) async {
    try {
      final response = await _supabase
          .from('orders')
          .select()
          .eq('id', orderId)
          .maybeSingle();
      if (response == null) return null;
      return OrderModel.fromJson(response);
    } catch (e) {
      print('❌ Error getting order: $e');
      return null;
    }
  }

  // ============================================
  // GET ORDER BY ORDER NUMBER (untuk QR Scan Petugas)
  // ============================================
  Future<OrderModel?> getOrderByNumber(String orderNumber) async {
    try {
      print('🔵 Searching order by number: $orderNumber');

      final response = await _supabase
          .from('orders')
          .select()
          .eq('order_number', orderNumber)
          .maybeSingle();

      if (response == null) {
        print('❌ Order not found: $orderNumber');
        return null;
      }

      print('✅ Order found: ${response['order_number']}');
      return OrderModel.fromJson(response);
    } catch (e) {
      print('❌ Error getting order by number: $e');
      return null;
    }
  }

  // ============================================
  // GET RAW ORDER DATA (semua kolom) untuk debug
  // ============================================
  Future<Map<String, dynamic>?> getOrderRawById(String orderId) async {
    try {
      print('🔵 Loading raw order data: $orderId');
      final response = await _supabase
          .from('orders')
          .select('*')
          .eq('id', orderId)
          .maybeSingle();
      if (response != null) {
        print('✅ Raw data loaded');
        print('   receiver_name: ${response['receiver_name']}');
        print('   receiver_phone: ${response['receiver_phone']}');
        print('   delivery_address: ${response['delivery_address']}');
      }
      return response;
    } catch (e) {
      print('❌ Error loading raw order: $e');
      return null;
    }
  }

  // ============================================
  // REALTIME - Listen Order Detail
  // ============================================
  Stream<OrderModel?> listenOrderDetail(String orderId) {
    return _supabase
        .from('orders')
        .stream(primaryKey: ['id'])
        .eq('id', orderId)
        .map((list) => list.isEmpty ? null : OrderModel.fromJson(list.first));
  }

  // ============================================
  // GET KURIR EARNINGS
  // ============================================
  Future<Map<String, dynamic>> getKurirEarnings(String kurirId) async {
    try {
      final response = await _supabase
          .from('orders')
          .select('shipping_cost, created_at, completed_at')
          .eq('kurir_id', kurirId)
          .eq('order_status', 'completed');

      double total = 0;
      double todayEarnings = 0;
      double weekEarnings = 0;
      int deliveries = 0;

      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final weekAgo = now.subtract(const Duration(days: 7));

      for (final o in response as List) {
        final sc = (o['shipping_cost'] as num?)?.toDouble() ?? 0;
        final share = sc * 0.8;
        total += share;
        deliveries++;

        DateTime completedAt;
        if (o['completed_at'] != null) {
          completedAt = DateTime.parse(o['completed_at']);
        } else {
          completedAt = DateTime.parse(o['created_at']);
        }

        if (!completedAt.isBefore(todayStart)) {
          todayEarnings += share;
        }

        if (completedAt.isAfter(weekAgo)) {
          weekEarnings += share;
        }
      }

      return {
        'total': total,
        'today': todayEarnings,
        'week': weekEarnings,
        'deliveries': deliveries,
      };
    } catch (e) {
      print('❌ Error getting kurir earnings: $e');
      return {'total': 0.0, 'today': 0.0, 'week': 0.0, 'deliveries': 0};
    }
  }

  // ============================================
  // GET KURIR DASHBOARD STATS
  // ============================================
  Future<Map<String, dynamic>> getKurirDashboardStats(String kurirId) async {
    try {
      final response = await _supabase
          .from('orders')
          .select('order_status, shipping_cost, created_at, completed_at')
          .eq('kurir_id', kurirId);

      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);

      int todayOrders = 0;
      int totalCompleted = 0;
      int activeOrders = 0;
      double totalEarnings = 0;

      for (final o in response as List) {
        final status = o['order_status'] as String;
        final sc = (o['shipping_cost'] as num?)?.toDouble() ?? 0;

        if (status == 'completed') {
          totalCompleted++;
          final share = sc * 0.8;
          totalEarnings += share;

          DateTime completedAt;
          if (o['completed_at'] != null) {
            completedAt = DateTime.parse(o['completed_at']);
          } else {
            completedAt = DateTime.parse(o['created_at']);
          }
          if (!completedAt.isBefore(todayStart)) {
            todayOrders++;
          }
        } else if (['processing', 'delivering'].contains(status)) {
          activeOrders++;
        }
      }

      return {
        'today_orders': todayOrders,
        'total_completed': totalCompleted,
        'active_orders': activeOrders,
        'total_earnings': totalEarnings,
      };
    } catch (e) {
      print('❌ Error getting kurir dashboard stats: $e');
      return {
        'today_orders': 0,
        'total_completed': 0,
        'active_orders': 0,
        'total_earnings': 0.0,
      };
    }
  }

  // ============================================
  // GET ORDER STATS (Admin)
  // ============================================
  Future<Map<String, int>> getOrderStats() async {
    try {
      final response = await _supabase.from('orders').select('order_status');
      final stats = <String, int>{
        'total': 0,
        'pending': 0,
        'processing': 0,
        'delivering': 0,
        'completed': 0,
        'cancelled': 0,
      };
      for (final order in response as List) {
        stats['total'] = (stats['total'] ?? 0) + 1;
        final status = order['order_status'] as String;
        if (stats.containsKey(status)) {
          stats[status] = (stats[status] ?? 0) + 1;
        }
      }
      return stats;
    } catch (e) {
      print('❌ Error getting order stats: $e');
      return {
        'total': 0,
        'pending': 0,
        'processing': 0,
        'delivering': 0,
        'completed': 0,
        'cancelled': 0,
      };
    }
  }

  // ============================================
  // GET REVENUE LAST 7 DAYS (Admin)
  // ============================================
  Future<List<Map<String, dynamic>>> getRevenueLast7Days() async {
    try {
      final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
      final response = await _supabase
          .from('orders')
          .select('created_at, final_amount')
          .eq('payment_status', 'paid')
          .gte('created_at', sevenDaysAgo.toIso8601String())
          .order('created_at');

      final Map<String, double> revenueByDate = {};
      for (int i = 6; i >= 0; i--) {
        final date = DateTime.now().subtract(Duration(days: i));
        final key = '${date.day}/${date.month}';
        revenueByDate[key] = 0;
      }
      for (final order in response as List) {
        final date = DateTime.parse(order['created_at']);
        final key = '${date.day}/${date.month}';
        if (revenueByDate.containsKey(key)) {
          revenueByDate[key] = (revenueByDate[key] ?? 0) +
              (order['final_amount'] as num).toDouble();
        }
      }
      return revenueByDate.entries
          .map((e) => {'date': e.key, 'amount': e.value})
          .toList();
    } catch (e) {
      print('❌ Error getting revenue: $e');
      return [];
    }
  }

  // ============================================
  // REALTIME STREAMS
  // ============================================
  Stream<List<Map<String, dynamic>>> streamAllOrders() {
    return _supabase
        .from('orders')
        .stream(primaryKey: ['id']).order('created_at', ascending: false);
  }

  Stream<List<Map<String, dynamic>>> streamPendingOrders() {
    return _supabase
        .from('orders')
        .stream(primaryKey: ['id'])
        .eq('order_status', 'pending')
        .order('created_at', ascending: false);
  }

  Stream<List<Map<String, dynamic>>> streamCustomerOrders(String customerId) {
    return _supabase
        .from('orders')
        .stream(primaryKey: ['id'])
        .eq('customer_id', customerId)
        .order('created_at', ascending: false);
  }

  Stream<List<Map<String, dynamic>>> streamKurirOrders(String kurirId) {
    return _supabase
        .from('orders')
        .stream(primaryKey: ['id'])
        .eq('kurir_id', kurirId)
        .order('created_at', ascending: false);
  }

  // ============================================
  // CANCEL ORDER (dengan cek double refund)
  // ============================================
  Future<bool> cancelOrder(String orderId) async {
    try {
      // ✅ CEK APAKAH ORDER SUDAH PERNAH DICANCEL
      final order = await getOrderById(orderId);
      if (order == null) return false;

      // Jangan cancel jika sudah completed atau cancelled
      if (order.orderStatus == 'completed' ||
          order.orderStatus == 'cancelled') {
        print('❌ Order sudah ${order.orderStatus}, tidak bisa cancel lagi');
        return false;
      }

      await _supabase
          .from('orders')
          .update({'order_status': 'cancelled'}).eq('id', orderId);
      print('✅ Order cancelled: $orderId');
      return true;
    } catch (e) {
      print('❌ Error cancelling order: $e');
      return false;
    }
  }

  // ============================================
  // REFUND WALLET (dengan cek double refund)
  // ============================================
  Future<bool> refundWallet(String userId, double amount,
      {String? orderId}) async {
    try {
      // ✅ CEK APAKAH SUDAH PERNAH REFUND UNTUK ORDER INI
      if (orderId != null) {
        final existingRefund = await _supabase
            .from('transactions')
            .select()
            .eq('order_id', orderId)
            .eq('type', 'refund')
            .maybeSingle();

        if (existingRefund != null) {
          print('❌ Refund already processed for order: $orderId');
          return false;
        }
      }

      final user = await _supabase
          .from('users')
          .select('wallet_balance')
          .eq('id', userId)
          .maybeSingle();

      if (user == null) {
        print('❌ User not found for refund');
        return false;
      }

      final currentBalance = (user['wallet_balance'] as num?)?.toDouble() ?? 0;
      final newBalance = currentBalance + amount;

      await _supabase
          .from('users')
          .update({'wallet_balance': newBalance}).eq('id', userId);

      // ✅ Catat transaksi refund
      await _supabase.from('transactions').insert({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'user_id': userId,
        'order_id': orderId,
        'type': 'refund',
        'amount': amount,
        'status': 'completed',
        'description': 'Refund pembatalan pesanan',
        'created_at': DateTime.now().toIso8601String(),
      });

      print('✅ Refunded Rp ${_fmt(amount)} to user $userId');
      print('   New balance: Rp ${_fmt(newBalance)}');
      return true;
    } catch (e) {
      print('❌ Error refunding wallet: $e');
      return false;
    }
  }

  // ============================================
  // GET CUSTOMER INFO
  // ============================================
  Future<Map<String, dynamic>?> getCustomerInfo(String customerId) async {
    try {
      final response = await _supabase
          .from('users')
          .select('name, phone, email, address')
          .eq('id', customerId)
          .maybeSingle();
      return response;
    } catch (e) {
      print('❌ Error getting customer info: $e');
      return null;
    }
  }

  // Helper format currency
  String _fmt(double v) {
    return v.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }
}
