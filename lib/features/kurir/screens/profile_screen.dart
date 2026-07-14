import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/order_service.dart';
import '../../../theme/app_theme.dart';

class KurirProfileScreen extends StatefulWidget {
  const KurirProfileScreen({super.key});

  @override
  State<KurirProfileScreen> createState() => _KurirProfileScreenState();
}

class _KurirProfileScreenState extends State<KurirProfileScreen> {
  final _orderService = OrderService();
  bool _isLoading = true;
  Map<String, dynamic> _earnings = {};
  int _totalDeliveries = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);
    try {
      final earnings = await _orderService.getKurirEarnings(user.id);
      setState(() {
        _earnings = earnings;
        _totalDeliveries = earnings['deliveries'] as int? ?? 0;
      });
    } catch (e) {
      print('❌ Error loading stats: $e');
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

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Keluar?'),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await Provider.of<AuthProvider>(context, listen: false).logout();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildAvatarCard(user, isDarkMode),
            const SizedBox(height: 20),
            if (!_isLoading) _buildStatsRow(isDarkMode),
            const SizedBox(height: 20),
            _buildInfoCard(user, isDarkMode),
            const SizedBox(height: 24),
            _buildLogoutButton(isDarkMode),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarCard(user, bool isDarkMode) {
    final name = user?.name ?? 'Kurir';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'K';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: [AppTheme.primaryColor, const Color(0xFF1565C0)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
            child: Center(
                child: Text(initial,
                    style: const TextStyle(
                        fontSize: 34,
                        color: Colors.white,
                        fontWeight: FontWeight.bold))),
          ),
          const SizedBox(height: 12),
          Text(name,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20)),
            child: const Text('🚚 Kurir',
                style: TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(bool isDarkMode) {
    return Row(
      children: [
        Expanded(
            child: _statCard('Total Antar', '$_totalDeliveries',
                Icons.check_circle, Colors.green, isDarkMode)),
        const SizedBox(width: 12),
        Expanded(
            child: _statCard(
                'Total Komisi',
                'Rp ${_fmt(_earnings['total'] as double? ?? 0)}',
                Icons.payments,
                Colors.orange,
                isDarkMode)),
      ],
    );
  }

  Widget _statCard(
      String label, String value, IconData icon, Color color, bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 15, color: color)),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: isDarkMode ? Colors.white70 : Colors.grey[500])),
        ],
      ),
    );
  }

  Widget _buildInfoCard(user, bool isDarkMode) {
    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _infoTile(
              Icons.email_outlined, 'Email', user?.email ?? '-', isDarkMode),
          const Divider(height: 1),
          _infoTile(
              Icons.phone_outlined, 'Telepon', user?.phone ?? '-', isDarkMode),
          const Divider(height: 1),
          _infoTile(Icons.badge_outlined, 'Role', 'Kurir', isDarkMode),
          const Divider(height: 1),
          _infoTile(Icons.circle, 'Status',
              user?.status == 'active' ? '✅ Aktif' : '❌ Nonaktif', isDarkMode),
        ],
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value, bool isDarkMode) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.primaryColor, size: 22),
      title: Text(label,
          style: TextStyle(
              color: isDarkMode ? Colors.white54 : Colors.grey[500],
              fontSize: 12)),
      subtitle: Text(value,
          style: TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 14,
              color: isDarkMode ? Colors.white : Colors.black87)),
      dense: true,
    );
  }

  Widget _buildLogoutButton(bool isDarkMode) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _logout,
        icon: const Icon(Icons.logout, size: 20),
        label: const Text('Keluar',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.red,
          side: const BorderSide(color: Colors.red),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
