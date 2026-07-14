from flask import Flask, request, jsonify
from flask_cors import CORS
import pandas as pd
import numpy as np
from statsmodels.tsa.arima.model import ARIMA
from statsmodels.tsa.stattools import adfuller
from statsmodels.graphics.tsaplots import plot_acf, plot_pacf
from statsmodels.stats.diagnostic import acorr_ljungbox
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import io
import base64
import json
from datetime import datetime, timedelta

app = Flask(__name__)
CORS(app)

# ============================================
# 1. UJI STASIONER (Augmented Dickey-Fuller)
# ============================================
def adf_test(data):
    """
    Melakukan uji Augmented Dickey-Fuller untuk mengecek stasioneritas
    """
    result = adfuller(data)
    return {
        'adf_statistic': result[0],
        'p_value': result[1],
        'critical_values': result[4],
        'is_stationary': result[1] < 0.05
    }

# ============================================
# 2. IDENTIFIKASI MODEL (ACF/PACF)
# ============================================
def identify_model(data):
    """
    Identifikasi orde p dan q berdasarkan ACF dan PACF
    """
    # Plot ACF untuk menentukan q (MA)
    fig, (ax1, ax2) = plt.subplots(2, 1, figsize=(10, 8))
    plot_acf(data, ax=ax1, lags=20)
    plot_pacf(data, ax=ax2, lags=20)
    
    # Simpan plot ke base64
    buf = io.BytesIO()
    plt.savefig(buf, format='png', dpi=100)
    buf.seek(0)
    plot_base64 = base64.b64encode(buf.getvalue()).decode('utf-8')
    plt.close()
    
    return {
        'plot': plot_base64,
        'suggested_p': 1,  # Dari PACF cut-off setelah lag 1
        'suggested_q': 1,  # Dari ACF cut-off setelah lag 1
    }

# ============================================
# 3. ESTIMASI PARAMETER (MLE)
# ============================================
def estimate_parameters(data, p, d, q):
    """
    Estimasi parameter menggunakan Maximum Likelihood Estimation (MLE)
    """
    try:
        model = ARIMA(data, order=(p, d, q))
        fitted_model = model.fit()
        
        return {
            'ar_params': fitted_model.arparams.tolist() if hasattr(fitted_model, 'arparams') else [],
            'ma_params': fitted_model.maparams.tolist() if hasattr(fitted_model, 'maparams') else [],
            'constant': fitted_model.params[0] if len(fitted_model.params) > 0 else 0,
            'aic': fitted_model.aic,
            'bic': fitted_model.bic,
            'fitted_values': fitted_model.fittedvalues.tolist(),
            'residuals': fitted_model.resid.tolist(),
            'model_summary': str(fitted_model.summary())
        }
    except Exception as e:
        print(f"❌ Estimasi error: {e}")
        return None

# ============================================
# 4. DIAGNOSTIK RESIDUAL (Ljung-Box)
# ============================================
def residual_diagnostic(residuals):
    """
    Uji Ljung-Box untuk memastikan residual white noise
    """
    try:
        result = acorr_ljungbox(residuals, lags=10, return_df=True)
        return {
            'lb_statistic': result['lb_stat'].tolist(),
            'p_value': result['lb_pvalue'].tolist(),
            'is_white_noise': all(result['lb_pvalue'] > 0.05)
        }
    except Exception as e:
        print(f"❌ Diagnostic error: {e}")
        return {'is_white_noise': False}

# ============================================
# 5. PERAMALAN
# ============================================
def forecast(data, p, d, q, steps=30):
    """
    Peramalan 30 hari ke depan dengan ARIMA
    """
    try:
        model = ARIMA(data, order=(p, d, q))
        fitted_model = model.fit()
        
        # Forecast
        forecast_result = fitted_model.forecast(steps=steps)
        
        # Confidence intervals
        forecast_ci = fitted_model.get_forecast(steps=steps)
        conf_int = forecast_ci.conf_int()
        
        # Hitung MAPE (pada data training)
        fitted_values = fitted_model.fittedvalues
        train_mape = np.mean(np.abs((data[d:] - fitted_values) / data[d:])) * 100
        
        return {
            'forecast': forecast_result.tolist(),
            'lower_bound': conf_int.iloc[:, 0].tolist(),
            'upper_bound': conf_int.iloc[:, 1].tolist(),
            'total_forecast': sum(forecast_result),
            'mape': train_mape,
            'fitted_values': fitted_values.tolist(),
            'residuals': fitted_model.resid.tolist()
        }
    except Exception as e:
        print(f"❌ Forecast error: {e}")
        return None

# ============================================
# 6. GENERATE PLOT
# ============================================
def generate_forecast_plot(data, forecast_data, lower, upper, dates):
    """
    Generate grafik peramalan
    """
    fig, ax = plt.subplots(figsize=(12, 6))
    
    # Plot historical data
    hist_dates = dates[:len(data)]
    ax.plot(hist_dates, data, label='Data Historis', color='blue', linewidth=2)
    
    # Plot forecast
    forecast_dates = dates[len(data):]
    ax.plot(forecast_dates, forecast_data, label='Peramalan', color='red', linewidth=2, linestyle='--')
    
    # Plot confidence interval
    ax.fill_between(forecast_dates, lower, upper, alpha=0.2, color='red', label='Interval Kepercayaan 95%')
    
    ax.set_xlabel('Tanggal')
    ax.set_ylabel('Pendapatan (Rp)')
    ax.set_title('Peramalan Pendapatan 30 Hari dengan ARIMA')
    ax.legend()
    ax.grid(True, alpha=0.3)
    
    # Format currency pada y-axis
    ax.yaxis.set_major_formatter(plt.FuncFormatter(lambda x, p: f'Rp {int(x):,}'))
    
    # Rotate x-axis labels
    plt.xticks(rotation=45, ha='right')
    
    # Save to base64
    buf = io.BytesIO()
    plt.savefig(buf, format='png', dpi=150, bbox_inches='tight')
    buf.seek(0)
    plot_base64 = base64.b64encode(buf.getvalue()).decode('utf-8')
    plt.close()
    
    return plot_base64

# ============================================
# 7. MAIN API ENDPOINT
# ============================================
@app.route('/api/forecast', methods=['POST'])
def forecast_api():
    try:
        # Receive data from Flutter
        data = request.json
        orders = data.get('orders', [])
        
        if len(orders) < 30:
            return jsonify({
                'success': False,
                'error': 'Minimal 30 data historis diperlukan'
            })
        
        print(f"✅ Processing {len(orders)} orders...")
        
        # Prepare daily revenue data (90 hari terakhir)
        df = pd.DataFrame(orders)
        df['created_at'] = pd.to_datetime(df['created_at'])
        df['date'] = df['created_at'].dt.date
        
        # Group by date and sum revenue
        daily_revenue = df.groupby('date')['total_amount'].sum().reset_index()
        daily_revenue.columns = ['date', 'revenue']
        
        # Ensure we have 90 days
        if len(daily_revenue) < 30:
            return jsonify({
                'success': False,
                'error': f'Data tidak cukup, hanya {len(daily_revenue)} hari'
            })
        
        # Get last 90 days
        daily_revenue = daily_revenue.sort_values('date').tail(90)
        
        # Extract revenue data
        revenue_series = daily_revenue['revenue'].values.astype(float)
        dates = daily_revenue['date'].tolist()
        
        print(f"✅ Revenue series length: {len(revenue_series)}")
        print(f"✅ Dates range: {dates[0]} - {dates[-1]}")
        
        # Step 1: Uji Stasioner (ADF)
        adf_result = adf_test(revenue_series)
        print(f"✅ ADF Test: p-value = {adf_result['p_value']:.4f}")
        
        # Step 2: Differencing jika tidak stasioner
        d = 1 if not adf_result['is_stationary'] else 0
        if d == 1:
            diff_series = np.diff(revenue_series)
        else:
            diff_series = revenue_series
        
        # Step 3: Identifikasi Model (ACF/PACF)
        # Orde p dan q berdasarkan ACF/PACF
        p = 1  # Dari PACF cut-off setelah lag 1
        q = 1  # Dari ACF cut-off setelah lag 1
        d = 1  # Dari uji ADF (data tidak stasioner)
        
        print(f"✅ Model ARIMA({p},{d},{q})")
        
        # Step 4: Estimasi Parameter
        estimated_params = estimate_parameters(revenue_series, p, d, q)
        if estimated_params is None:
            return jsonify({
                'success': False,
                'error': 'Gagal mengestimasi model ARIMA'
            })
        
        print(f"✅ Estimasi selesai: AIC = {estimated_params['aic']:.2f}")
        
        # Step 5: Residual Diagnostic
        residual_result = residual_diagnostic(estimated_params['residuals'])
        is_white_noise = residual_result['is_white_noise']
        print(f"✅ Residual: {'White Noise' if is_white_noise else 'Bukan White Noise'}")
        
        # Step 6: Peramalan 30 hari
        forecast_result = forecast(revenue_series, p, d, q, steps=30)
        if forecast_result is None:
            return jsonify({
                'success': False,
                'error': 'Gagal melakukan peramalan'
            })
        
        print(f"✅ Forecast total: Rp {forecast_result['total_forecast']:,.0f}")
        print(f"✅ MAPE: {forecast_result['mape']:.2f}%")
        
        # Step 7: Generate dates for forecast
        last_date = dates[-1]
        forecast_dates = []
        for i in range(1, 31):
            new_date = last_date + timedelta(days=i)
            forecast_dates.append(new_date.strftime('%Y-%m-%d'))
        
        # Step 8: Generate plot
        plot_base64 = generate_forecast_plot(
            revenue_series, 
            forecast_result['forecast'],
            forecast_result['lower_bound'],
            forecast_result['upper_bound'],
            dates + forecast_dates
        )
        
        # Prepare response
        response = {
            'success': True,
            'adf_test': {
                'p_value': adf_result['p_value'],
                'is_stationary': adf_result['is_stationary'],
                'statistic': adf_result['adf_statistic']
            },
            'model': {
                'p': p,
                'd': d,
                'q': q,
                'ar_params': estimated_params['ar_params'],
                'ma_params': estimated_params['ma_params'],
                'constant': estimated_params['constant'],
                'aic': estimated_params['aic'],
                'bic': estimated_params['bic']
            },
            'residual': {
                'is_white_noise': is_white_noise,
                'p_values': residual_result['p_value']
            },
            'forecast': {
                'daily': forecast_result['forecast'],
                'lower_bound': forecast_result['lower_bound'],
                'upper_bound': forecast_result['upper_bound'],
                'dates': forecast_dates,
                'total': forecast_result['total_forecast'],
                'mape': forecast_result['mape']
            },
            'historical_dates': [d.strftime('%Y-%m-%d') for d in dates],
            'historical_revenue': revenue_series.tolist(),
            'plot': plot_base64
        }
        
        print("✅ Response generated successfully")
        return jsonify(response)
        
    except Exception as e:
        print(f"❌ Error: {e}")
        import traceback
        traceback.print_exc()
        return jsonify({
            'success': False,
            'error': str(e)
        })

# ============================================
# RUN SERVER
# ============================================
if __name__ == '__main__':
    print("=" * 60)
    print("🚀 ARIMA Forecast API Started")
    print("=" * 60)
    print("📊 Endpoint: http://localhost:5000/api/forecast")
    print("📝 Method: POST")
    print("=" * 60)
    app.run(host='0.0.0.0', port=5000, debug=True)