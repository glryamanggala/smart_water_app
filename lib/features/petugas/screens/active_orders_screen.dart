import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/order_model.dart';
import '../../../services/order_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';
import 'order_detail_screen.dart';

class PetugasActiveOrdersScreen extends StatefulWidget {
  const PetugasActiveOrdersScreen({super.key});

  @override
  State<PetugasActiveOrdersScreen> createState() =>
      _PetugasActiveOrdersScreenState();
}

class _PetugasActiveOrdersScreenState extends State<PetugasActiveOrdersScreen> {
  final OrderService _orderService = OrderService();
  StreamSubscription? _orderSubscription;
  List<OrderModel> _orders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _startRealtime();
  }

  @override
  void dispose() {
    _orderSubscription?.cancel();
    super.dispose();
  }

  void _startRealtime() {
    _orderSubscription = _orderService.streamAllOrders().listen((data) {
      if (!mounted) return;
      final allOrders = data.map((json) => OrderModel.fromJson(json)).toList();
      setState(() {
        _orders = allOrders;
        _isLoading = false;
      });
    }, onError: (error) {
      print('❌ Realtime error: $error');
      setState(() => _isLoading = false);
    });
  }

  void _navigateToOrderDetail(OrderModel order) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderDetailScreen(order: order),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Semua Pesanan Aktif'),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: AppTheme.primaryColor,
        elevation: 0,
        // ✅ HAPUS actions (Live indicator)
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {},
              color: AppTheme.primaryColor,
              child: _buildBody(isDarkMode),
            ),
    );
  }

  Widget _buildBody(bool isDarkMode) {
    final activeOrders = _orders.where((order) {
      return order.orderStatus == 'pending' ||
          order.orderStatus == 'processing';
    }).toList();

    if (activeOrders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 64,
              color: isDarkMode ? Colors.grey[600] : Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              'Tidak ada pesanan aktif',
              style: TextStyle(
                fontSize: 15,
                color: isDarkMode ? Colors.white70 : Colors.grey[500],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pesanan akan muncul ketika ada customer order',
              style: TextStyle(
                fontSize: 12,
                color: isDarkMode ? Colors.white54 : Colors.grey[400],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: activeOrders.length,
      itemBuilder: (context, index) {
        final order = activeOrders[index];
        return _buildActiveOrderCard(order, isDarkMode);
      },
    );
  }

  Widget _buildActiveOrderCard(OrderModel order, bool isDarkMode) {
    final isPending = order.orderStatus == 'pending';
    final statusColor = isPending ? Colors.orange : Colors.blue;
    final statusLabel = isPending ? 'Menunggu Konfirmasi' : 'Sedang Diproses';
    final statusIcon = isPending ? Icons.pending_outlined : Icons.sync_outlined;

    return GestureDetector(
      onTap: () => _navigateToOrderDetail(order),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(statusIcon, color: statusColor, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.orderNumber,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Formatters.formatDate(order.createdAt),
                    style: TextStyle(
                      fontSize: 11,
                      color: isDarkMode ? Colors.white54 : Colors.grey[500],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 10,
                        color: statusColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Formatters.formatCurrency(order.totalAmount),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  order.pickupMethod == 'ambil_sendiri'
                      ? 'Ambil Sendiri'
                      : 'Diantar',
                  style: TextStyle(
                    fontSize: 10,
                    color: isDarkMode ? Colors.white54 : Colors.grey[500],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
