import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/order_provider.dart';
import '../../../theme/app_theme.dart';
import 'dashboard_screen.dart' as kurir_dashboard;
import 'available_orders_screen.dart';
import 'earnings_screen.dart';
import 'profile_screen.dart' as kurir_profile;

class KurirMainScreen extends StatefulWidget {
  const KurirMainScreen({super.key});

  @override
  State<KurirMainScreen> createState() => _KurirMainScreenState();
}

class _KurirMainScreenState extends State<KurirMainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const kurir_dashboard.KurirDashboardScreen(),
    const AvailableOrdersScreen(),
    const EarningsScreen(),
    const kurir_profile.KurirProfileScreen(),
  ];

  final List<String> _titles = [
    'Beranda',
    'Pesanan',
    'Pendapatan',
    'Profil',
  ];

  final List<IconData> _icons = [
    Icons.home_outlined,
    Icons.inbox_outlined,
    Icons.payments_outlined,
    Icons.person_outline,
  ];

  final List<IconData> _activeIcons = [
    Icons.home,
    Icons.inbox,
    Icons.payments,
    Icons.person,
  ];

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titles[_currentIndex],
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
          ),
        ),
        elevation: 0,
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: AppTheme.primaryColor,
        centerTitle: false,
        automaticallyImplyLeading: false,
      ),
      body: _screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Consumer<OrderProvider>(
          builder: (context, orderProvider, _) {
            // ✅ Hitung pesanan pending yang tersedia
            final pendingOrders = orderProvider.orders.where((order) {
              return order.orderStatus == 'pending' &&
                  order.pickupMethod == 'diantar_kurir' &&
                  (order.kurirId == null || order.kurirId!.isEmpty);
            }).toList();

            final pendingCount = pendingOrders.length;

            return BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: (index) => setState(() => _currentIndex = index),
              type: BottomNavigationBarType.fixed,
              selectedItemColor: AppTheme.primaryColor,
              unselectedItemColor:
                  isDarkMode ? Colors.grey[500] : Colors.grey[400],
              selectedLabelStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w400,
              ),
              items: List.generate(_titles.length, (index) {
                return BottomNavigationBarItem(
                  icon: _buildIconWithBadge(
                    icon: _icons[index],
                    activeIcon: _activeIcons[index],
                    label: _titles[index],
                    badgeCount: index == 1 ? pendingCount : 0,
                    isDarkMode: isDarkMode,
                  ),
                  label: _titles[index],
                );
              }),
            );
          },
        ),
      ),
    );
  }

  Widget _buildIconWithBadge({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int badgeCount,
    required bool isDarkMode,
  }) {
    final isSelected = _currentIndex == _titles.indexOf(label);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(
          isSelected ? activeIcon : icon,
          size: 24,
        ),
        if (badgeCount > 0)
          Positioned(
            top: -4,
            right: -8,
            child: Container(
              padding: const EdgeInsets.all(4),
              constraints: const BoxConstraints(
                minWidth: 18,
                minHeight: 18,
              ),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
