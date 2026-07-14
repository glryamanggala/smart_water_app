import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../theme/app_theme.dart';
import 'dashboard_screen.dart' as petugas_dashboard;
import 'qr_scanner_screen.dart';
import 'pos_screen.dart'; // ✅ TAMBAHKAN IMPORT POS
import 'transaction_history_screen.dart';
import 'profile_screen.dart' as petugas_profile;

class PetugasMainScreen extends StatefulWidget {
  const PetugasMainScreen({super.key});

  @override
  State<PetugasMainScreen> createState() => _PetugasMainScreenState();
}

class _PetugasMainScreenState extends State<PetugasMainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const petugas_dashboard.PetugasDashboardScreen(),
    const QRScannerScreen(),
    const POSScreen(), // ✅ TAMBAHKAN POS DI SINI
    const TransactionHistoryScreen(),
    const petugas_profile.PetugasProfileScreen(),
  ];

  final List<String> _titles = [
    'Dashboard',
    'Scan QR',
    'POS', // ✅ TAMBAHKAN JUDUL
    'Riwayat',
    'Profil',
  ];

  final List<IconData> _icons = [
    Icons.dashboard_outlined,
    Icons.qr_code_scanner_outlined,
    Icons.shopping_cart_outlined, // ✅ ICON UNTUK POS
    Icons.history_outlined,
    Icons.person_outline,
  ];

  final List<IconData> _activeIcons = [
    Icons.dashboard,
    Icons.qr_code_scanner,
    Icons.shopping_cart, // ✅ ACTIVE ICON UNTUK POS
    Icons.history,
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
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          selectedItemColor: AppTheme.primaryColor,
          unselectedItemColor: isDarkMode ? Colors.grey[500] : Colors.grey[400],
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
              icon: Icon(_icons[index], size: 22),
              activeIcon: Icon(_activeIcons[index], size: 22),
              label: _titles[index],
            );
          }),
        ),
      ),
    );
  }
}
