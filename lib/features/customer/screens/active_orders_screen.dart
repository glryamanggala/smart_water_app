import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/order_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/order_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/app_loader.dart';

class ActiveOrdersScreen extends StatefulWidget {
  const ActiveOrdersScreen({super.key});

  @override
  State<ActiveOrdersScreen> createState() => _ActiveOrdersScreenState();
}

class _ActiveOrdersScreenState extends State<ActiveOrdersScreen> {
  @override
  void initState() {
    super.initState();
    _startRealtimeOrders();
  }

  @override
  void dispose() {
    _stopRealtimeOrders();
    super.dispose();
  }

  void _startRealtimeOrders() {
    try {
      final authProvider = context.read<AuthProvider>();
      final orderProvider = context.read<OrderProvider>();
      if (authProvider.currentUser != null) {
        orderProvider.startRealtimeCustomerOrders(authProvider.currentUser!.id);
      }
    } catch (e) {
      print('Error starting realtime orders: $e');
      _loadOrdersOnce();
    }
  }

  void _loadOrdersOnce() {
    try {
      final authProvider = context.read<AuthProvider>();
      final orderProvider = context.read<OrderProvider>();
      if (authProvider.currentUser != null) {
        orderProvider.loadCustomerOrders(authProvider.currentUser!.id);
      }
    } catch (e) {
      print('Error loading orders: $e');
    }
  }

  void _stopRealtimeOrders() {
    try {
      final orderProvider = context.read<OrderProvider>();
      orderProvider.stopRealtimeCustomerOrders();
    } catch (e) {
      print('Error stopping realtime orders: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesanan Aktif'),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: AppTheme.primaryColor,
        elevation: 0,
      ),
      body: Consumer<OrderProvider>(
        builder: (context, orderProvider, _) {
          if (orderProvider.isLoading && orderProvider.orders.isEmpty) {
            return const AppLoader();
          }

          final activeOrders = orderProvider.orders.where((order) {
            return order.orderStatus == 'pending' ||
                order.orderStatus == 'processing' ||
                order.orderStatus == 'delivering';
          }).toList();

          if (activeOrders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox_outlined,
                      size: 64,
                      color: isDarkMode ? Colors.grey[600] : Colors.grey[300]),
                  const SizedBox(height: 16),
                  Text('Tidak ada pesanan aktif',
                      style: TextStyle(
                          fontSize: 15,
                          color:
                              isDarkMode ? Colors.white70 : Colors.grey[500])),
                  const SizedBox(height: 8),
                  Text('Pesanan yang sedang berlangsung akan muncul di sini',
                      style: TextStyle(
                          fontSize: 12,
                          color:
                              isDarkMode ? Colors.white54 : Colors.grey[400])),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {},
            color: AppTheme.primaryColor,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: activeOrders.length,
              itemBuilder: (context, index) {
                final order = activeOrders[index];
                return _buildActiveOrderCard(order, isDarkMode);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildActiveOrderCard(OrderModel order, bool isDarkMode) {
    String statusLabel;
    Color statusColor;

    switch (order.orderStatus) {
      case 'pending':
        statusLabel = 'Menunggu Konfirmasi';
        statusColor = Colors.orange;
        break;
      case 'processing':
        statusLabel = 'Sedang Diproses';
        statusColor = Colors.blue;
        break;
      case 'delivering':
        statusLabel = 'Dalam Perjalanan';
        statusColor = Colors.purple;
        break;
      default:
        statusLabel = order.orderStatus;
        statusColor = Colors.grey;
    }

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/customer_tracking',
          arguments: order.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: isDarkMode ? Colors.grey[800]! : Colors.grey[100]!),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(
                  order.orderStatus == 'delivering'
                      ? Icons.delivery_dining_outlined
                      : Icons.pending_outlined,
                  color: statusColor,
                  size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(order.orderNumber,
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: isDarkMode ? Colors.white : Colors.black87),
                      maxLines: 1),
                  const SizedBox(height: 6),
                  Text(statusLabel,
                      style: TextStyle(
                          fontSize: 12,
                          color: statusColor,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(Formatters.formatDate(order.createdAt),
                      style: TextStyle(
                          fontSize: 11,
                          color:
                              isDarkMode ? Colors.white54 : Colors.grey[500])),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(Formatters.formatCurrency(order.totalAmount),
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppTheme.primaryColor)),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(
                      order.pickupMethod == 'ambil_sendiri'
                          ? 'Ambil Sendiri'
                          : 'Diantar Kurir',
                      style: TextStyle(
                          fontSize: 9,
                          color: statusColor,
                          fontWeight: FontWeight.w500)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
