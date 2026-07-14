import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/order_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/order_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';

class PetugasProfileScreen extends StatefulWidget {
  const PetugasProfileScreen({super.key});

  @override
  State<PetugasProfileScreen> createState() => _PetugasProfileScreenState();
}

class _PetugasProfileScreenState extends State<PetugasProfileScreen> {
  final OrderService _orderService = OrderService();
  StreamSubscription? _sub;

  bool _isLoading = true;
  int _totalProcessed = 0;
  int _todayProcessed = 0;
  int _activeOrders = 0;
  double _totalRevenue = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
    _startRealtime();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    try {
      final all = await _orderService.getAllOrders();
      _computeStats(all);
    } catch (e) {
      print('❌ Error loading stats: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _startRealtime() {
    _sub = _orderService.streamAllOrders().listen((data) {
      if (!mounted) return;
      final all = data.map((j) => OrderModel.fromJson(j)).toList();
      _computeStats(all);
    });
  }

  void _computeStats(List<OrderModel> all) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    int total = 0, today = 0, active = 0;
    double revenue = 0;

    for (final o in all) {
      if (o.orderStatus == 'completed') {
        total++;
        revenue += o.totalAmount;
        final dt = o.completedAt ?? o.createdAt;
        if (!dt.isBefore(todayStart)) today++;
      }
      if (['pending', 'processing', 'delivering'].contains(o.orderStatus)) {
        active++;
      }
    }

    setState(() {
      _totalProcessed = total;
      _todayProcessed = today;
      _totalRevenue = revenue;
      _activeOrders = active;
    });
  }

  String _fmtShort(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}jt';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}rb';
    return v.toStringAsFixed(0);
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Keluar dari Akun?'),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await context.read<AuthProvider>().logout();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/login',
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDarkMode ? const Color(0xFF121212) : const Color(0xFFF5F7FA),
      // ✅ APPBAR DIHAPUS
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStats,
              color: AppTheme.primaryColor,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Avatar Card
                    _buildAvatarCard(user, isDarkMode),
                    const SizedBox(height: 20),

                    // Stats Grid
                    _buildStatsGrid(isDarkMode),
                    const SizedBox(height: 20),

                    // Info Card
                    _buildInfoCard(user, isDarkMode),
                    const SizedBox(height: 20),

                    // App Info
                    _buildAppInfoCard(isDarkMode),
                    const SizedBox(height: 24),

                    // Logout Button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _logout,
                        icon: const Icon(Icons.logout, size: 20),
                        label: const Text(
                          'Keluar dari Akun',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildAvatarCard(user, bool isDarkMode) {
    final name = user?.name ?? 'Petugas';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'P';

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
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                initial,
                style: const TextStyle(
                  fontSize: 34,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Petugas Stasiun',
              style: TextStyle(color: Colors.white, fontSize: 12),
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
        'value': '$_todayProcessed',
        'icon': Icons.today,
        'color': Colors.blue
      },
      {
        'label': 'Total Selesai',
        'value': '$_totalProcessed',
        'icon': Icons.check_circle,
        'color': Colors.green
      },
      {
        'label': 'Aktif',
        'value': '$_activeOrders',
        'icon': Icons.pending_actions,
        'color': Colors.orange
      },
      {
        'label': 'Revenue',
        'value': 'Rp ${_fmtShort(_totalRevenue)}',
        'icon': Icons.payments,
        'color': Colors.purple
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.3,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final color = item['color'] as Color;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(item['icon'] as IconData, color: color, size: 22),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['value'] as String,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item['label'] as String,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDarkMode ? Colors.white70 : Colors.grey[500],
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

  Widget _buildInfoCard(user, bool isDarkMode) {
    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Icon(Icons.person_outline,
                    color: AppTheme.primaryColor, size: 18),
                const SizedBox(width: 8),
                Text('Informasi Akun',
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: isDarkMode ? Colors.white : Colors.grey[800])),
              ],
            ),
          ),
          const Divider(height: 1),
          _infoTile(
              icon: Icons.person_outline,
              label: 'Nama',
              value: user?.name ?? '-',
              isDarkMode: isDarkMode),
          const Divider(height: 1),
          _infoTile(
              icon: Icons.email_outlined,
              label: 'Email',
              value: user?.email ?? '-',
              isDarkMode: isDarkMode),
          const Divider(height: 1),
          _infoTile(
              icon: Icons.phone_outlined,
              label: 'Telepon',
              value: user?.phone?.isNotEmpty == true ? user!.phone : '-',
              isDarkMode: isDarkMode),
        ],
      ),
    );
  }

  Widget _infoTile(
      {required IconData icon,
      required String label,
      required String value,
      required bool isDarkMode}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryColor.withOpacity(0.7), size: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 11,
                        color: isDarkMode ? Colors.white54 : Colors.grey[500])),
                const SizedBox(height: 2),
                Text(value,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: isDarkMode ? Colors.white : Colors.black87),
                    maxLines: 2),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppInfoCard(bool isDarkMode) {
    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Icon(Icons.info_outline,
                    color: AppTheme.primaryColor, size: 18),
                const SizedBox(width: 8),
                Text('Info Aplikasi',
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: isDarkMode ? Colors.white : Colors.grey[800])),
              ],
            ),
          ),
          const Divider(height: 1),
          _infoTile(
              icon: Icons.water_drop_outlined,
              label: 'Aplikasi',
              value: 'Smart Water System',
              isDarkMode: isDarkMode),
          const Divider(height: 1),
          _infoTile(
              icon: Icons.verified_outlined,
              label: 'Versi',
              value: 'v1.0.0',
              isDarkMode: isDarkMode),
        ],
      ),
    );
  }
}
