import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../models/order_model.dart';
import '../../../models/package_model.dart';
import '../../../services/order_service.dart';
import '../../../services/pdf_service.dart';
import '../../../theme/app_theme.dart';

class FinancialReportScreen extends StatefulWidget {
  const FinancialReportScreen({super.key});

  @override
  State<FinancialReportScreen> createState() => _FinancialReportScreenState();
}

class _FinancialReportScreenState extends State<FinancialReportScreen>
    with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  final OrderService _orderService = OrderService();
  late TabController _tabController;

  StreamSubscription? _realtimeSub;
  bool _isLoading = true;
  bool _isFiltering = false;

  List<OrderModel> _allOrders = [];
  List<OrderModel> _filteredOrders = [];

  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();

  double _totalRevenue = 0;
  double _totalShipping = 0;
  double _kurirCommission = 0;
  double _netStation = 0;
  int _totalOrders = 0;
  int _paidOrders = 0;
  int _unpaidOrders = 0;
  int _totalCustomers = 0;

  List<Map<String, dynamic>> _monthlyData = [];
  List<Map<String, dynamic>> _recentOrders = [];

  List<Map<String, dynamic>> _packageReport = [];
  List<Map<String, dynamic>> _methodReport = [];

  String _fmt(double v) {
    return 'Rp ${v.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        )}';
  }

  String _fmtShort(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}jt';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}rb';
    return v.toStringAsFixed(0);
  }

  String _formatDate(DateTime date) {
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatDateForDisplay(DateTime date) {
    final months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String? _getPackageName(String packageId) {
    final packages = PackageData.packages;
    try {
      final found = packages.firstWhere(
        (p) => p.id == packageId,
        orElse: () => PackageModel(
          id: '',
          name: '',
          volume: '',
          price: 0,
          description: '',
        ),
      );
      if (found.name.isEmpty) return null;
      return found.name;
    } catch (e) {
      return null;
    }
  }

  void _calculatePackageReport(List<OrderModel> orders) {
    final Map<String, Map<String, dynamic>> packageData = {};

    for (final order in orders) {
      if (order.paymentStatus != 'paid') continue;

      final packageId = order.packageId;
      if (packageId.isEmpty) continue;

      final packageName = _getPackageName(packageId);
      if (packageName == null ||
          packageName.isEmpty ||
          packageName == 'Unknown') {
        continue;
      }

      if (!packageData.containsKey(packageId)) {
        packageData[packageId] = {
          'name': packageName,
          'total_quantity': 0,
          'total_revenue': 0.0,
        };
      }

      packageData[packageId]!['total_quantity'] =
          (packageData[packageId]!['total_quantity'] as int) + order.quantity;
      packageData[packageId]!['total_revenue'] =
          (packageData[packageId]!['total_revenue'] as double) +
              order.totalAmount;
    }

    _packageReport = packageData.values.toList()
      ..sort((a, b) => (b['total_revenue'] as double)
          .compareTo(a['total_revenue'] as double));
  }

  void _calculateMethodReport(List<OrderModel> orders) {
    final Map<String, Map<String, dynamic>> methodData = {};

    final methods = {
      'digital': 'Dompet Digital',
      'cod': 'COD (Cash on Delivery)',
      'tunai': 'Tunai Langsung',
    };

    for (final order in orders) {
      if (order.paymentStatus != 'paid') continue;

      final methodKey = order.paymentMethod;
      final methodName = methods[methodKey] ?? methodKey;

      if (!methodData.containsKey(methodKey)) {
        methodData[methodKey] = {
          'name': methodName,
          'total_orders': 0,
          'total_revenue': 0.0,
        };
      }

      methodData[methodKey]!['total_orders'] =
          (methodData[methodKey]!['total_orders'] as int) + 1;
      methodData[methodKey]!['total_revenue'] =
          (methodData[methodKey]!['total_revenue'] as double) +
              order.totalAmount;
    }

    _methodReport = methodData.values.toList()
      ..sort((a, b) => (b['total_revenue'] as double)
          .compareTo(a['total_revenue'] as double));
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
    _startRealtime();
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  void _startRealtime() {
    _realtimeSub = _orderService.streamAllOrders().listen((data) {
      if (!mounted) return;
      final allOrders = data.map((json) => OrderModel.fromJson(json)).toList();
      _allOrders = allOrders;
      _calculateSummary();
      _calculateMonthlyData();
      _calculatePackageReport(_allOrders);
      _calculateMethodReport(_allOrders);
    });
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final allOrdersData = await _supabase
          .from('orders')
          .select(
              'final_amount, shipping_cost, payment_status, created_at, order_number, pickup_method, package_id')
          .order('created_at', ascending: false);

      _allOrders =
          allOrdersData.map((json) => OrderModel.fromJson(json)).toList();

      _calculateSummary();
      _calculateMonthlyData();
      _calculatePackageReport(_allOrders);
      _calculateMethodReport(_allOrders);

      final now = DateTime.now();
      _startDate = DateTime(now.year, now.month, now.day);
      _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
    } catch (e) {
      print('❌ Finance error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _calculateSummary() {
    double totalRev = 0, totalShip = 0;
    int paid = 0, unpaid = 0;
    final uniqueCustomers = <String>{};

    for (final order in _allOrders) {
      final status = order.paymentStatus;
      final amount = order.totalAmount;
      final shipping = order.shippingCost;

      if (status == 'paid') {
        totalRev += amount;
        totalShip += shipping;
        paid++;
      } else {
        unpaid++;
      }

      if (order.customerId.isNotEmpty) {
        uniqueCustomers.add(order.customerId);
      }
    }

    setState(() {
      _totalRevenue = totalRev;
      _totalShipping = totalShip;
      _kurirCommission = totalShip * 0.8;
      _netStation = totalShip * 0.2;
      _totalOrders = _allOrders.length;
      _paidOrders = paid;
      _unpaidOrders = unpaid;
      _totalCustomers = uniqueCustomers.length;
    });
  }

  void _calculateMonthlyData() {
    final Map<String, double> byMonth = {};

    for (final order in _allOrders) {
      if (order.paymentStatus == 'paid') {
        final dt = order.createdAt;
        final key = '${dt.month}/${dt.year}';
        byMonth[key] = (byMonth[key] ?? 0) + order.totalAmount;
      }
    }

    final List<Map<String, dynamic>> monthly = [];
    final now = DateTime.now();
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

    for (int i = 5; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      final key = '${d.month}/${d.year}';
      monthly.add({
        'label': '${months[d.month - 1]}',
        'amount': byMonth[key] ?? 0.0,
      });
    }

    setState(() {
      _monthlyData = monthly;
      _recentOrders = _allOrders
          .take(20)
          .map((order) => {
                'final_amount': order.totalAmount,
                'payment_status': order.paymentStatus,
                'created_at': order.createdAt.toIso8601String(),
                'order_number': order.orderNumber,
                'receiver_name': order.receiverName,
                'package_id': order.packageId,
                'payment_method': order.paymentMethod,
              })
          .toList();
    });
  }

  void _applyFilter() {
    setState(() => _isFiltering = true);

    _filteredOrders = _allOrders.where((order) {
      final orderDate = order.createdAt;
      return orderDate.isAfter(_startDate.subtract(const Duration(days: 1))) &&
          orderDate.isBefore(_endDate.add(const Duration(days: 1)));
    }).toList();

    setState(() => _isFiltering = false);
  }

  Future<void> _printToPDF() async {
    if (_filteredOrders.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada数据 untuk periode yang dipilih'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final totalRev = _filteredOrders.fold(0.0, (sum, o) => sum + o.totalAmount);
    final uniqueCustomers =
        _filteredOrders.map((o) => o.customerId).toSet().length;

    final packageReport = _calculatePackageReportForOrders(_filteredOrders);
    final methodReport = _calculateMethodReportForOrders(_filteredOrders);

    await PdfService.generateFinancialReport(
      orders: _filteredOrders,
      startDate: _startDate,
      endDate: _endDate,
      totalRevenue: totalRev,
      totalOrders: _filteredOrders.length,
      totalCustomers: uniqueCustomers,
      packageReport: packageReport,
      methodReport: methodReport,
    );

    setState(() => _isLoading = false);
  }

  List<Map<String, dynamic>> _calculatePackageReportForOrders(
      List<OrderModel> orders) {
    final Map<String, Map<String, dynamic>> packageData = {};

    for (final order in orders) {
      if (order.paymentStatus != 'paid') continue;

      final packageId = order.packageId;
      if (packageId.isEmpty) continue;

      final packageName = _getPackageName(packageId);
      if (packageName == null ||
          packageName.isEmpty ||
          packageName == 'Unknown') {
        continue;
      }

      if (!packageData.containsKey(packageId)) {
        packageData[packageId] = {
          'name': packageName,
          'total_quantity': 0,
          'total_revenue': 0.0,
        };
      }

      packageData[packageId]!['total_quantity'] =
          (packageData[packageId]!['total_quantity'] as int) + order.quantity;
      packageData[packageId]!['total_revenue'] =
          (packageData[packageId]!['total_revenue'] as double) +
              order.totalAmount;
    }

    return packageData.values.toList()
      ..sort((a, b) => (b['total_revenue'] as double)
          .compareTo(a['total_revenue'] as double));
  }

  List<Map<String, dynamic>> _calculateMethodReportForOrders(
      List<OrderModel> orders) {
    final Map<String, Map<String, dynamic>> methodData = {};
    final methods = {
      'digital': 'Dompet Digital',
      'cod': 'COD (Cash on Delivery)',
      'tunai': 'Tunai Langsung',
    };

    for (final order in orders) {
      if (order.paymentStatus != 'paid') continue;

      final methodKey = order.paymentMethod;
      final methodName = methods[methodKey] ?? methodKey;

      if (!methodData.containsKey(methodKey)) {
        methodData[methodKey] = {
          'name': methodName,
          'total_orders': 0,
          'total_revenue': 0.0,
        };
      }

      methodData[methodKey]!['total_orders'] =
          (methodData[methodKey]!['total_orders'] as int) + 1;
      methodData[methodKey]!['total_revenue'] =
          (methodData[methodKey]!['total_revenue'] as double) +
              order.totalAmount;
    }

    return methodData.values.toList()
      ..sort((a, b) => (b['total_revenue'] as double)
          .compareTo(a['total_revenue'] as double));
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
                _buildFilterSection(isDarkMode),
                Container(
                  color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: AppTheme.primaryColor,
                    labelColor: AppTheme.primaryColor,
                    unselectedLabelColor:
                        isDarkMode ? Colors.white70 : Colors.grey[500],
                    tabs: const [
                      Tab(text: 'Ringkasan'),
                      Tab(text: 'Per Paket'),
                      Tab(text: 'Per Metode'),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildRingkasanTab(isDarkMode),
                      _buildPackageTab(isDarkMode),
                      _buildMethodTab(isDarkMode),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  // ============================================
  // FILTER SECTION
  // ============================================
  Widget _buildFilterSection(bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.all(12),
      color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
      child: Row(
        children: [
          Expanded(
            child: _buildDateButton(
              label: 'Tanggal Mulai',
              date: _startDate,
              isDarkMode: isDarkMode,
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    content: SizedBox(
                      width: 400,
                      height: 400,
                      child: _buildDatePicker(
                        context: context,
                        initialDate: _startDate,
                        onDateSelected: (picked) {
                          setState(() {
                            _startDate = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                              0,
                              0,
                              0,
                            );
                          });
                          _applyFilter();
                          Navigator.pop(context);
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildDateButton(
              label: 'Tanggal Selesai',
              date: _endDate,
              isDarkMode: isDarkMode,
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    content: SizedBox(
                      width: 400,
                      height: 400,
                      child: _buildDatePicker(
                        context: context,
                        initialDate: _endDate,
                        onDateSelected: (picked) {
                          setState(() {
                            _endDate = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                              23,
                              59,
                              59,
                            );
                          });
                          _applyFilter();
                          Navigator.pop(context);
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: _filteredOrders.isEmpty ? null : _printToPDF,
            icon: Icon(
              Icons.picture_as_pdf,
              color: _filteredOrders.isEmpty
                  ? (isDarkMode ? Colors.grey[600] : Colors.grey[400])
                  : Colors.red,
              size: 28,
            ),
            tooltip: 'Export PDF',
          ),
        ],
      ),
    );
  }

  Widget _buildDatePicker({
    required BuildContext context,
    required DateTime initialDate,
    required Function(DateTime) onDateSelected,
  }) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.light(
          primary: AppTheme.primaryColor,
          onPrimary: Colors.white,
          surface: Colors.white,
          onSurface: Colors.black87,
        ),
      ),
      child: CalendarDatePicker(
        initialDate: initialDate,
        firstDate: DateTime(2020),
        lastDate: DateTime.now(),
        onDateChanged: onDateSelected,
      ),
    );
  }

  Widget _buildDateButton({
    required String label,
    required DateTime date,
    required bool isDarkMode,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(
            color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today,
              size: 16,
              color: AppTheme.primaryColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      color: isDarkMode ? Colors.white54 : Colors.grey[500],
                    ),
                  ),
                  Text(
                    _formatDateForDisplay(date),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // TAB 1: RINGKASAN (HANYA REVENUE)
  // ============================================
  Widget _buildRingkasanTab(bool isDarkMode) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ✅ HANYA 1 CARD: REVENUE
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.green[700]!, Colors.green[500]!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total Pendapatan',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _fmt(_totalRevenue),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _miniStat('$_paidOrders Paid', Colors.white),
                    const SizedBox(width: 20),
                    _miniStat('$_unpaidOrders Unpaid', Colors.white70),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Detail Keuangan
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Detail Keuangan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                _detailRow(
                    'Total Ongkos Kirim', _fmt(_totalShipping), isDarkMode),
                const SizedBox(height: 8),
                _detailRow(
                    'Komisi Kurir (80%)', _fmt(_kurirCommission), isDarkMode),
                const SizedBox(height: 8),
                _detailRow(
                    'Pendapatan Stasiun (20%)', _fmt(_netStation), isDarkMode),
                const Divider(height: 16),
                _detailRow('Total Pesanan', '$_totalOrders', isDarkMode),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Grafik 6 Bulan
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Grafik Pendapatan 6 Bulan Terakhir',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                _buildMonthlyChart(isDarkMode),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 8, color: color),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(color: color, fontSize: 12)),
      ],
    );
  }

  Widget _detailRow(String label, String value, bool isDarkMode) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: isDarkMode ? Colors.white70 : Colors.grey[600],
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDarkMode ? Colors.white : Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildMonthlyChart(bool isDarkMode) {
    final maxVal = _monthlyData
        .map((e) => e['amount'] as double)
        .reduce((a, b) => a > b ? a : b);

    return Column(
      children: [
        SizedBox(
          height: 140,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: _monthlyData.map((item) {
              final amount = item['amount'] as double;
              final ratio = maxVal > 0 ? amount / maxVal : 0.0;
              final barH = (110.0 * ratio).clamp(4.0, 110.0);
              final hasData = amount > 0;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (hasData)
                        Text(
                          _fmtShort(amount),
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.green[400],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Container(
                        height: barH,
                        width: 35,
                        decoration: BoxDecoration(
                          color: hasData
                              ? (isDarkMode
                                  ? Colors.green[600]
                                  : Colors.green[400])
                              : (isDarkMode
                                  ? Colors.grey[800]
                                  : Colors.grey[200]),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: _monthlyData.map((item) {
            return Expanded(
              child: Text(
                item['label'] as String,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: isDarkMode ? Colors.white70 : Colors.grey[500],
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ============================================
  // TAB 2: PER PAKET
  // ============================================
  Widget _buildPackageTab(bool isDarkMode) {
    if (_packageReport.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined,
                size: 60,
                color: isDarkMode ? Colors.grey[600] : Colors.grey[300]),
            const SizedBox(height: 12),
            Text('Belum ada data penjualan per paket',
                style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.grey[500])),
          ],
        ),
      );
    }

    double totalRevenue = 0.0;
    for (final item in _packageReport) {
      totalRevenue += (item['total_revenue'] as double);
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _packageReport.length,
        itemBuilder: (context, index) {
          final item = _packageReport[index];
          final revenue = item['total_revenue'] as double;
          final quantity = item['total_quantity'] as int;
          final percentage =
              totalRevenue > 0 ? (revenue / totalRevenue * 100) : 0;

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                  color: isDarkMode ? Colors.grey[800]! : Colors.grey[100]!),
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
                      Text(
                        item['name'] as String,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isDarkMode ? Colors.white : Colors.black87,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${percentage.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Pendapatan',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDarkMode
                                    ? Colors.white54
                                    : Colors.grey[500],
                              ),
                            ),
                            Text(
                              _fmt(revenue),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color:
                                    isDarkMode ? Colors.white : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Jumlah Terjual',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDarkMode
                                    ? Colors.white54
                                    : Colors.grey[500],
                              ),
                            ),
                            Text(
                              '$quantity pcs',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color:
                                    isDarkMode ? Colors.white : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: percentage.toDouble(),
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================
  // TAB 3: PER METODE
  // ============================================
  Widget _buildMethodTab(bool isDarkMode) {
    if (_methodReport.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.payments_outlined,
                size: 60,
                color: isDarkMode ? Colors.grey[600] : Colors.grey[300]),
            const SizedBox(height: 12),
            Text('Belum ada data per metode pembayaran',
                style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.grey[500])),
          ],
        ),
      );
    }

    double totalRevenue = 0.0;
    for (final item in _methodReport) {
      totalRevenue += (item['total_revenue'] as double);
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _methodReport.length,
        itemBuilder: (context, index) {
          final item = _methodReport[index];
          final revenue = item['total_revenue'] as double;
          final orders = item['total_orders'] as int;
          final percentage =
              totalRevenue > 0 ? (revenue / totalRevenue * 100) : 0;

          Color color;
          switch (item['name'] as String) {
            case 'Dompet Digital':
              color = Colors.green;
              break;
            case 'COD (Cash on Delivery)':
              color = Colors.orange;
              break;
            case 'Tunai Langsung':
              color = Colors.purple;
              break;
            default:
              color = Colors.blue;
          }

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                  color: isDarkMode ? Colors.grey[800]! : Colors.grey[100]!),
            ),
            color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          item['name'] == 'Dompet Digital'
                              ? Icons.account_balance_wallet_outlined
                              : item['name'] == 'COD (Cash on Delivery)'
                                  ? Icons.money
                                  : Icons.storefront_outlined,
                          color: color,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          item['name'] as String,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: isDarkMode ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${percentage.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 11,
                            color: color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Pendapatan',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDarkMode
                                    ? Colors.white54
                                    : Colors.grey[500],
                              ),
                            ),
                            Text(
                              _fmt(revenue),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color:
                                    isDarkMode ? Colors.white : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Jumlah Transaksi',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDarkMode
                                    ? Colors.white54
                                    : Colors.grey[500],
                              ),
                            ),
                            Text(
                              '$orders transaksi',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color:
                                    isDarkMode ? Colors.white : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: percentage.toDouble(),
                          height: 4,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
