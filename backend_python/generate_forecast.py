# backend_python/generate_forecast.py
import os
from supabase import create_client
import pandas as pd
import numpy as np
from statsmodels.tsa.arima.model import ARIMA
from datetime import datetime, timedelta
import json

# ============================================
# CONFIGURASI SUPABASE
# ============================================
SUPABASE_URL = "https://gpdzefizxsnyrelxqdjb.supabase.co"
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImdwZHplZml6eHNueXJlbHhxZGpiIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NDM0MTUxODQsImV4cCI6MjA1ODk5MTE4NH0.VqhLcZ3Oo2ao6GppJlLJvUu_27G6O7AwvLOwWxYJug8"

supabase = create_client(SUPABASE_URL, SUPABASE_KEY)

print("=" * 60)
print("📊 ARIMA Forecast Generator")
print("=" * 60)

# ============================================
# 1. AMBIL DATA ORDER DARI SUPABASE
# ============================================
print("🔵 Fetching orders from Supabase...")

response = supabase.table('orders').select('created_at, total_amount').execute()
orders = response.data

if len(orders) < 30:
    print(f"❌ Data tidak cukup: hanya {len(orders)} order")
    exit()

print(f"✅ {len(orders)} orders fetched")

# ============================================
# 2. PREPARE DATA HARIAN
# ============================================
df = pd.DataFrame(orders)
df['created_at'] = pd.to_datetime(df['created_at'])
df['date'] = df['created_at'].dt.date

daily_revenue = df.groupby('date')['total_amount'].sum().reset_index()
daily_revenue.columns = ['date', 'revenue']
daily_revenue = daily_revenue.sort_values('date').tail(90)

revenue_series = daily_revenue['revenue'].values.astype(float)

print(f"✅ Revenue series: {len(revenue_series)} days")
print(f"   From: {daily_revenue['date'].iloc[0]} to {daily_revenue['date'].iloc[-1]}")

# ============================================
# 3. ARIMA FORECAST
# ============================================
print("🔵 Running ARIMA(1,1,1) forecast...")

try:
    model = ARIMA(revenue_series, order=(1, 1, 1))
    fitted = model.fit()
    
    print(f"✅ Model fitted: AIC = {fitted.aic:.2f}")
    
    # Forecast 30 hari
    forecast_result = fitted.forecast(steps=30)
    conf_int = fitted.get_forecast(steps=30).conf_int()
    
    # Hitung MAPE
    fitted_values = fitted.fittedvalues
    train_mape = np.mean(np.abs((revenue_series[1:] - fitted_values) / revenue_series[1:])) * 100
    
    print(f"✅ MAPE: {train_mape:.2f}%")
    print(f"✅ Total forecast: Rp {sum(forecast_result):,.0f}")
    
except Exception as e:
    print(f"❌ ARIMA error: {e}")
    exit()

# ============================================
# 4. SIMPAN KE SUPABASE
# ============================================
print("🔵 Saving forecast to Supabase...")

# Hapus data forecast lama
supabase.table('forecasts').delete().neq('id', '').execute()
print("   Old forecasts deleted")

# Simpan forecast harian
forecast_dates = [(datetime.now() + timedelta(days=i+1)).date() for i in range(30)]

for i, date in enumerate(forecast_dates):
    supabase.table('forecasts').insert({
        'forecast_date': date.isoformat(),
        'amount': float(forecast_result[i]),
        'lower_bound': float(conf_int.iloc[i, 0]),
        'upper_bound': float(conf_int.iloc[i, 1]),
        'is_historical': False,
        'mape': float(train_mape),
        'total_forecast': float(sum(forecast_result)),
        'created_at': datetime.now().isoformat()
    }).execute()

print(f"✅ {len(forecast_dates)} forecast days saved")

# Simpan summary
summary = {
    'total_forecast': float(sum(forecast_result)),
    'mape': float(train_mape),
    'aic': float(fitted.aic),
    'bic': float(fitted.bic),
    'generated_at': datetime.now().isoformat(),
    'data_points': len(revenue_series)
}

supabase.table('forecast_summary').insert(summary).execute()
print("✅ Forecast summary saved")

print("=" * 60)
print("✅ DONE! Forecast saved to Supabase")
print("=" * 60)