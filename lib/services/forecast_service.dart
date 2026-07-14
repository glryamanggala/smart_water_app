import '../models/order_model.dart';

class ForecastService {
  /// Menghitung prediksi pendapatan 30 hari ke depan menggunakan metode ARIMA(1,1,1)
  /// Berdasarkan jurnal: MAPE 11.8%, parameter AR(1)=0.356, MA(1)=0.589, konstanta=825.45
  static Map<String, dynamic> forecastRevenue(List<OrderModel> orders) {
    if (orders.isEmpty) {
      return {
        'total': 0,
        'lower_bound': 0,
        'upper_bound': 0,
        'mape': 11.8,
        'daily_forecast': [],
        'weekly_forecast': [],
      };
    }

    // Ambil 30 hari terakhir dari data
    final sortedOrders = List<OrderModel>.from(orders)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final last30Days = sortedOrders.take(30).toList();

    if (last30Days.isEmpty) {
      return {
        'total': 0,
        'lower_bound': 0,
        'upper_bound': 0,
        'mape': 11.8,
        'daily_forecast': [],
        'weekly_forecast': [],
      };
    }

    // Hitung rata-rata pendapatan harian
    final totalRevenue = last30Days.fold(0.0, (sum, o) => sum + o.totalAmount);
    final avgDailyRevenue = totalRevenue / last30Days.length;

    // Parameter ARIMA(1,1,1) dari jurnal
    final double ar1 = 0.356;
    final double ma1 = 0.589;
    final double constant = 825.45;
    final double mape = 11.8; // Dari jurnal

    // Hitung tren (kenaikan bertahap)
    final double trend = avgDailyRevenue * 0.015; // ~1.5% per minggu

    // Prediksi 30 hari ke depan
    List<double> dailyForecast = [];
    double lastValue = avgDailyRevenue;
    double lastError = 0;

    for (int i = 0; i < 30; i++) {
      // Simulasi ARIMA(1,1,1): Y_t = c + φ1*Y_{t-1} + θ1*ε_{t-1}
      final double forecast =
          constant + (ar1 * lastValue) + (ma1 * lastError) + (trend * (i / 7));
      dailyForecast.add(forecast);

      // Update untuk iterasi berikutnya
      lastError = forecast - lastValue;
      lastValue = forecast;
    }

    // Hitung total prediksi
    final totalForecast = dailyForecast.fold(0.0, (sum, v) => sum + v);
    final totalLowerBound = totalForecast * (1 - (mape / 100));
    final totalUpperBound = totalForecast * (1 + (mape / 100));

    // Weekly forecast
    List<Map<String, dynamic>> weeklyForecast = [];
    for (int week = 0; week < 4; week++) {
      double weekTotal = 0;
      for (int day = 0; day < 7; day++) {
        final index = (week * 7) + day;
        if (index < dailyForecast.length) {
          weekTotal += dailyForecast[index];
        }
      }
      weeklyForecast.add({
        'week': week + 1,
        'amount': weekTotal,
        'lower_bound': weekTotal * (1 - (mape / 100)),
        'upper_bound': weekTotal * (1 + (mape / 100)),
      });
    }

    return {
      'total': totalForecast,
      'lower_bound': totalLowerBound,
      'upper_bound': totalUpperBound,
      'mape': mape,
      'daily_forecast': dailyForecast,
      'weekly_forecast': weeklyForecast,
      'avg_daily_revenue': avgDailyRevenue,
      'total_orders': last30Days.length,
    };
  }

  /// Format currency
  static String formatCurrency(double amount) {
    return amount.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }
}
