import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/app_routes.dart';
import 'config/environment.dart';
import 'providers/auth_provider.dart';
import 'providers/user_provider.dart';
import 'providers/order_provider.dart';
import 'providers/theme_provider.dart';
import 'theme/app_theme.dart';
import 'features/auth/screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ STEP 1: Load .env file
  try {
    await dotenv.load(fileName: ".env");
    print('✅ .env file loaded successfully');
  } catch (e) {
    print('⚠️ Warning: .env file not found: $e');
  }

  // ✅ STEP 2: Initialize Supabase
  try {
    await Supabase.initialize(
      url: Environment.supabaseUrl,
      anonKey: Environment.supabaseAnonKey,
    );
    print('✅ Supabase initialized successfully');
  } catch (e) {
    print('❌ Supabase initialization error: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider()..checkLoginStatus(),
          lazy: false,
        ),
        ChangeNotifierProvider<UserProvider>(
          create: (_) => UserProvider(),
        ),
        ChangeNotifierProvider<OrderProvider>(
          create: (_) => OrderProvider(),
        ),
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider(),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: 'Smart Water System',
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode:
                themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            debugShowCheckedModeBanner: false,
            home: const _HomeRouter(),
            routes: AppRoutes.routes,
            onGenerateRoute: AppRoutes.onGenerateRoute,
            onUnknownRoute: (settings) {
              return MaterialPageRoute(
                builder: (context) => Scaffold(
                  appBar: AppBar(title: const Text('Error')),
                  body: Center(
                    child: Text('Route ${settings.name} not found'),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ✅ HOME ROUTER - Check authentication status
class _HomeRouter extends StatefulWidget {
  const _HomeRouter();

  @override
  State<_HomeRouter> createState() => _HomeRouterState();
}

class _HomeRouterState extends State<_HomeRouter> {
  bool _hasNavigated = false;
  bool _isInitializing = true;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final authProvider = context.read<AuthProvider>();

    while (authProvider.isLoading) {
      await Future.delayed(const Duration(milliseconds: 100));
    }

    if (mounted) {
      setState(() {
        _isInitializing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        if (_isInitializing || authProvider.isLoading) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Memuat aplikasi...'),
                ],
              ),
            ),
          );
        }

        if (_hasNavigated) {
          return const SizedBox.shrink();
        }

        if (authProvider.currentUser != null &&
            authProvider.currentUser!.id.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _navigateToRole(authProvider);
          });
          return const SizedBox.shrink();
        }

        return const LoginScreen();
      },
    );
  }

  void _navigateToRole(AuthProvider authProvider) {
    if (_hasNavigated) return;

    final role = authProvider.currentUser?.role ?? 'customer';

    print('✅ ========== NAVIGATION DEBUG ==========');
    print('✅ User: ${authProvider.currentUser?.name}');
    print('✅ Email: ${authProvider.currentUser?.email}');
    print('✅ Role: $role');
    print('✅ =======================================');

    String route;
    if (role == 'admin') {
      route = '/admin_main';
    } else if (role == 'petugas') {
      route = '/petugas_main';
    } else if (role == 'kurir') {
      route = '/kurir_main';
    } else {
      route = '/customer_main';
    }

    if (mounted) {
      _hasNavigated = true;
      Navigator.of(context).pushReplacementNamed(route);
    }
  }
}
