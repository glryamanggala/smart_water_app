// lib/utils/package_helper.dart
// ✅ Helper untuk mapping package_id ke nama paket

class PackageHelper {
  // ✅ Map package_id → nama paket
  // Sesuaikan dengan data packages Anda
  static const Map<String, String> _packageNames = {
    '1': '600ml',
    '2': '1.5 Liter',
    '3': '5 Liter',
    '4': '19 Liter (Galon)',
    '5': '250ml',
    '6': '330ml',
    '7': '1 Liter',
    '8': 'Galon Premium',
  };

  /// Ambil nama paket dari package_id
  /// Contoh: '1' → '600ml'
  static String getName(String packageId) {
    return _packageNames[packageId] ?? 'Paket $packageId';
  }

  /// Format tampilan: "600ml × 2"
  static String getDisplay(String packageId, int quantity) {
    final name = getName(packageId);
    return '$name × $quantity';
  }

  /// Format lengkap: "Air Minum 600ml × 2 pcs"
  static String getFullDisplay(String packageId, int quantity) {
    final name = getName(packageId);
    return 'Air Minum $name × $quantity pcs';
  }
}
