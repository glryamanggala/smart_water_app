import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/order_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/order_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/app_loader.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  // ✅ TAMBAHAN: Untuk pencarian
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _startRealtimeOrders();
  }

  @override
  void dispose() {
    _stopRealtimeOrders();
    _searchController.dispose();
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

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value.trim();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Consumer<OrderProvider>(
        builder: (context, orderProvider, _) {
          if (orderProvider.isLoading && orderProvider.orders.isEmpty) {
            return const AppLoader();
          }

          // HANYA TAMPILKAN COMPLETED DAN CANCELLED
          var historyOrders = orderProvider.orders.where((order) {
            return order.orderStatus == 'completed' ||
                order.orderStatus == 'cancelled';
          }).toList();

          // ✅ Filter berdasarkan pencarian
          if (_searchQuery.isNotEmpty) {
            final query = _searchQuery.toLowerCase().trim();
            historyOrders = historyOrders.where((order) {
              final orderNumber = order.orderNumber.toLowerCase();
              final cleanOrderNumber = orderNumber.replaceAll('ord-', '');
              final cleanQuery = query.replaceAll('ord-', '');

              return orderNumber.contains(query) ||
                  cleanOrderNumber.contains(cleanQuery) ||
                  orderNumber.contains(cleanQuery) ||
                  cleanOrderNumber.contains(query);
            }).toList();
          }

          if (historyOrders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.history_outlined,
                    size: 64,
                    color: isDarkMode ? Colors.grey[600] : Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _searchQuery.isNotEmpty
                        ? 'Tidak ada hasil untuk "$_searchQuery"'
                        : 'Tidak ada riwayat pesanan',
                    style: TextStyle(
                      fontSize: 15,
                      color: isDarkMode ? Colors.white70 : Colors.grey[500],
                    ),
                  ),
                  if (_searchQuery.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                      child: Text(
                        'Hapus pencarian',
                        style: TextStyle(color: AppTheme.primaryColor),
                      ),
                    ),
                ],
              ),
            );
          }

          return Column(
            children: [
              // ✅ SEARCH BAR
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Cari nomor pesanan...',
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: isDarkMode ? Colors.white54 : Colors.grey[400],
                    ),
                    prefixIcon: Icon(
                      Icons.search,
                      color: isDarkMode ? Colors.white54 : Colors.grey[400],
                      size: 20,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              Icons.clear,
                              color: isDarkMode
                                  ? Colors.white54
                                  : Colors.grey[400],
                              size: 18,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color:
                            isDarkMode ? Colors.grey[700]! : Colors.grey[300]!,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color:
                            isDarkMode ? Colors.grey[700]! : Colors.grey[300]!,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                          color: AppTheme.primaryColor, width: 1.5),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    filled: true,
                    fillColor:
                        isDarkMode ? const Color(0xFF2A2A2A) : Colors.grey[50],
                  ),
                  style: TextStyle(
                    fontSize: 13,
                    color: isDarkMode ? Colors.white : Colors.black87,
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {},
                  color: AppTheme.primaryColor,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: historyOrders.length,
                    itemBuilder: (context, index) {
                      final order = historyOrders[index];
                      return _buildHistoryCard(context, order, isDarkMode);
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHistoryCard(
      BuildContext context, OrderModel order, bool isDarkMode) {
    final isCompleted = order.orderStatus == 'completed';
    final statusColor = isCompleted ? Colors.green : Colors.red;
    final statusLabel = isCompleted ? 'Selesai' : 'Dibatalkan';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
            color: isDarkMode ? Colors.grey[800]! : Colors.grey[100]!),
      ),
      color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
      child: InkWell(
        onTap: () {
          Navigator.pushNamed(
            context,
            '/customer_tracking',
            arguments: order.id,
          );
        },
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      order.orderNumber,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: isDarkMode ? Colors.white : Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Formatters.formatDate(order.createdAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: isDarkMode ? Colors.white54 : Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            order.pickupMethod == 'ambil_sendiri'
                                ? Icons.store_outlined
                                : Icons.delivery_dining_outlined,
                            size: 12,
                            color: isDarkMode ? Colors.white54 : Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            order.pickupMethod == 'ambil_sendiri'
                                ? 'Ambil Sendiri'
                                : 'Diantar Kurir',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDarkMode ? Colors.white54 : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Text(
                    Formatters.formatCurrency(order.totalAmount),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryColor,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.pushNamed(
                      context,
                      '/customer_tracking',
                      arguments: order.id,
                    );
                  },
                  icon: Icon(Icons.chevron_right,
                      size: 18, color: AppTheme.primaryColor),
                  label: Text(
                    'Lihat Detail',
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 0),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
