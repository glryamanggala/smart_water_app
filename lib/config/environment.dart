import 'package:flutter_dotenv/flutter_dotenv.dart';

class Environment {
  // ✅ SUPABASE CONFIG
  static String get supabaseUrl {
    return dotenv.env['SUPABASE_URL'] ??
        'https://gpdzefizxsnyrelxqdjb.supabase.co';
  }

  static String get supabaseAnonKey {
    return dotenv.env['SUPABASE_ANON_KEY'] ??
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImdwZHplZml6eHNueXJlbHhxZGpiIiwicm9sZSI6ImFub24iLCJpYXQiOjE2OTAwMDAwMDAsImV4cCI6MTcwMDAwMDAwMH0.placeholder';
  }

  // ✅ FIREBASE CONFIG
  // Note: Firebase Auth untuk web tidak menggunakan API key yang sama
  // Untuk web, Firebase initialization sudah di-handle oleh Supabase
  static String get firebaseApiKey {
    return dotenv.env['FIREBASE_API_KEY'] ?? '';
  }

  // ✅ MIDTRANS CONFIG
  static String get midtransClientKey {
    return dotenv.env['MIDTRANS_CLIENT_KEY'] ?? 'Mid-client-KUhH7LndRB3tWh7s';
  }

  static String get midtransEnvironment {
    return dotenv.env['MIDTRANS_ENVIRONMENT'] ?? 'sandbox';
  }

  // ✅ LOCATION CONFIG
  static double get stationLatitude {
    return double.tryParse(
          dotenv.env['STATION_LATITUDE'] ?? '-0.5500',
        ) ??
        -0.5500;
  }

  static double get stationLongitude {
    return double.tryParse(
          dotenv.env['STATION_LONGITUDE'] ?? '120.8250',
        ) ??
        120.8250;
  }

  // ✅ PACKAGE PRICES
  static const Map<String, int> packagePrices = {
    '600ml': 3000,
    '1.5L': 5000,
    '5L': 12000,
    '19L': 35000,
  };

  // ✅ APP CONFIG
  static const String appName = 'Smart Water System';
  static const String appVersion = '1.0.0';
  static const bool isProduction = false;
  static const bool isWeb = true; // Set to false untuk mobile
}
