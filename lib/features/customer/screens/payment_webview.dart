import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/payment_service.dart';
import '../../../theme/app_theme.dart';

class PaymentWebView extends StatefulWidget {
  final String snapToken;
  final double amount;
  final String orderId;
  final VoidCallback onSuccess;

  const PaymentWebView({
    super.key,
    required this.snapToken,
    required this.amount,
    required this.orderId,
    required this.onSuccess,
  });

  @override
  State<PaymentWebView> createState() => _PaymentWebViewState();
}

class _PaymentWebViewState extends State<PaymentWebView> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _isProcessing = false;
  bool _hasError = false;
  String? _errorMessage;
  late Future<void> _loadTimeout;

  @override
  void initState() {
    super.initState();
    _initWebView();
    _setLoadTimeout();
  }

  void _setLoadTimeout() {
    _loadTimeout = Future.delayed(const Duration(seconds: 15), () {
      if (_isLoading && mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = 'Koneksi timeout. Silakan periksa internet Anda.';
          _isLoading = false;
        });
      }
    });
  }

  void _initWebView() {
    final paymentUrl =
        'https://app.sandbox.midtrans.com/snap/v2/vtweb/${widget.snapToken}';

    print('🔵 Payment URL: $paymentUrl');
    print('🔵 Order ID: ${widget.orderId}');
    print('🔵 Amount: ${widget.amount}');

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            print('🔵 Page started: $url');
            setState(() => _isLoading = true);
          },
          onPageFinished: (url) {
            print('🔵 Page finished: $url');
            setState(() => _isLoading = false);

            if (_isSuccessUrl(url)) {
              _handlePaymentSuccess();
            }
          },
          onUrlChange: (change) {
            print('🔵 URL change: ${change.url}');
            if (change.url?.contains('success') == true) {
              _handlePaymentSuccess();
            }
          },
          onWebResourceError: (error) {
            print('❌ WebView Error: ${error.description}');
            setState(() {
              _hasError = true;
              _errorMessage = 'Gagal memuat halaman pembayaran';
              _isLoading = false;
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(paymentUrl));
  }

  bool _isSuccessUrl(String url) {
    return url.contains('success') ||
        url.contains('finish') ||
        url.contains('settlement');
  }

  Future<void> _handlePaymentSuccess() async {
    if (_isProcessing) return;
    _isProcessing = true;

    try {
      final authProvider = context.read<AuthProvider>();
      final paymentService = PaymentService();
      final user = authProvider.currentUser;

      if (user != null) {
        await paymentService.topUpWallet(
          userId: user.id,
          amount: widget.amount,
          paymentMethod: 'midtrans',
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Top up berhasil!'),
              backgroundColor: Colors.green,
            ),
          );
          widget.onSuccess();
          Navigator.pop(context);
        }
      }
    } catch (e) {
      print('❌ Payment success error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (_isLoading) {
          return await showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Batalkan Pembayaran?'),
                  content: const Text(
                    'Pembayaran sedang diproses. Apakah Anda yakin ingin membatalkan?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Lanjutkan'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Batalkan',
                          style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              ) ??
              false;
        }
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pembayaran'),
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
          actions: [
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
          ],
        ),
        body: _hasError ? _buildErrorWidget() : _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Memuat pembayaran...',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Text(
                    'Order ID: ${widget.orderId}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Total: ${_formatCurrency(widget.amount)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return WebViewWidget(controller: _controller);
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
          const SizedBox(height: 16),
          Text(
            _errorMessage ?? 'Terjadi kesalahan',
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _hasError = false;
                _errorMessage = null;
                _isLoading = true;
              });
              _initWebView();
              _setLoadTimeout();
            },
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  String _formatCurrency(double amount) {
    final formatter = amount.toStringAsFixed(0);
    return formatter.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }
}
