import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/order_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/order_service.dart';
import '../../../theme/app_theme.dart';
import 'all_deliveries_screen.dart'; // atau path yang sesuai

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  final OrderService _orderService = OrderService();
  StreamSubscription? _realtimeSub;

  bool _isLoading = true;
  double _totalEarnings = 0;
  double _todayEarnings = 0;
  double _weekEarnings = 0;
  int _totalDeliveries = 0;
  int _todayDeliveries = 0;
  List<OrderModel> _completedOrders = [];
  String? _kurirId;

  @override
  void initState() {
    super.initState();
    _initKurir();
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    super.dispose();
  }

  Future<void> _initKurir() async {
    final user = context.read<AuthProvider>().currentUser;
    _kurirId = user?.id;
    await _loadData();
    _startRealtime();
  }

  Future<void> _loadData() async {
    if (_kurirId == null) return;
    setState(() => _isLoading = true);
    try {
      final earnings = await _orderService.getKurirEarnings(_kurirId!);
      final completed = await _orderService.getKurirCompletedOrders(_kurirId!);

      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      int todayCount = 0;
      for (final o in completed) {
        final dt = o.completedAt ?? o.createdAt;
        if (!dt.isBefore(todayStart)) todayCount++;
      }

      setState(() {
        _totalEarnings = earnings['total'] as double? ?? 0;
        _todayEarnings = earnings['today'] as double? ?? 0;
        _weekEarnings = earnings['week'] as double? ?? 0;
        _totalDeliveries = earnings['deliveries'] as int? ?? 0;
        _todayDeliveries = todayCount;
        _completedOrders = completed;
      });
    } catch (e) {
      print('❌ Earnings error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memuat data pendapatan'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _startRealtime() {
    _realtimeSub = _orderService.streamAllOrders().listen((data) {
      if (!mounted || _kurirId == null) return;

      final all = data.map((j) => OrderModel.fromJson(j)).toList();
      final completed = all
          .where((o) => o.kurirId == _kurirId && o.orderStatus == 'completed')
          .toList();

      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final weekAgo = now.subtract(const Duration(days: 7));

      double total = 0, today = 0, week = 0;
      int totalCount = 0, todayCount = 0;

      for (final o in completed) {
        final share = o.shippingCost * 0.8;
        total += share;
        totalCount++;

        final dt = o.completedAt ?? o.createdAt;
        if (!dt.isBefore(todayStart)) {
          today += share;
          todayCount++;
        }
        if (dt.isAfter(weekAgo)) week += share;
      }

      setState(() {
        _totalEarnings = total;
        _todayEarnings = today;
        _weekEarnings = week;
        _totalDeliveries = totalCount;
        _todayDeliveries = todayCount;
        _completedOrders = completed
          ..sort((a, b) => (b.completedAt ?? b.createdAt)
              .compareTo(a.completedAt ?? a.createdAt));
      });
    });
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

  void _navigateToAllDeliveries() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AllDeliveriesScreen(
          completedOrders: _completedOrders,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDarkMode ? const Color(0xFF121212) : const Color(0xFFF4F6FA),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTotalCard(isDarkMode),
                    const SizedBox(height: 16),
                    _buildPeriodRow(isDarkMode),
                    const SizedBox(height: 20),
                    _buildHistorySection(isDarkMode),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildTotalCard(bool isDarkMode) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green[700]!, Colors.green[500]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Total Pendapatan',
              style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 6),
          Text(
            'Rp ${_fmt(_totalEarnings)}',
            style: const TextStyle(
                color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _miniStat(Icons.check_circle_outline, '$_totalDeliveries Selesai',
                  Colors.white70),
              const SizedBox(width: 20),
              _miniStat(
                  Icons.today, '$_todayDeliveries Hari Ini', Colors.white70),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              '💡 Komisi = 80% dari ongkos kirim per pesanan',
              style: TextStyle(color: Colors.white, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodRow(bool isDarkMode) {
    return Row(
      children: [
        Expanded(
          child: _periodCard(
            label: 'Hari Ini',
            amount: _todayEarnings,
            count: _todayDeliveries,
            icon: Icons.wb_sunny_outlined,
            color: Colors.orange,
            isDarkMode: isDarkMode,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _periodCard(
            label: '7 Hari',
            amount: _weekEarnings,
            count: null,
            icon: Icons.date_range,
            color: Colors.purple,
            isDarkMode: isDarkMode,
          ),
        ),
      ],
    );
  }

  Widget _periodCard({
    required String label,
    required double amount,
    required int? count,
    required IconData icon,
    required Color color,
    required bool isDarkMode,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Rp ${_fmt(amount)}',
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 17),
          ),
          if (count != null) ...[
            const SizedBox(height: 2),
            Text('$count pengiriman',
                style: TextStyle(
                    fontSize: 11,
                    color: isDarkMode ? Colors.white54 : Colors.grey[500])),
          ],
          const SizedBox(height: 4),
          Text('Berdasarkan waktu selesai',
              style: TextStyle(
                  fontSize: 10,
                  color: isDarkMode ? Colors.white54 : Colors.grey[400])),
        ],
      ),
    );
  }

  // ✅ HISTORY SECTION - HANYA 4 RIWAYAT + PANAH
  Widget _buildHistorySection(bool isDarkMode) {
    // Hanya ambil 4 pertama
    final displayOrders = _completedOrders.take(4).toList();
    final hasMore = _completedOrders.length > 4;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Riwayat Pengiriman',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: isDarkMode ? Colors.white : Colors.black87,
              ),
            ),
            if (hasMore)
              GestureDetector(
                onTap: _navigateToAllDeliveries,
                child: Row(
                  children: [
                    Text(
                      '${_completedOrders.length} total',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDarkMode ? Colors.white54 : Colors.grey[500],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: isDarkMode ? Colors.white54 : Colors.grey[400],
                    ),
                  ],
                ),
              )
            else
              Text(
                '${_completedOrders.length} total',
                style: TextStyle(
                  fontSize: 12,
                  color: isDarkMode ? Colors.white54 : Colors.grey[500],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_completedOrders.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  Icon(Icons.history,
                      size: 60,
                      color: isDarkMode ? Colors.grey[600] : Colors.grey[300]),
                  const SizedBox(height: 12),
                  Text('Belum ada riwayat pengiriman',
                      style: TextStyle(
                          color:
                              isDarkMode ? Colors.white70 : Colors.grey[400])),
                ],
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: displayOrders.length,
            itemBuilder: (_, i) =>
                _buildHistoryCard(displayOrders[i], isDarkMode),
          ),
      ],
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

  Widget _miniStat(IconData icon, String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(color: color, fontSize: 12)),
      ],
    );
  }
}
