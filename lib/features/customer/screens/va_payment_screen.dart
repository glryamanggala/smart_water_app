import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../services/payment_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';

class VirtualAccountScreen extends StatefulWidget {
  final String vaNumber;
  final double amount;
  final String orderId;
  final String bankName;
  final String expiry;
  final VoidCallback onSuccess;

  const VirtualAccountScreen({
    super.key,
    required this.vaNumber,
    required this.amount,
    required this.orderId,
    required this.bankName,
    required this.expiry,
    required this.onSuccess,
  });

  @override
  State<VirtualAccountScreen> createState() => _VirtualAccountScreenState();
}

class _VirtualAccountScreenState extends State<VirtualAccountScreen> {
  final PaymentService _paymentService = PaymentService();
  bool _isChecking = false;
  bool _isPaid = false;

  @override
  void initState() {
    super.initState();
    _startCheckingPayment();
  }

  void _startCheckingPayment() {
    Future.delayed(const Duration(seconds: 3), _checkPaymentStatus);
  }

  Future<void> _checkPaymentStatus() async {
    if (_isChecking || _isPaid) return;
    _isChecking = true;

    try {
      final isPaid = await _paymentService.checkPaymentStatus(widget.orderId);

      if (isPaid && mounted) {
        setState(() => _isPaid = true);
        await _paymentService.topUpWallet(
          userId: 'current_user_id', // Sesuaikan dengan user ID
          amount: widget.amount,
          paymentMethod: 'va_${widget.bankName.toLowerCase()}',
        );
        widget.onSuccess();
        if (mounted) Navigator.pop(context);
      } else if (mounted) {
        _isChecking = false;
        Future.delayed(const Duration(seconds: 3), _checkPaymentStatus);
      }
    } catch (e) {
      print('❌ Error checking payment: $e');
      _isChecking = false;
      Future.delayed(const Duration(seconds: 5), _checkPaymentStatus);
    }
  }

  void _copyVaNumber() {
    Clipboard.setData(ClipboardData(text: widget.vaNumber));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Nomor VA disalin'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDarkMode ? const Color(0xFF121212) : const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text('Virtual Account ${widget.bankName}'),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: AppTheme.primaryColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),

            // Icon
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.account_balance_outlined,
                size: 60,
                color: Colors.blue[700],
              ),
            ),
            const SizedBox(height: 20),

            // Title
            Text(
              'Pembayaran Virtual Account',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: isDarkMode ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 8),

            // Amount
            Text(
              Formatters.formatCurrency(widget.amount),
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 24),

            // VA Number Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: isDarkMode ? Colors.grey[800]! : Colors.grey[200]!),
              ),
              child: Column(
                children: [
                  Text(
                    'Nomor Virtual Account',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDarkMode ? Colors.white54 : Colors.grey[500],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.vaNumber,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton.icon(
                        onPressed: _copyVaNumber,
                        icon: const Icon(Icons.copy, size: 16),
                        label: const Text('Salin Nomor'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(width: 16),
                      TextButton.icon(
                        onPressed: () {
                          // Buka aplikasi bank
                        },
                        icon: const Icon(Icons.open_in_browser, size: 16),
                        label: const Text('Buka Aplikasi Bank'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Expiry Info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.timer_outlined, color: Colors.orange, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Selesaikan pembayaran sebelum ${widget.expiry}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange[700],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Instruction
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Cara Pembayaran:',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _instructionStep(
                      '1', 'Buka aplikasi ${widget.bankName} Mobile Banking'),
                  _instructionStep('2', 'Pilih menu Transfer'),
                  _instructionStep(
                      '3', 'Masukkan nomor Virtual Account di atas'),
                  _instructionStep('4', 'Konfirmasi dan selesaikan pembayaran'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline,
                            size: 14, color: AppTheme.primaryColor),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Pembayaran akan otomatis terdeteksi setelah transfer berhasil',
                            style: TextStyle(
                              fontSize: 10,
                              color: isDarkMode
                                  ? Colors.white54
                                  : Colors.grey[600],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Cancel Button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Batal'),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _instructionStep(String number, String text) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Center(
              child: Text(
                number,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                color: isDarkMode ? Colors.white70 : Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
