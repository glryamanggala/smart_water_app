import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../models/order_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/order_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';
import '../../../utils/package_helper.dart';

class _PackageItem {
  final String id;
  final String name;
  final double price;
  const _PackageItem(
      {required this.id, required this.name, required this.price});
}

// ✅ UPDATE HARGA SESUAI TABEL
const _packages = [
  _PackageItem(id: '1', name: '600 ml', price: 700), // ✅ Rp 700
  _PackageItem(id: '2', name: '1.500 ml', price: 1200), // ✅ Rp 1.200
  _PackageItem(id: '3', name: '5.000 ml', price: 2500), // ✅ Rp 2.500
  _PackageItem(id: '4', name: '19.000 ml (Galon)', price: 6000), // ✅ Rp 6.000
];

class POSScreen extends StatefulWidget {
  const POSScreen({super.key});

  @override
  State<POSScreen> createState() => _POSScreenState();
}

class _POSScreenState extends State<POSScreen>
    with SingleTickerProviderStateMixin {
  final OrderService _orderService = OrderService();
  StreamSubscription? _sub;
  late TabController _tabCtrl;

  bool _isLoading = true;
  List<OrderModel> _appOrders = [];
  List<OrderModel> _completedToday = [];

  // Untuk Manual Order
  _PackageItem _selectedPackage = _packages.first;
  int _quantity = 1;
  bool _isCreating = false;

  // Untuk dialog pembayaran
  double _customerMoney = 0;
  bool _hasInputMoney = false;
  final TextEditingController _moneyController = TextEditingController();

  double get _total => _selectedPackage.price * _quantity;
  double get _change => _customerMoney - _total;

  String _formatCurrency(double amount) {
    final formatter = NumberFormat('#,###', 'id_ID');
    return formatter.format(amount);
  }

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _loadData();
    _startRealtime();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _tabCtrl.dispose();
    _moneyController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final all = await _orderService.getAllOrders();
      _processOrders(all);
    } catch (e) {
      print('❌ Error loading data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _startRealtime() {
    _sub = _orderService.streamAllOrders().listen((data) {
      if (!mounted) return;
      _processOrders(data.map((j) => OrderModel.fromJson(j)).toList());
    });
  }

  void _processOrders(List<OrderModel> all) {
    final todayStart =
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    setState(() {
      _appOrders = all
          .where((o) =>
              o.pickupMethod == 'ambil_sendiri' &&
              ['pending', 'processing'].contains(o.orderStatus))
          .toList();
      _completedToday = all
          .where((o) =>
              o.orderStatus == 'completed' &&
              !(o.completedAt ?? o.createdAt).isBefore(todayStart))
          .toList();
    });
  }

  String _fmt(double v) => _formatCurrency(v);

  String _fmtDate(DateTime dt) {
    final m = [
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
    return '${dt.day} ${m[dt.month - 1]}, ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red : Colors.green,
      behavior: SnackBarBehavior.floating,
    ));
  }

  Future<bool?> _showConfirmDialog({
    required String title,
    required Widget content,
    required String confirmLabel,
    required Color confirmColor,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(fontSize: 16)),
        content: content,
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: confirmColor,
              foregroundColor: Colors.white,
            ),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }

  Widget _dRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
              width: 50,
              child: Text('$label:',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12))),
          Expanded(
              child: Text(value,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13))),
        ],
      ),
    );
  }

  // Proses order dari aplikasi (Tab 1)
  Future<void> _processAppOrder(OrderModel order) async {
    final confirm = await _showConfirmDialog(
      title: 'Proses Pesanan?',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _dRow('Order', order.orderNumber),
          _dRow('Paket',
              PackageHelper.getFullDisplay(order.packageId, order.quantity)),
          _dRow('Total', 'Rp ${_fmt(order.totalAmount)}'),
          _dRow('Bayar', order.paymentStatus == 'paid' ? '✅ Lunas' : '💳 COD'),
        ],
      ),
      confirmLabel: 'Selesai',
      confirmColor: Colors.green,
    );
    if (confirm != true) return;

    final ok = await _orderService.updateOrderStatus(order.id, 'completed');
    if (ok && mounted) _snack('✅ ${order.orderNumber} selesai!');
  }

  // Show payment dialog dengan input uang customer
  Future<void> _showPaymentDialog() async {
    _customerMoney = 0;
    _hasInputMoney = false;
    _moneyController.clear();

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Row(
              children: [
                Icon(Icons.receipt_long, color: Colors.orange, size: 28),
                SizedBox(width: 10),
                Text('Rincian Pembayaran',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Rincian Pesanan
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Rincian Pesanan',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 8),
                        _detailRow(
                            'Paket', '${_selectedPackage.name} × $_quantity'),
                        const SizedBox(height: 4),
                        _detailRow('Harga per unit',
                            'Rp ${_fmt(_selectedPackage.price)}'),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 16)),
                            Text('Rp ${_fmt(_total)}',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: AppTheme.primaryColor)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Input Uang Customer
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.blue.withOpacity(0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Uang Customer',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _moneyController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                          decoration: InputDecoration(
                            prefixText: 'Rp ',
                            hintText: '0',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                          ),
                          onChanged: (value) {
                            final numeric =
                                value.replaceAll(RegExp(r'[^0-9]'), '');
                            final money = double.tryParse(numeric) ?? 0;

                            final formatted = _formatCurrency(money);
                            if (_moneyController.text != formatted &&
                                formatted != 'Rp 0') {
                              _moneyController.value = TextEditingValue(
                                text: formatted,
                                selection: TextSelection.collapsed(
                                    offset: formatted.length),
                              );
                            }

                            setStateDialog(() {
                              _customerMoney = money;
                              _hasInputMoney = money > 0;
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Kembalian',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 14)),
                            if (_hasInputMoney)
                              Text(
                                _customerMoney >= _total
                                    ? 'Rp ${_fmt(_change)}'
                                    : 'Kurang Rp ${_fmt(_total - _customerMoney)}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: _customerMoney >= _total
                                      ? Colors.green
                                      : Colors.red,
                                ),
                              )
                            else
                              Text(
                                '-',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey[400],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal', style: TextStyle(fontSize: 14)),
              ),
              ElevatedButton(
                onPressed: _customerMoney >= _total
                    ? () => Navigator.pop(ctx, true)
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Bayar',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );

    if (result == true) {
      await _createManualOrder();
    }
  }

  Widget _detailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
      ],
    );
  }

  // Buat pesanan manual
  Future<void> _createManualOrder() async {
    setState(() => _isCreating = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final petugas = authProvider.currentUser;

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final orderNumber = 'POS-${timestamp.toString().substring(0, 10)}';

      final order = OrderModel(
        id: 'ORDER-$timestamp',
        orderNumber: orderNumber,
        customerId: petugas?.id ?? 'manual',
        packageId: _selectedPackage.id,
        quantity: _quantity,
        pickupMethod: 'ambil_sendiri',
        receiverName: 'Customer Walk-in',
        receiverPhone: '',
        deliveryAddress: 'Ambil di stasiun',
        deliveryLat: 0,
        deliveryLng: 0,
        shippingCost: 0,
        distance: 0,
        totalAmount: _total,
        orderStatus: 'completed',
        createdAt: DateTime.now(),
        paymentStatus: 'paid',
        paymentMethod: 'tunai',
        notes:
            '[MANUAL] Pesanan langsung di stasiun | Bayar: Rp ${_fmt(_customerMoney)} | Kembali: Rp ${_fmt(_change)}',
        completedAt: DateTime.now(),
      );

      final success = await _orderService.createOrder(order);

      if (success && mounted) {
        _showReceiptDialog(orderNumber);

        setState(() {
          _selectedPackage = _packages.first;
          _quantity = 1;
        });
      } else {
        _snack('Gagal membuat pesanan', isError: true);
      }
    } catch (e) {
      _snack('Error: $e', isError: true);
    } finally {
      setState(() => _isCreating = false);
    }
  }

  void _showReceiptDialog(String orderNumber) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 32),
            SizedBox(width: 10),
            Text('Transaksi Berhasil',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          Text(orderNumber,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 4),
                          Text('${_selectedPackage.name} × $_quantity',
                              style: TextStyle(
                                  color: Colors.grey[600], fontSize: 12)),
                        ],
                      ),
                    ),
                    const Divider(height: 20),
                    _detailRow('Total', 'Rp ${_fmt(_total)}'),
                    const SizedBox(height: 8),
                    _detailRow('Uang Dibayar', 'Rp ${_fmt(_customerMoney)}'),
                    const SizedBox(height: 8),
                    _detailRow('Kembalian', 'Rp ${_fmt(_change)}'),
                    const Divider(height: 20),
                    Center(
                      child: Text(
                        'Terima kasih!',
                        style: TextStyle(color: Colors.grey[500], fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Cetak Struk',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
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
                // TabBar langsung di body
                Container(
                  color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                  child: TabBar(
                    controller: _tabCtrl,
                    indicatorColor: AppTheme.primaryColor,
                    labelColor: AppTheme.primaryColor,
                    unselectedLabelColor:
                        isDarkMode ? Colors.white70 : Colors.grey[500],
                    tabs: [
                      Tab(text: 'Aplikasi (${_appOrders.length})'),
                      const Tab(text: 'Manual'),
                      Tab(text: 'Hari Ini (${_completedToday.length})'),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabCtrl,
                    children: [
                      _buildAppOrdersTab(isDarkMode),
                      _buildManualOrderTab(isDarkMode),
                      _buildCompletedTab(isDarkMode),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  // TAB 1: APLIKASI
  Widget _buildAppOrdersTab(bool isDarkMode) {
    if (_appOrders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.phone_android,
                size: 70,
                color: isDarkMode ? Colors.grey[600] : Colors.grey[300]),
            const SizedBox(height: 14),
            Text('Tidak ada pesanan dari aplikasi',
                style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.grey[500])),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _appOrders.length,
        itemBuilder: (_, i) => _buildAppOrderCard(_appOrders[i], isDarkMode),
      ),
    );
  }

  Widget _buildAppOrderCard(OrderModel order, bool isDarkMode) {
    final isPaid = order.paymentStatus == 'paid';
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
                  child: Text(
                    order.orderNumber,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: isDarkMode ? Colors.white : Colors.black87),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20)),
                  child: const Text('📱 Via Aplikasi',
                      style: TextStyle(
                          color: Colors.blue,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const Divider(height: 14),
            Row(
              children: [
                Icon(Icons.shopping_bag_outlined,
                    size: 16,
                    color: isDarkMode ? Colors.white54 : Colors.grey[500]),
                const SizedBox(width: 8),
                Text(
                  PackageHelper.getFullDisplay(order.packageId, order.quantity),
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDarkMode ? Colors.white : Colors.black87),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Rp ${_fmt(order.totalAmount)}',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isPaid
                        ? Colors.green.withOpacity(0.1)
                        : Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(isPaid ? '✅ Lunas' : '💳 COD',
                      style: TextStyle(
                          color: isPaid ? Colors.green : Colors.orange,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            Text(_fmtDate(order.createdAt),
                style: TextStyle(
                    fontSize: 11,
                    color: isDarkMode ? Colors.white54 : Colors.grey[400])),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _processAppOrder(order),
                icon: const Icon(Icons.check_circle_outline, size: 20),
                label: const Text('Selesai - Customer Ambil',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // TAB 2: MANUAL ORDER
  Widget _buildManualOrderTab(bool isDarkMode) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.orange.withOpacity(0.25)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.storefront,
                      color: Colors.orange, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pesanan Manual',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: Colors.orange)),
                      Text('Untuk customer yang datang langsung ke stasiun',
                          style: TextStyle(
                              fontSize: 12, color: Colors.orange[800])),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Pilih Paket
          const Text('Pilih Paket',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemCount: _packages.length,
            itemBuilder: (context, index) {
              final pkg = _packages[index];
              final isSelected = _selectedPackage.id == pkg.id;
              return GestureDetector(
                onTap: () => setState(() => _selectedPackage = pkg),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.primaryColor
                          : (isDarkMode
                              ? Colors.grey[800]!
                              : Colors.grey[200]!),
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                                color: AppTheme.primaryColor.withOpacity(0.2),
                                blurRadius: 8)
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.water_drop_outlined,
                            size: 32, color: AppTheme.primaryColor),
                      ),
                      const SizedBox(height: 12),
                      Text(pkg.name,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color:
                                  isDarkMode ? Colors.white : Colors.black87)),
                      const SizedBox(height: 4),
                      Text(Formatters.formatCurrency(pkg.price),
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor)),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          // Jumlah
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Jumlah',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Row(
                  children: [
                    IconButton(
                      onPressed: _quantity > 1
                          ? () => setState(() => _quantity--)
                          : null,
                      icon: Icon(Icons.remove, size: 20),
                      color: _quantity > 1
                          ? AppTheme.primaryColor
                          : (isDarkMode ? Colors.white54 : Colors.grey[400]),
                    ),
                    Container(
                      width: 50,
                      child: Text('$_quantity',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color:
                                  isDarkMode ? Colors.white : Colors.black87)),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _quantity++),
                      icon: Icon(Icons.add, size: 20),
                      color: AppTheme.primaryColor,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Total & Tombol
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: [Colors.green[700]!, Colors.green[500]!]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${_selectedPackage.name} × $_quantity',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12)),
                        const Text('Total',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14)),
                      ],
                    ),
                    Text('Rp ${_fmt(_total)}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isCreating ? null : _showPaymentDialog,
                    icon: _isCreating
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white)))
                        : const Icon(Icons.payments, size: 22),
                    label: Text(_isCreating ? 'Memproses...' : 'Bayar',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.green[700],
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // TAB 3: HARI INI
  Widget _buildCompletedTab(bool isDarkMode) {
    if (_completedToday.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined,
                size: 70,
                color: isDarkMode ? Colors.grey[600] : Colors.grey[300]),
            const SizedBox(height: 14),
            Text('Belum ada transaksi hari ini',
                style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.grey[500])),
          ],
        ),
      );
    }

    final totalQty = _completedToday.fold(0, (s, o) => s + o.quantity);
    final totalRevenue = _completedToday.fold(0.0, (s, o) => s + o.totalAmount);
    final manualCount =
        _completedToday.where((o) => o.notes.contains('[MANUAL]')).length;
    final appCount = _completedToday.length - manualCount;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: Column(
        children: [
          // Summary Card
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: [Colors.green[700]!, Colors.green[500]!]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _sumStat(
                    '${_completedToday.length}', 'Transaksi', Icons.receipt),
                Container(width: 1, height: 40, color: Colors.white30),
                _sumStat(
                    '$totalQty pcs', 'Terjual', Icons.inventory_2_outlined),
                Container(width: 1, height: 40, color: Colors.white30),
                _sumStat('Rp ${_fmt(totalRevenue)}', 'Revenue',
                    Icons.payments_outlined),
              ],
            ),
          ),
          if (manualCount > 0 || appCount > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _tagChip('📱 Aplikasi: $appCount', Colors.blue),
                  const SizedBox(width: 10),
                  _tagChip('🖊 Manual: $manualCount', Colors.orange),
                ],
              ),
            ),
          const SizedBox(height: 8),
          // List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _completedToday.length,
              itemBuilder: (_, i) {
                final o = _completedToday[i];
                final isManual = o.notes.contains('[MANUAL]');
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                  child: ListTile(
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                          color: (isManual ? Colors.orange : Colors.green)
                              .withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12)),
                      child: Icon(
                          isManual ? Icons.storefront : Icons.check_circle,
                          color: isManual ? Colors.orange : Colors.green,
                          size: 24),
                    ),
                    title: Text(o.orderNumber,
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: isDarkMode ? Colors.white : Colors.black87)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                                PackageHelper.getDisplay(
                                    o.packageId, o.quantity),
                                style: TextStyle(
                                    color: isDarkMode
                                        ? Colors.white54
                                        : Colors.grey[600],
                                    fontSize: 12)),
                            const SizedBox(width: 6),
                            if (isManual)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                    color: Colors.orange.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10)),
                                child: const Text('Manual',
                                    style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.orange)),
                              ),
                          ],
                        ),
                        Text(_fmtDate(o.completedAt ?? o.createdAt),
                            style: TextStyle(
                                fontSize: 11,
                                color: isDarkMode
                                    ? Colors.white54
                                    : Colors.grey[400])),
                      ],
                    ),
                    trailing: Text('Rp ${_fmt(o.totalAmount)}',
                        style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _sumStat(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(height: 6),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16)),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }

  Widget _tagChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20)),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w500)),
    );
  }
}
