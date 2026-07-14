import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/theme_provider.dart';
import '../../../services/payment_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/app_loader.dart';
import 'payment_webview.dart';
import 'va_payment_screen.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final PaymentService _paymentService = PaymentService();
  bool _isLoading = false, _isProcessing = false, _showTopUpForm = false;
  double _currentBalance = 0, _selectedTopUpAmount = 50000;
  final List<double> topUpAmounts = [50000, 100000, 250000, 500000, 1000000];

  // Untuk metode pembayaran yang dipilih
  String _selectedPaymentMethod = 'gopay';
  bool _isTransferBankExpanded = false;

  final List<Map<String, dynamic>> _paymentMethods = [
    {
      'id': 'gopay',
      'name': 'GoPay/GoPay Later',
      'icon': Icons.wallet_outlined,
      'color': Colors.green,
      'type': 'webview'
    },
    {
      'id': 'qris',
      'name': 'QRIS',
      'icon': Icons.qr_code_scanner,
      'color': Colors.blue,
      'type': 'webview'
    },
    {
      'id': 'transfer_bank',
      'name': 'Transfer Bank',
      'icon': Icons.account_balance_outlined,
      'color': Colors.blue,
      'type': 'expandable',
      'children': [
        {
          'id': 'bca_va',
          'name': 'BCA',
          'icon': Icons.account_balance,
          'color': Colors.blue,
          'type': 'native_va',
          'bankCode': 'bca'
        },
        {
          'id': 'mandiri_va',
          'name': 'Mandiri',
          'icon': Icons.account_balance,
          'color': Colors.blue,
          'type': 'native_va',
          'bankCode': 'mandiri'
        },
        {
          'id': 'bni_va',
          'name': 'BNI',
          'icon': Icons.account_balance,
          'color': Colors.blue,
          'type': 'native_va',
          'bankCode': 'bni'
        },
        {
          'id': 'bri_va',
          'name': 'BRI',
          'icon': Icons.account_balance,
          'color': Colors.blue,
          'type': 'native_va',
          'bankCode': 'bri'
        },
      ]
    },
    {
      'id': 'credit_card',
      'name': 'Kartu Kredit/Debit',
      'icon': Icons.credit_card_outlined,
      'color': Colors.purple,
      'type': 'webview'
    },
    {
      'id': 'indomaret',
      'name': 'Indomaret',
      'icon': Icons.store_outlined,
      'color': Colors.orange,
      'type': 'webview'
    },
    {
      'id': 'alfamart',
      'name': 'Alfamart',
      'icon': Icons.store_outlined,
      'color': Colors.orange,
      'type': 'webview'
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadBalance();
  }

  Future<void> _loadBalance() async {
    setState(() => _isLoading = true);
    try {
      final authProvider = context.read<AuthProvider>();
      if (authProvider.currentUser != null) {
        final balance = await _paymentService
            .getWalletBalance(authProvider.currentUser!.id);
        setState(() => _currentBalance = balance);
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.currentUser;

    return Scaffold(
      backgroundColor:
          isDarkMode ? const Color(0xFF121212) : const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Dompet Digital'),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: AppTheme.primaryColor,
        elevation: 0,
      ),
      body: _isLoading
          ? const AppLoader()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Balance Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        AppTheme.primaryColor,
                        const Color(0xFF1565C0)
                      ], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Saldo',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 13)),
                        const SizedBox(height: 6),
                        Text(Formatters.formatCurrency(_currentBalance),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Tombol Top Up atau Form
                  if (!_showTopUpForm)
                    Center(
                      child: OutlinedButton.icon(
                        onPressed: () => setState(() => _showTopUpForm = true),
                        icon: Icon(Icons.add,
                            color: AppTheme.primaryColor, size: 18),
                        label: Text('Top Up Saldo',
                            style: TextStyle(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.w500)),
                        style: OutlinedButton.styleFrom(
                            side: BorderSide(color: AppTheme.primaryColor),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 32, vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30))),
                      ),
                    )
                  else
                    _buildTopUpForm(isDarkMode),

                  const SizedBox(height: 28),
                  const Text('Riwayat Transaksi',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  _buildTransactionHistory(isDarkMode),
                ],
              ),
            ),
    );
  }

  Widget _buildTopUpForm(bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Isi Saldo',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              IconButton(
                onPressed: () => setState(() => _showTopUpForm = false),
                icon: Icon(Icons.close,
                    color: isDarkMode ? Colors.white54 : Colors.grey[500]),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Info kuota
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Gratis Admin: Isi Saldo 25x/Bulan\nSisa kuota bulan ini: 20x',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDarkMode ? Colors.white70 : Colors.blue[700],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Title Nominal
          const Text(
            'Pilih Nominal',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),

          // Grid Nominal
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 2.8,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: topUpAmounts.length,
            itemBuilder: (context, index) {
              final amount = topUpAmounts[index];
              final isSelected = _selectedTopUpAmount == amount;
              return GestureDetector(
                onTap: () => setState(() => _selectedTopUpAmount = amount),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.primaryColor
                          : (isDarkMode
                              ? Colors.grey[700]!
                              : Colors.grey[200]!),
                      width: isSelected ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    color: isSelected
                        ? AppTheme.primaryColor.withOpacity(0.05)
                        : (isDarkMode ? const Color(0xFF1E1E1E) : Colors.white),
                  ),
                  child: Center(
                    child: Text(
                      Formatters.formatCurrency(amount),
                      style: TextStyle(
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        fontSize: 14,
                        color: isSelected
                            ? AppTheme.primaryColor
                            : (isDarkMode ? Colors.white : Colors.black87),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),

          // Title Metode Pembayaran
          const Text(
            'Metode Pembayaran',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),

          // List Metode Pembayaran (dengan Transfer Bank expandable)
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _paymentMethods.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final method = _paymentMethods[index];
              return _buildPaymentMethodItem(method, isDarkMode);
            },
          ),
          const SizedBox(height: 24),

          // Tombol Konfirmasi
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isProcessing ? null : _processTopUp,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isProcessing
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Konfirmasi',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
            ),
          ),
          const SizedBox(height: 12),

          // Info tambahan
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.security,
                    size: 16,
                    color: isDarkMode ? Colors.white54 : Colors.grey[500]),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pembayaran diproses secara aman oleh Midtrans',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDarkMode ? Colors.white54 : Colors.grey[500],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodItem(Map<String, dynamic> method, bool isDarkMode) {
    final isExpandable = method['type'] == 'expandable';
    final isExpanded =
        _isTransferBankExpanded && method['id'] == 'transfer_bank';

    return Column(
      children: [
        GestureDetector(
          onTap: () {
            if (isExpandable) {
              setState(() {
                _isTransferBankExpanded = !_isTransferBankExpanded;
                if (!_isTransferBankExpanded) {
                  // Jika collapse, reset selected method ke default
                  _selectedPaymentMethod = 'gopay';
                }
              });
            } else {
              setState(() => _selectedPaymentMethod = method['id']);
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: (method['color'] as Color).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    method['icon'] as IconData,
                    color: method['color'] as Color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    method['name'] as String,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
                if (isExpandable)
                  Icon(
                    isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: isDarkMode ? Colors.white54 : Colors.grey[500],
                  )
                else
                  Radio<String>(
                    value: method['id'] as String,
                    groupValue: _selectedPaymentMethod,
                    onChanged: (value) =>
                        setState(() => _selectedPaymentMethod = value!),
                    activeColor: AppTheme.primaryColor,
                  ),
              ],
            ),
          ),
        ),

        // Children (daftar bank) jika expandable dan expanded
        if (isExpandable && isExpanded)
          Padding(
            padding: const EdgeInsets.only(left: 58),
            child: Column(
              children: (method['children'] as List).map((child) {
                final childId = child['id'] as String;
                final isChildSelected = _selectedPaymentMethod == childId;
                return GestureDetector(
                  onTap: () => setState(() => _selectedPaymentMethod = childId),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: (child['color'] as Color).withOpacity(0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            child['icon'] as IconData,
                            color: child['color'] as Color,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            child['name'] as String,
                            style: TextStyle(
                              fontSize: 13,
                              color:
                                  isDarkMode ? Colors.white70 : Colors.black87,
                            ),
                          ),
                        ),
                        Radio<String>(
                          value: childId,
                          groupValue: _selectedPaymentMethod,
                          onChanged: (value) =>
                              setState(() => _selectedPaymentMethod = value!),
                          activeColor: AppTheme.primaryColor,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildTransactionHistory(bool isDarkMode) {
    final authProvider = context.read<AuthProvider>();
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: authProvider.currentUser != null
          ? _paymentService.getTransactionHistory(authProvider.currentUser!.id)
          : Future.value([]),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        final transactions = snapshot.data ?? [];
        if (transactions.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
                color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              Icon(Icons.history_outlined,
                  size: 48,
                  color: isDarkMode ? Colors.grey[600] : Colors.grey[400]),
              const SizedBox(height: 12),
              Text('Belum ada transaksi',
                  style: TextStyle(
                      color: isDarkMode ? Colors.white54 : Colors.grey[500]))
            ]),
          );
        }
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: transactions.length > 10 ? 10 : transactions.length,
          itemBuilder: (context, index) {
            final t = transactions[index];
            final type = t['type'] as String;
            final amount = (t['amount'] as num?)?.toDouble() ?? 0.0;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color:
                          isDarkMode ? Colors.grey[800]! : Colors.grey[100]!)),
              child: Row(
                children: [
                  Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: type == 'top_up'
                              ? Colors.green.withOpacity(0.1)
                              : Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10)),
                      child: Icon(
                          type == 'top_up'
                              ? Icons.arrow_upward
                              : Icons.arrow_downward,
                          color: type == 'top_up' ? Colors.green : Colors.red,
                          size: 18)),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(type == 'top_up' ? 'Top Up Saldo' : 'Pembayaran',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: isDarkMode
                                    ? Colors.white
                                    : Colors.black87)),
                        if (t['created_at'] != null)
                          Text(_formatDate(t['created_at']),
                              style: TextStyle(
                                  fontSize: 11,
                                  color: isDarkMode
                                      ? Colors.white54
                                      : Colors.grey[500])),
                      ])),
                  Text(
                      '${type == 'top_up' ? '+' : '-'} ${Formatters.formatCurrency(amount)}',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: type == 'top_up' ? Colors.green : Colors.red,
                          fontSize: 14)),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateStr.split('T').first;
    }
  }

  Future<void> _processTopUp() async {
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('User tidak ditemukan')));
      return;
    }

    if (_selectedTopUpAmount < 10000) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Minimal top up Rp 10.000')));
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final orderId = 'TOPUP-${DateTime.now().millisecondsSinceEpoch}';

      // Cari metode yang dipilih
      Map<String, dynamic> selectedMethod = {};
      for (final method in _paymentMethods) {
        if (method['id'] == _selectedPaymentMethod) {
          selectedMethod = method;
          break;
        }
        if (method['type'] == 'expandable' && method.containsKey('children')) {
          for (final child in method['children']) {
            if (child['id'] == _selectedPaymentMethod) {
              selectedMethod = child;
              break;
            }
          }
        }
      }

      final methodType = selectedMethod['type'] as String? ?? 'webview';

      // ✅ Jika pilih Virtual Account (Native)
      if (methodType == 'native_va') {
        final bankCode = selectedMethod['bankCode'] as String;
        String bankName = '';

        switch (bankCode) {
          case 'bca':
            bankName = 'BCA';
            break;
          case 'mandiri':
            bankName = 'Mandiri';
            break;
          case 'bni':
            bankName = 'BNI';
            break;
          case 'bri':
            bankName = 'BRI';
            break;
        }

        final vaData = await _paymentService.createVirtualAccount(
          orderId: orderId,
          amount: _selectedTopUpAmount,
          email: user.email,
          name: user.name,
          phone: user.phone,
          userId: user.id,
          bankCode: bankCode,
        );

        if (vaData != null && mounted) {
          setState(() => _showTopUpForm = false);

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => VirtualAccountScreen(
                vaNumber: vaData['va_number'],
                amount: _selectedTopUpAmount,
                orderId: orderId,
                bankName: bankName,
                expiry: vaData['expiry'] ?? '23:59',
                onSuccess: () {
                  _loadBalance();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✅ Top up berhasil!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                },
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ Gagal membuat Virtual Account'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
      // ✅ Untuk GoPay, QRIS, Kartu Kredit, tetap pakai WebView
      else {
        final snapToken = await _paymentService.createSnapToken(
          orderId: orderId,
          amount: _selectedTopUpAmount,
          email: user.email,
          name: user.name,
          phone: user.phone,
          userId: user.id,
        );

        if (snapToken != null && mounted) {
          setState(() => _showTopUpForm = false);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PaymentWebView(
                snapToken: snapToken,
                amount: _selectedTopUpAmount,
                orderId: orderId,
                onSuccess: () {
                  _loadBalance();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('✅ Top up berhasil!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                },
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ Gagal membuat transaksi'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('❌ Error: $e')));
    } finally {
      setState(() => _isProcessing = false);
    }
  }
}
