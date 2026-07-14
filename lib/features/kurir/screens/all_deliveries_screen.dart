import 'package:flutter/material.dart';
import '../../../models/order_model.dart';
import '../../../theme/app_theme.dart';

class AllDeliveriesScreen extends StatefulWidget {
  final List<OrderModel> completedOrders;

  const AllDeliveriesScreen({
    super.key,
    required this.completedOrders,
  });

  @override
  State<AllDeliveriesScreen> createState() => _AllDeliveriesScreenState();
}

class _AllDeliveriesScreenState extends State<AllDeliveriesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  List<OrderModel> get _filteredOrders {
    if (_searchQuery.isEmpty) return widget.completedOrders;

    final query = _searchQuery.toLowerCase().trim();
    return widget.completedOrders.where((order) {
      final orderNumber = order.orderNumber.toLowerCase();
      final cleanOrderNumber = orderNumber.replaceAll('ord-', '');
      final cleanQuery = query.replaceAll('ord-', '');

      return orderNumber.contains(query) ||
          cleanOrderNumber.contains(cleanQuery) ||
          orderNumber.contains(cleanQuery) ||
          cleanOrderNumber.contains(query);
    }).toList();
  }

  String _fmt(double val) {
    return val.toStringAsFixed(0).replaceAllMapped(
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
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hh:$mm';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final filteredOrders = _filteredOrders;

    return Scaffold(
      backgroundColor:
          isDarkMode ? const Color(0xFF121212) : const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('Semua Riwayat Pengiriman'),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: AppTheme.primaryColor,
        elevation: 0,
      ),
      body: Column(
        children: [
          // ✅ SEARCH BAR
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.trim();
                });
              },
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
                          setState(() {
                            _searchQuery = '';
                          });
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
          // ✅ LIST RIWAYAT
          Expanded(
            child: filteredOrders.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.history,
                          size: 64,
                          color:
                              isDarkMode ? Colors.grey[600] : Colors.grey[300],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'Tidak ada hasil untuk "$_searchQuery"'
                              : 'Belum ada riwayat pengiriman',
                          style: TextStyle(
                            fontSize: 15,
                            color:
                                isDarkMode ? Colors.white70 : Colors.grey[500],
                          ),
                        ),
                        if (_searchQuery.isNotEmpty)
                          TextButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                            child: Text(
                              'Hapus pencarian',
                              style: TextStyle(color: AppTheme.primaryColor),
                            ),
                          ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredOrders.length,
                    itemBuilder: (context, index) {
                      final order = filteredOrders[index];
                      return _buildHistoryCard(order, isDarkMode);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(OrderModel order, bool isDarkMode) {
    final commission = order.shippingCost * 0.8;
    final displayDate = order.completedAt ?? order.createdAt;
    final dateStr = _fmtDate(displayDate);

    final now = DateTime.now();
    final isToday = displayDate.year == now.year &&
        displayDate.month == now.month &&
        displayDate.day == now.day;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child:
                  const Icon(Icons.check_circle, color: Colors.green, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(order.orderNumber,
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color:
                                  isDarkMode ? Colors.white : Colors.black87)),
                      if (isToday) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('Hari Ini',
                              style: TextStyle(
                                  color: Colors.orange,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    order.receiverName.isNotEmpty
                        ? order.receiverName
                        : order.deliveryAddress,
                    style: TextStyle(
                        fontSize: 12,
                        color: isDarkMode ? Colors.white70 : Colors.grey[600]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(dateStr,
                      style: TextStyle(
                          fontSize: 11,
                          color:
                              isDarkMode ? Colors.white54 : Colors.grey[400])),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '+Rp ${_fmt(commission)}',
                  style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
                Text('${order.distance.toStringAsFixed(1)} km',
                    style: TextStyle(
                        fontSize: 11,
                        color: isDarkMode ? Colors.white54 : Colors.grey[400])),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
