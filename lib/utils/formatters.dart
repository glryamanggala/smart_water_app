import 'package:intl/intl.dart';

class Formatters {
  // ✅ UBAH parameter jadi dynamic atau int, bukan double
  static String formatCurrency(dynamic amount) {
    if (amount == null) return 'Rp 0';

    // Convert ke int jika perlu
    int intAmount = 0;
    if (amount is double) {
      intAmount = amount.toInt();
    } else if (amount is int) {
      intAmount = amount;
    } else {
      intAmount = int.tryParse(amount.toString()) ?? 0;
    }

    // Format dengan comma separator
    final formatter = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    final formatted = intAmount.toString().replaceAllMapped(
          formatter,
          (match) => '${match.group(1)}.',
        );

    return 'Rp $formatted';
  }

  static String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  static String formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}
