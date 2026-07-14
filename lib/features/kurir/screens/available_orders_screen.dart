import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/order_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/order_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/package_helper.dart';
import 'delivery_screen.dart';

class AvailableOrdersScreen extends StatefulWidget {
  const AvailableOrdersScreen({super.key});

  @override
  State<AvailableOrdersScreen> createState() => _AvailableOrdersScreenState();
}

class _AvailableOrdersScreenState extends State<AvailableOrdersScreen>
    with SingleTickerProviderStateMixin {
  final _orderService = OrderService();
  late TabController _tabController;
  StreamSubscription? _realtimeSub;

  List<OrderModel> _pendingOrders = [];
  List<OrderModel> _myActiveOrders = [];
  List<OrderModel> _myCompletedOrders = [];
  bool _isLoading = true;
  bool _isAccepting = false;
  String? _kurirId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _initKurir();
  }

  @override
  void dispose() {
    _tabController.dispose();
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
      final pending = await _orderService.getPendingOrders();
      final active = await _orderService.getKurirActiveOrders(_kurirId!);
      final completed = await _orderService.getKurirCompletedOrders(_kurirId!);

      setState(() {
        _pendingOrders = pending;
        _myActiveOrders = active;
        _myCompletedOrders = completed;
      });
    } catch (e) {
      print('❌ Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _startRealtime() {
    _realtimeSub = _orderService.streamAllOrders().listen((data) {
      if (!mounted || _kurirId == null) return;
      final all = data.map((j) => OrderModel.fromJson(j)).toList();
      setState(() {
        _pendingOrders = all
            .where((o) =>
                o.orderStatus == 'pending' &&
                o.pickupMethod == 'diantar_kurir' &&
                (o.kurirId == null || o.kurirId!.isEmpty))
            .toList();
        _myActiveOrders = all
            .where((o) =>
                o.kurirId == _kurirId &&
                ['processing', 'delivering'].contains(o.orderStatus))
            .toList();
        _myCompletedOrders = all
            .where((o) => o.kurirId == _kurirId && o.orderStatus == 'completed')
            .toList();
      });
    });
  }

  Future<void> _acceptOrder(OrderModel order) async {
    if (_kurirId == null || _isAccepting) return;

    final confirm = await _showConfirmDialog(order);
    if (confirm != true) return;

    setState(() => _isAccepting = true);
    final success = await _orderService.kurirAcceptOrder(order.id, _kurirId!);
    setState(() => _isAccepting = false);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('✅ Pesanan diterima! Silakan menuju Stasiun Air.'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ));

      final updatedOrder =
          order.copyWith(orderStatus: 'processing', kurirId: _kurirId);

      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DeliveryScreen(order: updatedOrder)),
      );
      await _loadData();
    }
  }

  void _openDeliveryDetail(OrderModel order) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DeliveryScreen(order: order)),
    ).then((_) => _loadData());
  }

  String _fmt(double val) {
    return val.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  Future<bool?> _showConfirmDialog(OrderModel order) async {
    final receiverDisplay =
        order.receiverName.isNotEmpty ? order.receiverName : 'Belum ada nama';
    final phoneDisplay =
        order.receiverPhone.isNotEmpty ? order.receiverPhone : '-';
    final packageDisplay =
        PackageHelper.getDisplay(order.packageId, order.quantity);
    final commission = order.shippingCost * 0.8;

    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Terima Pesanan?', style: TextStyle(fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dialogRow(Icons.receipt, 'Order', order.orderNumber),
            _dialogRow(Icons.person, 'Penerima', receiverDisplay),
            _dialogRow(Icons.phone, 'Telepon', phoneDisplay),
            _dialogRow(Icons.location_on, 'Alamat',
                order.deliveryAddress.isNotEmpty ? order.deliveryAddress : '-'),
            _dialogRow(Icons.shopping_bag, 'Paket', packageDisplay),
            _dialogRow(Icons.straighten, 'Jarak',
                '${order.distance.toStringAsFixed(1)} km'),
            const Divider(),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('💰 Komisi Anda:',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    'Rp ${_fmt(commission)}',
                    style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 16),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Terima'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDarkMode ? const Color(0xFF121212) : const Color(0xFFF5F7FA),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: AppTheme.primaryColor,
                    labelColor: AppTheme.primaryColor,
                    unselectedLabelColor:
                        isDarkMode ? Colors.white70 : Colors.grey[500],
                    tabs: [
                      Tab(text: 'Tersedia (${_pendingOrders.length})'),
                      Tab(text: 'Aktif (${_myActiveOrders.length})'),
                      Tab(text: 'Selesai (${_myCompletedOrders.length})'),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildPendingTab(isDarkMode),
                      _buildActiveTab(isDarkMode),
                      _buildCompletedTab(isDarkMode),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildPendingTab(bool isDarkMode) {
    if (_pendingOrders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined,
                size: 64,
                color: isDarkMode ? Colors.grey[600] : Colors.grey[300]),
            const SizedBox(height: 16),
            Text('Tidak ada pesanan tersedia',
                style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.grey[500],
                    fontSize: 15)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _pendingOrders.length,
        itemBuilder: (_, i) => _buildPendingCard(_pendingOrders[i], isDarkMode),
      ),
    );
  }

  Widget _buildPendingCard(OrderModel order, bool isDarkMode) {
    final receiverName = order.receiverName.isNotEmpty
        ? order.receiverName
        : '(nama belum tersedia)';
    final receiverPhone =
        order.receiverPhone.isNotEmpty ? order.receiverPhone : '-';
    final address =
        order.deliveryAddress.isNotEmpty ? order.deliveryAddress : '-';
    final packageDisplay =
        PackageHelper.getDisplay(order.packageId, order.quantity);
    final commission = order.shippingCost * 0.8;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(order.orderNumber,
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: isDarkMode ? Colors.white : Colors.black87)),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('Menunggu Kurir',
                      style: TextStyle(
                          color: Colors.orange,
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _infoRow(
                Icons.person_outline, 'Penerima', receiverName, isDarkMode),
            const SizedBox(height: 6),
            _infoRow(
                Icons.phone_outlined, 'Telepon', receiverPhone, isDarkMode),
            const SizedBox(height: 6),
            _infoRow(Icons.location_on_outlined, 'Alamat', address, isDarkMode),
            const SizedBox(height: 6),
            _infoRow(Icons.shopping_bag_outlined, 'Paket', packageDisplay,
                isDarkMode),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('💰 Komisi Anda:',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  Text('Rp ${_fmt(commission)}',
                      style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 16)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isAccepting ? null : () => _acceptOrder(order),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(_isAccepting ? 'Memproses...' : 'Terima Pesanan',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTab(bool isDarkMode) {
    if (_myActiveOrders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delivery_dining_outlined,
                size: 64,
                color: isDarkMode ? Colors.grey[600] : Colors.grey[300]),
            const SizedBox(height: 16),
            Text('Tidak ada pengiriman aktif',
                style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.grey[500],
                    fontSize: 15)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _myActiveOrders.length,
        itemBuilder: (_, i) => _buildActiveCard(_myActiveOrders[i], isDarkMode),
      ),
    );
  }

  Widget _buildActiveCard(OrderModel order, bool isDarkMode) {
    final isProcessing = order.orderStatus == 'processing';
    final color = isProcessing ? Colors.blue : Colors.purple;
    final receiverName =
        order.receiverName.isNotEmpty ? order.receiverName : '-';
    final receiverPhone =
        order.receiverPhone.isNotEmpty ? order.receiverPhone : '-';

    return GestureDetector(
      onTap: () => _openDeliveryDetail(order),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: color.withOpacity(0.3), width: 1.5),
        ),
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(order.orderNumber,
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isDarkMode ? Colors.white : Colors.black87)),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(order.statusLabel,
                        style: TextStyle(
                            color: color,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _infoRow(
                  Icons.person_outline, 'Penerima', receiverName, isDarkMode),
              const SizedBox(height: 6),
              _infoRow(
                  Icons.phone_outlined, 'Telepon', receiverPhone, isDarkMode),
              const SizedBox(height: 6),
              _infoRow(
                  Icons.location_on_outlined,
                  'Alamat',
                  order.deliveryAddress.isNotEmpty
                      ? order.deliveryAddress
                      : '-',
                  isDarkMode),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                        isProcessing
                            ? Icons.location_on
                            : Icons.delivery_dining,
                        color: color,
                        size: 16),
                    const SizedBox(width: 6),
                    Text(
                      isProcessing
                          ? 'Tap → Konfirmasi Tiba di Stasiun'
                          : 'Tap → Selesaikan Pengiriman',
                      style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w600,
                          fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompletedTab(bool isDarkMode) {
    if (_myCompletedOrders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline,
                size: 64,
                color: isDarkMode ? Colors.grey[600] : Colors.grey[300]),
            const SizedBox(height: 16),
            Text('Belum ada pengiriman selesai',
                style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.grey[500],
                    fontSize: 15)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _myCompletedOrders.length,
        itemBuilder: (_, i) =>
            _buildCompletedCard(_myCompletedOrders[i], isDarkMode),
      ),
    );
  }

  Widget _buildCompletedCard(OrderModel order, bool isDarkMode) {
    final commission = order.shippingCost * 0.8;
    final dt = order.completedAt ?? order.createdAt;
    final dateStr =
        '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.check_circle, color: Colors.green, size: 24),
        ),
        title: Text(order.orderNumber,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: isDarkMode ? Colors.white : Colors.black87)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                order.receiverName.isNotEmpty
                    ? order.receiverName
                    : order.deliveryAddress,
                style: TextStyle(
                    fontSize: 12,
                    color: isDarkMode ? Colors.white70 : Colors.grey[600]),
                maxLines: 1),
            Text(dateStr,
                style: TextStyle(
                    fontSize: 11,
                    color: isDarkMode ? Colors.white54 : Colors.grey[400])),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('+Rp ${_fmt(commission)}',
                style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 14)),
            Text('${order.distance.toStringAsFixed(1)} km',
                style: TextStyle(
                    fontSize: 11,
                    color: isDarkMode ? Colors.white54 : Colors.grey[400])),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, bool isDarkMode) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon,
            size: 15, color: isDarkMode ? Colors.white54 : Colors.grey[500]),
        const SizedBox(width: 6),
        Text('$label: ',
            style: TextStyle(
                color: isDarkMode ? Colors.white54 : Colors.grey[500],
                fontSize: 13)),
        Expanded(
          child: Text(value,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: isDarkMode ? Colors.white : Colors.black87),
              maxLines: 2),
        ),
      ],
    );
  }

  Widget _dialogRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: Colors.grey[500]),
          const SizedBox(width: 6),
          SizedBox(
              width: 60,
              child: Text('$label:',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12))),
          Expanded(
              child: Text(value,
                  style: const TextStyle(
                      fontWeight: FontWeight.w500, fontSize: 13))),
        ],
      ),
    );
  }
}
