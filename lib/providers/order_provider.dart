import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/order_model.dart';
import '../services/order_service.dart';

class OrderProvider extends ChangeNotifier {
  final OrderService _orderService = OrderService();

  List<OrderModel> _orders = [];
  bool _isLoading = false;
  String? _errorMessage;

  // ============================================
  // REALTIME SUBSCRIPTIONS
  // ============================================
  StreamSubscription? _customerOrderSubscription;
  StreamSubscription? _kurirOrderSubscription;
  StreamSubscription? _allOrdersSubscription;

  List<OrderModel> get orders => _orders;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // ============================================
  // START REALTIME CUSTOMER ORDERS (TAMBAHAN)
  // ============================================
  void startRealtimeCustomerOrders(String customerId) {
    print('🔵 [REALTIME] Starting realtime customer orders for: $customerId');

    _customerOrderSubscription =
        _orderService.streamCustomerOrders(customerId).listen((data) {
      final orders = data.map((json) => OrderModel.fromJson(json)).toList();
      print('🔵 [REALTIME] Customer orders updated: ${orders.length} orders');
      _orders = orders;
      notifyListeners();
    }, onError: (error) {
      print('❌ [REALTIME] Error in customer orders stream: $error');
    });
  }

  // ============================================
  // STOP REALTIME CUSTOMER ORDERS (TAMBAHAN)
  // ============================================
  void stopRealtimeCustomerOrders() {
    print('🔵 [REALTIME] Stopping realtime customer orders');
    _customerOrderSubscription?.cancel();
    _customerOrderSubscription = null;
  }

  // ============================================
  // START REALTIME KURIR ORDERS (TAMBAHAN)
  // ============================================
  void startRealtimeKurirOrders(String kurirId) {
    print('🔵 [REALTIME] Starting realtime kurir orders for: $kurirId');

    _kurirOrderSubscription =
        _orderService.streamKurirOrders(kurirId).listen((data) {
      final orders = data.map((json) => OrderModel.fromJson(json)).toList();
      print('🔵 [REALTIME] Kurir orders updated: ${orders.length} orders');
      _orders = orders;
      notifyListeners();
    }, onError: (error) {
      print('❌ [REALTIME] Error in kurir orders stream: $error');
    });
  }

  // ============================================
  // STOP REALTIME KURIR ORDERS (TAMBAHAN)
  // ============================================
  void stopRealtimeKurirOrders() {
    print('🔵 [REALTIME] Stopping realtime kurir orders');
    _kurirOrderSubscription?.cancel();
    _kurirOrderSubscription = null;
  }

  // ============================================
  // START REALTIME ALL ORDERS (Admin/Petugas) (TAMBAHAN)
  // ============================================
  void startRealtimeAllOrders() {
    print('🔵 [REALTIME] Starting realtime all orders');

    _allOrdersSubscription = _orderService.streamAllOrders().listen((data) {
      final orders = data.map((json) => OrderModel.fromJson(json)).toList();
      print('🔵 [REALTIME] All orders updated: ${orders.length} orders');
      _orders = orders;
      notifyListeners();
    }, onError: (error) {
      print('❌ [REALTIME] Error in all orders stream: $error');
    });
  }

  // ============================================
  // STOP REALTIME ALL ORDERS (TAMBAHAN)
  // ============================================
  void stopRealtimeAllOrders() {
    print('🔵 [REALTIME] Stopping realtime all orders');
    _allOrdersSubscription?.cancel();
    _allOrdersSubscription = null;
  }

  // ============================================
  // STOP ALL REALTIME (TAMBAHAN)
  // ============================================
  void stopAllRealtime() {
    stopRealtimeCustomerOrders();
    stopRealtimeKurirOrders();
    stopRealtimeAllOrders();
  }

  // ✅ FIX: getCustomerOrders → getOrdersByCustomer
  Future<void> loadCustomerOrders(String customerId) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      _orders = await _orderService.getOrdersByCustomer(customerId);

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      print('❌ Error loading customer orders: $e');
    }
  }

  // ✅ FIX: getAvailableOrders → getPendingOrders
  Future<void> loadAvailableOrders() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      _orders = await _orderService.getPendingOrders();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      print('❌ Error loading available orders: $e');
    }
  }

  // ✅ FIX: getKurirOrders → getKurirActiveOrders
  Future<void> loadKurirOrders(String kurirId) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      _orders = await _orderService.getKurirActiveOrders(kurirId);

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      print('❌ Error loading kurir orders: $e');
    }
  }

  // ✅ Load all orders (Admin/Petugas)
  Future<void> loadAllOrders() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      _orders = await _orderService.getAllOrders();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      print('❌ Error loading all orders: $e');
    }
  }

  // ✅ Create order
  Future<bool> createOrder(OrderModel order) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final result = await _orderService.createOrder(order);

      _isLoading = false;
      notifyListeners();
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ✅ FIX: acceptOrder → kurirAcceptOrder
  Future<bool> acceptOrder(String orderId, String kurirId) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final result = await _orderService.kurirAcceptOrder(orderId, kurirId);

      if (result) {
        // Update local list
        final index = _orders.indexWhere((o) => o.id == orderId);
        if (index != -1) {
          _orders[index] = _orders[index].copyWith(
            orderStatus: 'confirmed',
            kurirId: kurirId,
          );
        }
      }

      _isLoading = false;
      notifyListeners();
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ✅ Start delivery
  Future<bool> startDelivery(String orderId) async {
    try {
      final result = await _orderService.kurirStartDelivery(orderId);
      if (result) {
        final index = _orders.indexWhere((o) => o.id == orderId);
        if (index != -1) {
          _orders[index] = _orders[index].copyWith(orderStatus: 'delivering');
          notifyListeners();
        }
      }
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ✅ Complete delivery
  Future<bool> completeDelivery(String orderId) async {
    try {
      final result = await _orderService.kurirCompleteDelivery(orderId);
      if (result) {
        final index = _orders.indexWhere((o) => o.id == orderId);
        if (index != -1) {
          _orders[index] = _orders[index].copyWith(
            orderStatus: 'completed',
            completedAt: DateTime.now(),
          );
          notifyListeners();
        }
      }
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ✅ Update order status
  Future<bool> updateOrderStatus(String orderId, String status) async {
    try {
      final result = await _orderService.updateOrderStatus(orderId, status);
      if (result) {
        final index = _orders.indexWhere((o) => o.id == orderId);
        if (index != -1) {
          _orders[index] = _orders[index].copyWith(orderStatus: status);
          notifyListeners();
        }
      }
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ✅ Cancel order
  Future<bool> cancelOrder(String orderId) async {
    try {
      final result = await _orderService.cancelOrder(orderId);
      if (result) {
        final index = _orders.indexWhere((o) => o.id == orderId);
        if (index != -1) {
          _orders[index] = _orders[index].copyWith(orderStatus: 'cancelled');
          notifyListeners();
        }
      }
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void clearOrders() {
    _orders = [];
    notifyListeners();
  }
}
