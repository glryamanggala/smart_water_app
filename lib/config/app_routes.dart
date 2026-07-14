import 'package:flutter/material.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/customer/screens/customer_main_screen.dart';
import '../features/customer/screens/home_screen.dart';
import '../features/customer/screens/payment_screen.dart';
import '../features/customer/screens/order_tracking_screen.dart';
import '../features/customer/screens/order_history_screen.dart';
import '../features/customer/screens/wallet_screen.dart';
import '../features/customer/screens/active_orders_screen.dart';
import '../features/customer/screens/account_screen.dart';
import '../features/kurir/screens/kurir_main_screen.dart';
import '../features/kurir/screens/dashboard_screen.dart' as kurir_dashboard;
import '../features/kurir/screens/available_orders_screen.dart';
import '../features/kurir/screens/delivery_screen.dart';
import '../features/kurir/screens/earnings_screen.dart';
import '../features/kurir/screens/profile_screen.dart' as kurir_profile;
import '../features/petugas/screens/petugas_main_screen.dart';
import '../features/petugas/screens/dashboard_screen.dart' as petugas_dashboard;
import '../features/petugas/screens/qr_scanner_screen.dart';
import '../features/petugas/screens/pos_screen.dart';
import '../features/petugas/screens/transaction_history_screen.dart';
import '../features/petugas/screens/profile_screen.dart' as petugas_profile;
import '../features/petugas/screens/active_orders_screen.dart'
    as petugas_active_orders; // ✅ TAMBAHKAN IMPORT
import '../features/admin/screens/admin_main_screen.dart';
import '../features/admin/screens/dashboard_screen.dart' as admin_dashboard;
import '../features/admin/screens/user_management_screen.dart';
import '../features/admin/screens/order_management_screen.dart';
import '../features/admin/screens/financial_report_screen.dart';
import '../features/admin/screens/settings_screen.dart';
import '../models/order_model.dart';

class AppRoutes {
  static Map<String, WidgetBuilder> routes = {
    '/login': (context) => const LoginScreen(),
    '/register': (context) => const RegisterScreen(),
    '/customer_main': (context) => const CustomerMainScreen(),
    '/customer_home': (context) => const CustomerHomeScreen(),
    '/customer_active_orders': (context) => const ActiveOrdersScreen(),
    // ⚠️ Route '/customer_order' DIHAPUS karena sekarang menggunakan navigasi langsung
    // dari home_screen.dart dengan mengirimkan selectedPackage parameter
    '/customer_history': (context) => const OrderHistoryScreen(),
    '/customer_wallet': (context) => const WalletScreen(),
    '/customer_account': (context) => const AccountScreen(),
    '/kurir_main': (context) => const KurirMainScreen(),
    '/kurir_dashboard': (context) =>
        const kurir_dashboard.KurirDashboardScreen(),
    '/kurir_available_orders': (context) => const AvailableOrdersScreen(),
    '/kurir_earnings': (context) => const EarningsScreen(),
    '/kurir_profile': (context) => const kurir_profile.KurirProfileScreen(),
    '/petugas_main': (context) => const PetugasMainScreen(),
    '/petugas_dashboard': (context) =>
        const petugas_dashboard.PetugasDashboardScreen(),
    '/petugas_qr_scanner': (context) => const QRScannerScreen(),
    '/petugas_pos': (context) => const POSScreen(),
    '/petugas_transaction_history': (context) =>
        const TransactionHistoryScreen(),
    '/petugas_profile': (context) =>
        const petugas_profile.PetugasProfileScreen(),
    // ✅ TAMBAHKAN ROUTE UNTUK PETUGAS ACTIVE ORDERS
    '/petugas_active_orders': (context) =>
        const petugas_active_orders.PetugasActiveOrdersScreen(),
    '/admin_main': (context) => const AdminMainScreen(),
    '/admin_dashboard': (context) =>
        const admin_dashboard.AdminDashboardScreen(),
    '/admin_user_management': (context) => const UserManagementScreen(),
    '/admin_order_management': (context) => const OrderManagementScreen(),
    '/admin_financial_report': (context) => const FinancialReportScreen(),
    '/admin_settings': (context) => const AdminSettingsScreen(),
  };

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case '/customer_payment':
        final order = settings.arguments;
        if (order is OrderModel) {
          return MaterialPageRoute(
            builder: (context) => PaymentScreen(order: order),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (context) => const Scaffold(
            appBar: _ErrorAppBar(),
            body: _ErrorBody(message: '❌ Order data tidak valid'),
          ),
        );

      case '/customer_tracking':
        final orderId = settings.arguments as String? ?? '';
        return MaterialPageRoute(
          builder: (context) => OrderTrackingScreen(orderId: orderId),
          settings: settings,
        );

      case '/kurir_delivery':
        final order = settings.arguments;
        if (order is OrderModel) {
          return MaterialPageRoute(
            builder: (_) => DeliveryScreen(order: order),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => const KurirMainScreen(),
        );

      default:
        return MaterialPageRoute(
          builder: (context) => Scaffold(
            appBar: AppBar(title: const Text('Error')),
            body: Center(
              child: Text('Route ${settings.name} tidak ditemukan'),
            ),
          ),
        );
    }
  }

  static void navigateToHome(BuildContext context, String role) {
    print('🔵 AppRoutes.navigateToHome called');
    print('🔵 Role received: "$role"');

    String route;
    if (role == 'admin') {
      route = '/admin_main';
      print('✅ Admin detected, going to admin_main');
    } else if (role == 'petugas') {
      route = '/petugas_main';
      print('✅ Petugas detected, going to petugas_main');
    } else if (role == 'kurir') {
      route = '/kurir_main';
      print('✅ Kurir detected, going to kurir_main');
    } else {
      route = '/customer_main';
      print('✅ Customer detected, going to customer_main');
    }

    Navigator.of(context).pushNamedAndRemoveUntil(route, (route) => false);
  }
}

class _ErrorAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ErrorAppBar();

  @override
  Widget build(BuildContext context) {
    return AppBar(title: const Text('Error'));
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _ErrorBody extends StatelessWidget {
  final String message;

  const _ErrorBody({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(message),
    );
  }
}
