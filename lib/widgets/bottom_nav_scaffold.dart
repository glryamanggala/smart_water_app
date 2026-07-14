import 'package:flutter/material.dart';

class BottomNavScaffold extends StatelessWidget {
  final String appBarTitle;
  final Widget body;
  final int currentIndex;
  final List<BottomNavigationBarItem> bottomNavItems;
  final Function(int) onNavItemTap;
  final VoidCallback? onLogoutTap;
  final Color? appBarColor;

  const BottomNavScaffold({
    super.key,
    required this.appBarTitle,
    required this.body,
    required this.currentIndex,
    required this.bottomNavItems,
    required this.onNavItemTap,
    this.onLogoutTap,
    this.appBarColor,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(appBarTitle),
        backgroundColor: appBarColor ?? Colors.blue,
        elevation: 4,
        actions: [
          IconButton(
            onPressed: onLogoutTap,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: body,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: onNavItemTap,
        type: BottomNavigationBarType.fixed,
        items: bottomNavItems,
      ),
    );
  }
}
