import 'package:supabase_flutter/supabase_flutter.dart';

class ShiftService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Start shift for kurir
  Future<bool> startShift(String kurirId) async {
    try {
      await _supabase.from('shifts').insert({
        'kurir_id': kurirId,
        'start_time': DateTime.now().toIso8601String(),
        'status': 'active',
      });

      // Update kurir status
      await _supabase
          .from('users')
          .update({'status': 'online'}).eq('id', kurirId);

      return true;
    } catch (e) {
      return false;
    }
  }

  /// End shift for kurir
  Future<bool> endShift(String kurirId) async {
    try {
      final shift = await _supabase
          .from('shifts')
          .select()
          .eq('kurir_id', kurirId)
          .eq('status', 'active')
          .order('start_time', ascending: false)
          .limit(1)
          .single();

      await _supabase.from('shifts').update({
        'end_time': DateTime.now().toIso8601String(),
        'status': 'completed',
      }).eq('id', shift['id']);

      // Update kurir status
      await _supabase
          .from('users')
          .update({'status': 'offline'}).eq('id', kurirId);

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Check if kurir has active shift
  Future<bool> hasActiveShift(String kurirId) async {
    try {
      final result = await _supabase
          .from('shifts')
          .select()
          .eq('kurir_id', kurirId)
          .eq('status', 'active')
          .limit(1);

      return result.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Get kurir earnings for today
  Future<double> getDailyEarnings(String kurirId) async {
    try {
      final response = await _supabase
          .from('orders')
          .select('total_amount')
          .eq('kurir_id', kurirId)
          .eq('order_status', 'completed')
          .gte(
              'created_at',
              DateTime.now()
                  .subtract(const Duration(days: 1))
                  .toIso8601String());

      double total = 0;
      for (var order in response) {
        total += (order['total_amount'] as num?)?.toDouble() ?? 0.0;
      }
      return total;
    } catch (e) {
      return 0.0;
    }
  }
}
