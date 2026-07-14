import 'dart:async';
import 'package:flutter/material.dart';
import '../../../models/order_model.dart';
import '../../../services/order_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/package_helper.dart';

class OrderManagementScreen extends StatefulWidget {
  const OrderManagementScreen({super.key});

  @override
  State<OrderManagementScreen> createState() => _OrderManagementScreenState();
}

class _OrderManagementScreenState extends State<OrderManagementScreen> {
  final _orderService = OrderService();
  StreamSubscription? _sub;
  List<OrderModel> _orders = [];
  List<OrderModel> _filtered = [];
  bool _isLoading = true;
  String _selectedStatus = 'all';

  // ✅ TAMBAHAN: Untuk pencarian
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final _statuses = [
    'all',
    'pending',
    'processing',
    'delivering',
    'completed',
    'cancelled'
  ];

  @override
  void initState() {
    super.initState();
    _loadOrders();
    _startRealtime();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOrders() async {
    setState(() => _isLoading = true);
    final orders = await _orderService.getAllOrders();
    setState(() {
      _orders = orders;
      _applyFilter();
      _isLoading = false;
    });
  }

  void _startRealtime() {
    _sub = _orderService.streamAllOrders().listen((data) {
      if (!mounted) return;
      setState(() {
        _orders = data.map((j) => OrderModel.fromJson(j)).toList();
        _applyFilter();
      });
    });
  }

  void _applyFilter() {
    // Filter berdasarkan status
    List<OrderModel> filteredByStatus;
    if (_selectedStatus == 'all') {
      filteredByStatus = List.from(_orders);
    } else {
      filteredByStatus =
          _orders.where((o) => o.orderStatus == _selectedStatus).toList();
    }

    // ✅ Filter berdasarkan pencarian (nomor order)
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase().trim();
      _filtered = filteredByStatus.where((o) {
        // Cari di order number
        final orderNumber = o.orderNumber.toLowerCase();
        // Hapus prefix "ORD-" jika ada, lalu cari
        final cleanOrderNumber = orderNumber.replaceAll('ord-', '');
        final cleanQuery = query.replaceAll('ord-', '');

        return orderNumber.contains(query) ||
            cleanOrderNumber.contains(cleanQuery) ||
            orderNumber.contains(cleanQuery) ||
            cleanOrderNumber.contains(query);
      }).toList();
    } else {
      _filtered = filteredByStatus;
    }
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value.trim();
      _applyFilter();
    });
  }

  String _fmt(double v) {
    return v.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  String _fmtDate(DateTime dt) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Ags',
      'Sep',
      'Okt',
      'Nov',
      'Des'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'all':
        return 'All';
      case 'pending':
        return 'Pending';
      case 'processing':
        return 'Processing';
      case 'delivering':
        return 'Delivering';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return s;
    }
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'pending':
        return const Color(0xFFF59E0B);
      case 'processing':
        return const Color(0xFF3B82F6);
      case 'delivering':
        return const Color(0xFF8B5CF6);
      case 'completed':
        return const Color(0xFF10B981);
      case 'cancelled':
        return const Color(0xFFEF4444);
      default:
        return Colors.grey;
    }
  }

  // ✅ TAMBAH: Method untuk mendapatkan status yang tersedia
  List<String> _getAvailableStatuses(OrderModel order) {
    final currentStatus = order.orderStatus;

    if (currentStatus == 'pending') {
      return ['processing', 'completed', 'cancelled'];
    }

    if (currentStatus == 'processing' || currentStatus == 'delivering') {
      return ['completed', 'cancelled'];
    }

    return ['completed', 'cancelled'];
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : Colors.grey[50],
      body: Column(
        children: [
          // ✅ SEARCH BAR (TAMBAHAN)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                          color: isDarkMode ? Colors.white54 : Colors.grey[400],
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
                    color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                      color: AppTheme.primaryColor, width: 1.5),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
          // Filter bar
          Container(
            color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _statuses.map((s) {
                  final isSelected = _selectedStatus == s;
                  final count = s == 'all'
                      ? _orders.length
                      : _orders.where((o) => o.orderStatus == s).length;
                  final color = _statusColor(s);
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: FilterChip(
                      label: Text('${_statusLabel(s)} ($count)'),
                      selected: isSelected,
                      onSelected: (_) => setState(() {
                        _selectedStatus = s;
                        _applyFilter();
                      }),
                      backgroundColor:
                          isDarkMode ? Colors.grey[800] : Colors.grey[100],
                      selectedColor: color.withOpacity(0.1),
                      checkmarkColor: color,
                      labelStyle: TextStyle(
                        color: isSelected
                            ? color
                            : (isDarkMode ? Colors.white70 : Colors.grey[600]),
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.normal,
                        fontSize: 13,
                      ),
                      side: BorderSide(
                        color: isSelected
                            ? color
                            : (isDarkMode
                                ? Colors.grey[700]!
                                : Colors.grey[300]!),
                        width: 1,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1),

          // Order list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.inbox_outlined,
                              size: 60,
                              color: isDarkMode
                                  ? Colors.grey[600]
                                  : Colors.grey[300],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? 'Tidak ada hasil untuk "$_searchQuery"'
                                  : 'No orders found',
                              style: TextStyle(
                                color: isDarkMode
                                    ? Colors.white70
                                    : Colors.grey[500],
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
                                  style:
                                      TextStyle(color: AppTheme.primaryColor),
                                ),
                              ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadOrders,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _filtered.length,
                          itemBuilder: (ctx, i) =>
                              _buildOrderCard(_filtered[i], isDarkMode),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(OrderModel order, bool isDarkMode) {
    final statusColor = _statusColor(order.orderStatus);
    final receiverName =
        order.receiverName.isNotEmpty ? order.receiverName : '-';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color: isDarkMode ? Colors.grey[800]! : Colors.grey[100]!),
      ),
      color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
      child: InkWell(
        onTap: () => _showOrderDetail(order),
        borderRadius: BorderRadius.circular(16),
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
                          color: isDarkMode ? Colors.white : Colors.black87),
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
                      order.statusLabel,
                      style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.person_outline,
                                size: 14,
                                color: isDarkMode
                                    ? Colors.white54
                                    : Colors.grey[500]),
                            const SizedBox(width: 4),
                            Text(receiverName,
                                style: TextStyle(
                                    fontSize: 13,
                                    color: isDarkMode
                                        ? Colors.white
                                        : Colors.black87)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.shopping_bag_outlined,
                                size: 14,
                                color: isDarkMode
                                    ? Colors.white54
                                    : Colors.grey[500]),
                            const SizedBox(width: 4),
                            Text(
                              PackageHelper.getDisplay(
                                  order.packageId, order.quantity),
                              style: TextStyle(
                                  fontSize: 13,
                                  color: isDarkMode
                                      ? Colors.white
                                      : Colors.black87),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.access_time,
                                size: 14,
                                color: isDarkMode
                                    ? Colors.white54
                                    : Colors.grey[500]),
                            const SizedBox(width: 4),
                            Text(_fmtDate(order.createdAt),
                                style: TextStyle(
                                    fontSize: 12,
                                    color: isDarkMode
                                        ? Colors.white54
                                        : Colors.grey[500])),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Rp ${_fmt(order.totalAmount)}',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: isDarkMode ? Colors.white : Colors.black87),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: order.paymentStatus == 'paid'
                              ? Colors.green.withOpacity(0.1)
                              : Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          order.paymentStatus == 'paid' ? 'Paid' : 'Pending',
                          style: TextStyle(
                            color: order.paymentStatus == 'paid'
                                ? Colors.green
                                : Colors.orange,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOrderDetail(OrderModel order) {
    final statusColor = _statusColor(order.orderStatus);
    final isFinalStatus =
        order.orderStatus == 'completed' || order.orderStatus == 'cancelled';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (_, scrollCtrl) => SingleChildScrollView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.orderNumber,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      order.statusLabel,
                      style: TextStyle(
                          color: statusColor, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              _detailRow('Customer ID', order.customerId),
              _detailRow('Kurir ID', order.kurirId ?? '-'),
              _detailRow('Package',
                  PackageHelper.getDisplay(order.packageId, order.quantity)),
              _detailRow('Receiver',
                  order.receiverName.isNotEmpty ? order.receiverName : '-'),
              _detailRow('Phone',
                  order.receiverPhone.isNotEmpty ? order.receiverPhone : '-'),
              _detailRow(
                  'Address',
                  order.deliveryAddress.isNotEmpty
                      ? order.deliveryAddress
                      : '-'),
              _detailRow('Distance', '${order.distance.toStringAsFixed(1)} km'),
              _detailRow('Shipping Fee', 'Rp ${_fmt(order.shippingCost)}'),
              _detailRow('Total', 'Rp ${_fmt(order.totalAmount)}'),
              _detailRow('Payment',
                  order.paymentStatus == 'paid' ? '✅ Paid' : '⏳ Pending'),
              _detailRow('Order Date', _fmtDate(order.createdAt)),
              if (order.completedAt != null)
                _detailRow('Completed', _fmtDate(order.completedAt!)),
              if (!isFinalStatus) ...[
                const Divider(height: 24),
                const Text('Update Status',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _getAvailableStatuses(order)
                      .map((s) => ActionChip(
                            label: Text(_statusLabel(s),
                                style: TextStyle(fontSize: 12)),
                            onPressed: () async {
                              Navigator.pop(ctx);
                              await _orderService.updateOrderStatus(
                                  order.id, s);
                              await _loadOrders();
                            },
                            backgroundColor: _statusColor(s).withOpacity(0.1),
                            side: BorderSide(
                                color: _statusColor(s).withOpacity(0.3)),
                          ))
                      .toList(),
                ),
              ] else ...[
                const Divider(height: 24),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_outline,
                          size: 16, color: Colors.grey),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          order.orderStatus == 'completed'
                              ? 'Pesanan sudah selesai, tidak dapat diubah lagi.'
                              : 'Pesanan sudah dibatalkan, tidak dapat diubah lagi.',
                          style:
                              TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text('$label:',
                style: TextStyle(color: Colors.grey[600], fontSize: 13)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
