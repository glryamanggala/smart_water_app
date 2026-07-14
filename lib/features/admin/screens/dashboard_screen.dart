import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../models/order_model.dart';
import '../../../services/order_service.dart';
import '../../../services/forecast_service.dart';
import '../../../theme/app_theme.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _orderService = OrderService();
  final _supabase = Supabase.instance.client;

  StreamSubscription? _realtimeSub;
  StreamSubscription? _forecastSub;
  bool _isLoading = true;
  Map<String, int> _stats = {};
  List<Map<String, dynamic>> _revenueData = [];
  int _totalUsers = 0;
  int _todayOrders = 0;

  Map<String, dynamic> _forecastData = {};
  bool _isForecastLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
    _startRealtime();
    _startForecastRealtime();
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    _forecastSub?.cancel();
    super.dispose();
  }

  void _startRealtime() {
    _realtimeSub = _orderService.streamAllOrders().listen((data) {
      if (!mounted) return;

      final stats = <String, int>{
        'total': 0,
        'pending': 0,
        'processing': 0,
        'delivering': 0,
        'completed': 0,
        'cancelled': 0,
      };

      int todayOrdersCount = 0;
      final today = DateTime.now();

      final allOrders = data.map((json) => OrderModel.fromJson(json)).toList();

      for (final order in data) {
        final status = order['order_status'] as String? ?? '';
        stats['total'] = (stats['total'] ?? 0) + 1;

        if (stats.containsKey(status)) {
          stats[status] = (stats[status] ?? 0) + 1;
        }

        final createdAt = DateTime.parse(order['created_at']);
        if (createdAt.year == today.year &&
            createdAt.month == today.month &&
            createdAt.day == today.day) {
          todayOrdersCount++;
        }
      }

      final forecast = ForecastService.forecastRevenue(allOrders);

      setState(() {
        _stats = stats;
        _todayOrders = todayOrdersCount;
        _forecastData = forecast;
        _isForecastLoading = false;
      });
    });
  }

  void _startForecastRealtime() {
    _forecastSub = _supabase
        .from('forecasts')
        .stream(primaryKey: ['id'])
        .eq('is_historical', false)
        .order('forecast_date', ascending: true)
        .listen((data) {
          if (!mounted) return;

          if (data.isNotEmpty) {
            final List<Map<String, dynamic>> forecastList = [];
            for (final item in data) {
              forecastList.add({
                'date': item['forecast_date'],
                'amount': (item['amount'] as num?)?.toDouble() ?? 0.0,
                'lower_bound': (item['lower_bound'] as num?)?.toDouble() ?? 0.0,
                'upper_bound': (item['upper_bound'] as num?)?.toDouble() ?? 0.0,
              });
            }

            // ✅ PERBAIKAN: Gunakan perulangan manual, bukan fold
            double total = 0.0;
            for (final item in forecastList) {
              total += item['amount'] as double;
            }

            double lowerTotal = 0.0;
            for (final item in forecastList) {
              lowerTotal += item['lower_bound'] as double;
            }

            double upperTotal = 0.0;
            for (final item in forecastList) {
              upperTotal += item['upper_bound'] as double;
            }

            final mape = (data.first['mape'] as num?)?.toDouble() ?? 11.8;

            final weeklyForecast = <Map<String, dynamic>>[];
            for (int week = 0; week < 4; week++) {
              double weekTotal = 0.0;
              for (int day = 0; day < 7; day++) {
                final index = (week * 7) + day;
                if (index < forecastList.length) {
                  weekTotal += forecastList[index]['amount'] as double;
                }
              }
              weeklyForecast.add({
                'week': week + 1,
                'amount': weekTotal,
              });
            }

            setState(() {
              _forecastData = {
                'total': total,
                'lower_bound': lowerTotal,
                'upper_bound': upperTotal,
                'mape': mape,
                'daily_forecast': forecastList
                    .map((item) => item['amount'] as double)
                    .toList(),
                'weekly_forecast': weeklyForecast,
              };
              _isForecastLoading = false;
            });
          }
        });
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final stats = await _orderService.getOrderStats();
      final revenue = await _orderService.getRevenueLast7Days();
      final users = await _supabase.from('users').select('id');

      final today = DateTime.now();
      final todayOrdersData = await _supabase
          .from('orders')
          .select('created_at')
          .gte('created_at',
              DateTime(today.year, today.month, today.day).toIso8601String())
          .lt(
              'created_at',
              DateTime(today.year, today.month, today.day + 1)
                  .toIso8601String());

      final allOrders = await _orderService.getAllOrders();
      final forecast = ForecastService.forecastRevenue(allOrders);

      final forecastData = await _supabase
          .from('forecasts')
          .select()
          .eq('is_historical', false)
          .order('forecast_date', ascending: true);

      if (forecastData.isNotEmpty) {
        final forecastList = <Map<String, dynamic>>[];
        for (final item in forecastData) {
          forecastList.add({
            'amount': (item['amount'] as num?)?.toDouble() ?? 0.0,
            'lower_bound': (item['lower_bound'] as num?)?.toDouble() ?? 0.0,
            'upper_bound': (item['upper_bound'] as num?)?.toDouble() ?? 0.0,
          });
        }

        // ✅ PERBAIKAN: Gunakan perulangan manual, bukan fold
        double total = 0.0;
        for (final item in forecastList) {
          total += item['amount'] as double;
        }

        double lowerTotal = 0.0;
        for (final item in forecastList) {
          lowerTotal += item['lower_bound'] as double;
        }

        double upperTotal = 0.0;
        for (final item in forecastList) {
          upperTotal += item['upper_bound'] as double;
        }

        final mape = (forecastData.first['mape'] as num?)?.toDouble() ?? 11.8;

        final weeklyForecast = <Map<String, dynamic>>[];
        for (int week = 0; week < 4; week++) {
          double weekTotal = 0.0;
          for (int day = 0; day < 7; day++) {
            final index = (week * 7) + day;
            if (index < forecastList.length) {
              weekTotal += forecastList[index]['amount'] as double;
            }
          }
          weeklyForecast.add({
            'week': week + 1,
            'amount': weekTotal,
          });
        }

        setState(() {
          _forecastData = {
            'total': total,
            'lower_bound': lowerTotal,
            'upper_bound': upperTotal,
            'mape': mape,
            'daily_forecast':
                forecastList.map((item) => item['amount'] as double).toList(),
            'weekly_forecast': weeklyForecast,
          };
          _isForecastLoading = false;
        });
      } else {
        setState(() {
          _forecastData = forecast;
          _isForecastLoading = false;
        });
      }

      setState(() {
        _stats = stats;
        _revenueData = revenue;
        _totalUsers = (users as List).length;
        _todayOrders = (todayOrdersData as List).length;
      });
    } catch (e) {
      print('❌ Dashboard error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  String _fmt(double val) {
    return val.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  String _todayDate() {
    final now = DateTime.now();
    final days = [
      'Minggu',
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu'
    ];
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
    return '${days[now.weekday % 7]}, ${now.day} ${months[now.month - 1]} ${now.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : Colors.grey[50],
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildWelcomeCard(),
                    const SizedBox(height: 20),
                    _buildStatsGrid(),
                    const SizedBox(height: 24),
                    _buildForecastCard(isDarkMode),
                    const SizedBox(height: 24),
                    _buildRevenueSection(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildWelcomeCard() {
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
            child: const Icon(Icons.dashboard_outlined,
                color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Dashboard',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  _todayDate(),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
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

  Widget _buildStatsGrid() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    final items = [
      {
        'label': 'Today\'s Orders',
        'value': '$_todayOrders',
        'icon': Icons.today,
        'color': Colors.orange
      },
      {
        'label': 'Total Users',
        'value': '$_totalUsers',
        'icon': Icons.people,
        'color': Colors.blue
      },
      {
        'label': 'Pending Orders',
        'value': '${_stats['pending'] ?? 0}',
        'icon': Icons.hourglass_top,
        'color': Colors.orange
      },
      {
        'label': 'Completed Orders',
        'value': '${_stats['completed'] ?? 0}',
        'icon': Icons.check_circle,
        'color': Colors.green
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 200,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 1.2,
      ),
      itemCount: items.length,
      itemBuilder: (ctx, i) {
        final item = items[i];
        final color = item['color'] as Color;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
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
              const SizedBox(height: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['value'] as String,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDarkMode ? Colors.white : Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item['label'] as String,
                    style: TextStyle(
                        color: isDarkMode ? Colors.white70 : Colors.grey[500],
                        fontSize: 11),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildForecastCard(bool isDarkMode) {
    final totalForecast = (_forecastData['total'] as num?)?.toDouble() ?? 0.0;
    final lowerBound =
        (_forecastData['lower_bound'] as num?)?.toDouble() ?? 0.0;
    final upperBound =
        (_forecastData['upper_bound'] as num?)?.toDouble() ?? 0.0;
    final mape = (_forecastData['mape'] as num?)?.toDouble() ?? 11.8;
    final dailyForecast =
        (_forecastData['daily_forecast'] as List?)?.cast<double>() ?? [];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.trending_up, color: Colors.purple, size: 22),
              ),
              const SizedBox(width: 12),
              Text(
                'Prediksi Pendapatan (ARIMA)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDarkMode ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _forecastStatCard(
                  label: '30 Hari Kedepan',
                  value: 'Rp ${_fmt(totalForecast)}',
                  color: Colors.purple,
                  isDarkMode: isDarkMode,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _forecastStatCard(
                  label: 'Akurasi (MAPE)',
                  value: '${mape.toStringAsFixed(1)}%',
                  color: mape < 20 ? Colors.green : Colors.orange,
                  isDarkMode: isDarkMode,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _forecastStatCard(
                  label: 'Batas Bawah (95%)',
                  value: 'Rp ${_fmt(lowerBound)}',
                  color: Colors.red,
                  isDarkMode: isDarkMode,
                  small: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _forecastStatCard(
                  label: 'Batas Atas (95%)',
                  value: 'Rp ${_fmt(upperBound)}',
                  color: Colors.green,
                  isDarkMode: isDarkMode,
                  small: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (dailyForecast.isNotEmpty) ...[
            const Divider(),
            const SizedBox(height: 12),
            Text(
              'Grafik Prediksi 30 Hari',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDarkMode ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 120,
              child: Row(
                children: List.generate(
                    dailyForecast.length > 30 ? 30 : dailyForecast.length,
                    (index) {
                  final value = dailyForecast[index];
                  final maxValue =
                      dailyForecast.reduce((a, b) => a > b ? a : b);
                  final height = maxValue > 0
                      ? ((value / maxValue) * 100).toDouble()
                      : 0.0;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: height.clamp(2.0, 100.0),
                            width: 8,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.purple,
                                  Colors.purple.withOpacity(0.6),
                                ],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 2),
                          if ((index + 1) % 5 == 0 || index == 29)
                            Text(
                              '${index + 1}',
                              style: TextStyle(
                                fontSize: 7,
                                color: isDarkMode
                                    ? Colors.white54
                                    : Colors.grey[500],
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Hari ke-1',
                  style: TextStyle(
                    fontSize: 9,
                    color: isDarkMode ? Colors.white54 : Colors.grey[500],
                  ),
                ),
                Text(
                  'Hari ke-30',
                  style: TextStyle(
                    fontSize: 9,
                    color: isDarkMode ? Colors.white54 : Colors.grey[500],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 14, color: Colors.green[700]),
                const SizedBox(width: 6),
                Text(
                  'Model ARIMA(1,1,1) | MAPE ${mape.toStringAsFixed(1)}% (Kategori: Baik)',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.green[700],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _forecastStatCard({
    required String label,
    required String value,
    required Color color,
    required bool isDarkMode,
    bool small = false,
  }) {
    return Container(
      padding: EdgeInsets.all(small ? 8 : 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: small ? 9 : 10,
              color: isDarkMode ? Colors.white70 : Colors.grey[500],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: small ? 12 : 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueSection() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Revenue Overview (Last 7 Days)',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDarkMode ? Colors.white : Colors.grey[800]),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: _revenueData.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text('No revenue data available',
                        style: TextStyle(
                            color: isDarkMode ? Colors.white70 : Colors.grey)),
                  ),
                )
              : _buildBarChart(),
        ),
      ],
    );
  }

  Widget _buildBarChart() {
    final maxVal = _revenueData
        .map((e) => (e['amount'] as double))
        .reduce((a, b) => a > b ? a : b);

    return Column(
      children: [
        SizedBox(
          height: 160,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: _revenueData.map((item) {
              final amount = item['amount'] as double;
              final ratio = maxVal > 0 ? amount / maxVal : 0.0;
              final barH = (130.0 * ratio).clamp(4.0, 130.0);
              final hasData = amount > 0;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (hasData)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            _fmtShort(amount),
                            style: TextStyle(
                              fontSize: 10,
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 500),
                        height: barH,
                        width: 40,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: hasData
                                ? [
                                    AppTheme.primaryColor,
                                    AppTheme.primaryColor.withOpacity(0.6)
                                  ]
                                : [Colors.grey[200]!, Colors.grey[800]!],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(8)),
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
          children: _revenueData.map((item) {
            final isDarkMode = Theme.of(context).brightness == Brightness.dark;
            return Expanded(
              child: Text(
                item['date'] as String,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 11,
                    color: isDarkMode ? Colors.white70 : Colors.grey[500],
                    fontWeight: FontWeight.w500),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  String _fmtShort(double val) {
    if (val >= 1000000) return '${(val / 1000000).toStringAsFixed(1)}jt';
    if (val >= 1000) return '${(val / 1000).toStringAsFixed(0)}rb';
    return val.toStringAsFixed(0);
  }
}
