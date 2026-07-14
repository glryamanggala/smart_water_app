import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/order_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/order_service.dart';
import '../../../theme/app_theme.dart';
import 'delivery_screen.dart';

class KurirDashboardScreen extends StatefulWidget {
  const KurirDashboardScreen({super.key});

  @override
  State<KurirDashboardScreen> createState() => _KurirDashboardScreenState();
}

class _KurirDashboardScreenState extends State<KurirDashboardScreen> {
  final _orderService = OrderService();
  StreamSubscription? _realtimeSub;

  bool _isLoading = true;

  // Stats realtime
  int _todayOrders = 0;
  int _totalCompleted = 0;
  int _activeOrders = 0;
  double _totalEarnings = 0;
  int _pendingCount = 0;

  List<OrderModel> _activeOrderList = [];

  String? _kurirId;
  String _kurirName = '';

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
    _kurirName = user?.name ?? 'Kurir';
    await _loadData();
    _startRealtime();
  }

  Future<void> _loadData() async {
    if (_kurirId == null) return;
    setState(() => _isLoading = true);
    try {
      final stats = await _orderService.getKurirDashboardStats(_kurirId!);
      final pending = await _orderService.getPendingOrders();
      final active = await _orderService.getKurirActiveOrders(_kurirId!);

      setState(() {
        _todayOrders = stats['today_orders'] as int;
        _totalCompleted = stats['total_completed'] as int;
        _activeOrders = stats['active_orders'] as int;
        _totalEarnings = stats['total_earnings'] as double;
        _pendingCount = pending.length;
        _activeOrderList = active;
      });
    } catch (e) {
      print('❌ Dashboard error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _startRealtime() {
    _realtimeSub = _orderService.streamAllOrders().listen((data) {
      if (!mounted || _kurirId == null) return;
      final all = data.map((j) => OrderModel.fromJson(j)).toList();

      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);

      int todayDone = 0, totalDone = 0, active = 0, pending = 0;
      double earnings = 0;

      for (final o in all) {
        if (o.orderStatus == 'pending' &&
            o.pickupMethod == 'diantar_kurir' &&
            (o.kurirId == null || o.kurirId!.isEmpty)) {
          pending++;
        }

        if (o.kurirId == _kurirId) {
          if (o.orderStatus == 'completed') {
            totalDone++;
            final share = o.shippingCost * 0.8;
            earnings += share;
            final completedAt = o.completedAt ?? o.createdAt;
            if (!completedAt.isBefore(todayStart)) todayDone++;
          } else if (['processing', 'delivering'].contains(o.orderStatus)) {
            active++;
          }
        }
      }

      final activeList = all
          .where((o) =>
              o.kurirId == _kurirId &&
              ['processing', 'delivering'].contains(o.orderStatus))
          .toList();

      setState(() {
        _todayOrders = todayDone;
        _totalCompleted = totalDone;
        _activeOrders = active;
        _totalEarnings = earnings;
        _pendingCount = pending;
        _activeOrderList = activeList;
      });
    });
  }

  String _fmt(double val) {
    return val.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  String _fmtShort(double val) {
    if (val >= 1000000) return '${(val / 1000000).toStringAsFixed(1)}jt';
    if (val >= 1000) return '${(val / 1000).toStringAsFixed(0)}rb';
    return val.toStringAsFixed(0);
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat Pagi';
    if (h < 15) return 'Selamat Siang';
    if (h < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDarkMode ? const Color(0xFF121212) : const Color(0xFFF5F7FA),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              color: AppTheme.primaryColor,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildGreetingCard(isDarkMode),
                    const SizedBox(height: 16),
                    _buildStatsGrid(isDarkMode),
                    const SizedBox(height: 16),
                    // ❌ BANNER PESANAN BARU DIHAPUS
                    _buildActiveOrdersSection(isDarkMode),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildGreetingCard(bool isDarkMode) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primaryColor, const Color(0xFF1565C0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.delivery_dining_outlined,
                color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_greeting(),
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 13)),
                Text(_kurirName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text(
                  'Komisi: Rp ${_fmt(_totalEarnings)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, color: Colors.greenAccent, size: 8),
                SizedBox(width: 4),
                Text('Live',
                    style: TextStyle(color: Colors.white, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(bool isDarkMode) {
    final items = [
      {
        'label': 'Hari Ini',
        'value': '$_todayOrders',
        'icon': Icons.today,
        'color': Colors.blue
      },
      {
        'label': 'Pendapatan',
        'value': 'Rp ${_fmtShort(_totalEarnings)}',
        'icon': Icons.payments,
        'color': Colors.green
      },
      {
        'label': 'Selesai',
        'value': '$_totalCompleted',
        'icon': Icons.check_circle,
        'color': Colors.teal
      },
      {
        'label': 'Perjalanan',
        'value': '$_activeOrders',
        'icon': Icons.delivery_dining,
        'color': _activeOrders > 0 ? Colors.orange : Colors.grey
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 1.3,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final color = item['color'] as Color;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(item['icon'] as IconData, color: color, size: 22),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['value'] as String,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item['label'] as String,
                    style: TextStyle(
                      color: isDarkMode ? Colors.white70 : Colors.grey[500],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActiveOrdersSection(bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Pengiriman Aktif',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDarkMode ? Colors.white : Colors.black87,
              ),
            ),
            if (_activeOrderList.isNotEmpty)
              Text(
                '${_activeOrderList.length}',
                style: TextStyle(
                    color: isDarkMode ? Colors.white54 : Colors.grey[500],
                    fontSize: 12),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_activeOrderList.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 32),
            decoration: BoxDecoration(
              color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Icon(Icons.inbox_outlined,
                    size: 48,
                    color: isDarkMode ? Colors.grey[600] : Colors.grey[300]),
                const SizedBox(height: 8),
                Text(
                  'Tidak ada pengiriman aktif',
                  style: TextStyle(
                      color: isDarkMode ? Colors.white54 : Colors.grey[400],
                      fontSize: 13),
                ),
              ],
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _activeOrderList.length,
            itemBuilder: (_, i) =>
                _buildActiveCard(_activeOrderList[i], isDarkMode),
          ),
      ],
    );
  }

  Widget _buildActiveCard(OrderModel order, bool isDarkMode) {
    final isProcessing = order.orderStatus == 'processing';
    final color = isProcessing ? Colors.blue : Colors.purple;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DeliveryScreen(order: order)),
      ).then((_) => _loadData()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isProcessing
                    ? Icons.store_outlined
                    : Icons.delivery_dining_outlined,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.orderNumber,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    order.receiverName.isNotEmpty
                        ? order.receiverName
                        : order.deliveryAddress,
                    style: TextStyle(
                        color: isDarkMode ? Colors.white54 : Colors.grey[500],
                        fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                order.statusLabel,
                style: TextStyle(
                    color: color, fontSize: 10, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
