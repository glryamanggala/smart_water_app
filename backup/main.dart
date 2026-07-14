import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/app_routes.dart';
import 'config/environment.dart';
import 'providers/auth_provider.dart';
import 'providers/order_provider.dart';
import 'providers/user_provider.dart';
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

  // ✅ STEP 2: Initialize Supabase ONLY (No Firebase)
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
        // ✅ AUTH PROVIDER - CRITICAL
        ChangeNotifierProvider(
          create: (_) => AuthProvider(),
        ),

        // ✅ USER PROVIDER
        ChangeNotifierProvider(
          create: (_) => UserProvider(),
        ),

        // ✅ ORDER PROVIDER
        ChangeNotifierProvider(
          create: (_) => OrderProvider(),
        ),
      ],
      child: MaterialApp(
        title: 'Smart Water System',
        theme: AppTheme.lightTheme,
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
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAuthAndNavigate();
    });
  }

  void _checkAuthAndNavigate() {
    try {
      final authProvider = context.read<AuthProvider>();

      // ✅ PERUBAHAN: user → currentUser
      if (authProvider.currentUser != null &&
          authProvider.currentUser!.id.isNotEmpty) {
        // ✅ PERUBAHAN: user?.role → currentUser?.role
        final role = authProvider.currentUser?.role ?? 'customer';
        final route = switch (role) {
          'customer' => '/customer_main',
          'kurir' => '/kurir_main',
          'petugas' => '/petugas_main',
          'admin' => '/admin_main',
          _ => '/login',
        };

        if (mounted) {
          Navigator.of(context).pushReplacementNamed(route);
        }
      }
    } catch (e) {
      print('❌ Error checking auth: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        // ✅ PERUBAHAN: user → currentUser
        if (authProvider.currentUser != null &&
            authProvider.currentUser!.id.isNotEmpty) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  // ✅ PERUBAHAN: user?.role → currentUser?.role
                  Text('Loading ${authProvider.currentUser?.role ?? 'app'}...'),
                ],
              ),
            ),
          );
        }

        return const LoginScreen();
      },
    );
  }
}
