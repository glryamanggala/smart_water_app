import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/theme_provider.dart';
import '../../../theme/app_theme.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  bool _notifications = true;
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    setState(() {
      _appVersion = packageInfo.version;
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : Colors.grey[50],
      body: RefreshIndicator(
        onRefresh: () async {},
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primaryColor, const Color(0xFF1565C0)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.settings,
                          color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Settings',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Customize your app experience',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Pengaturan Aplikasi
              Text(
                'Preferences',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDarkMode ? Colors.white : Colors.grey[800]),
              ),
              const SizedBox(height: 12),

              Container(
                decoration: BoxDecoration(
                  color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    SwitchListTile(
                      title: Text('Dark Mode',
                          style: TextStyle(
                              color:
                                  isDarkMode ? Colors.white : Colors.black87)),
                      subtitle: Text('Switch to dark theme',
                          style: TextStyle(
                              color: isDarkMode
                                  ? Colors.white70
                                  : Colors.grey[600])),
                      secondary: Icon(Icons.dark_mode,
                          color: isDarkMode
                              ? Colors.amber
                              : Colors.grey[
                                  700]), // Gunakan secondary, bukan leading
                      value: isDarkMode,
                      onChanged: (value) {
                        themeProvider.setDarkMode(value);
                      },
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: Text('Notifications',
                          style: TextStyle(
                              color:
                                  isDarkMode ? Colors.white : Colors.black87)),
                      subtitle: Text('Receive order updates',
                          style: TextStyle(
                              color: isDarkMode
                                  ? Colors.white70
                                  : Colors.grey[600])),
                      secondary: Icon(Icons.notifications,
                          color: isDarkMode
                              ? Colors.blue
                              : Colors.grey[
                                  700]), // Gunakan secondary, bukan leading
                      value: _notifications,
                      onChanged: (value) {
                        setState(() {
                          _notifications = value;
                        });
                        // TODO: Implement notification settings
                      },
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Informasi Aplikasi
              Text(
                'About',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDarkMode ? Colors.white : Colors.grey[800]),
              ),
              const SizedBox(height: 12),

              Container(
                decoration: BoxDecoration(
                  color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.info_outline,
                          color:
                              isDarkMode ? Colors.white70 : Colors.grey[700]),
                      title: Text('Version',
                          style: TextStyle(
                              color:
                                  isDarkMode ? Colors.white : Colors.black87)),
                      subtitle: Text(
                          _appVersion.isEmpty ? 'Loading...' : _appVersion,
                          style: TextStyle(
                              color: isDarkMode
                                  ? Colors.white70
                                  : Colors.grey[600])),
                      trailing: const Icon(Icons.chevron_right, size: 20),
                      onTap: () {
                        _showAboutDialog(isDarkMode);
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.description_outlined,
                          color:
                              isDarkMode ? Colors.white70 : Colors.grey[700]),
                      title: Text('Privacy Policy',
                          style: TextStyle(
                              color:
                                  isDarkMode ? Colors.white : Colors.black87)),
                      trailing: const Icon(Icons.chevron_right, size: 20),
                      onTap: () {
                        _showPrivacyDialog(isDarkMode);
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.contact_support_outlined,
                          color:
                              isDarkMode ? Colors.white70 : Colors.grey[700]),
                      title: Text('About Developer',
                          style: TextStyle(
                              color:
                                  isDarkMode ? Colors.white : Colors.black87)),
                      trailing: const Icon(Icons.chevron_right, size: 20),
                      onTap: () {
                        _showAboutDeveloperDialog(isDarkMode);
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Tombol Logout
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _showLogoutDialog(context),
                  icon: const Icon(Icons.logout),
                  label: const Text(
                    'Logout',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _showAboutDialog(bool isDarkMode) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        title: Text('About Smart Water App',
            style:
                TextStyle(color: isDarkMode ? Colors.white : Colors.black87)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Version: $_appVersion',
                style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.black87)),
            const SizedBox(height: 8),
            Text('Aplikasi manajemen penjualan air minum isi ulang.',
                style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.black87)),
            const SizedBox(height: 8),
            Text('© 2024 Smart Water App',
                style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.black87)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showPrivacyDialog(bool isDarkMode) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        title: Text('Privacy Policy',
            style:
                TextStyle(color: isDarkMode ? Colors.white : Colors.black87)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Kebijakan Privasi Smart Water App:',
                  style: TextStyle(
                      color: isDarkMode ? Colors.white70 : Colors.black87)),
              const SizedBox(height: 8),
              Text(
                  '• Data pengguna dilindungi dan tidak akan dibagikan kepada pihak ketiga.',
                  style: TextStyle(
                      color: isDarkMode ? Colors.white70 : Colors.black87)),
              const SizedBox(height: 4),
              Text(
                  '• Data hanya digunakan untuk keperluan operasional aplikasi.',
                  style: TextStyle(
                      color: isDarkMode ? Colors.white70 : Colors.black87)),
              const SizedBox(height: 4),
              Text('• Anda dapat menghapus akun kapan saja.',
                  style: TextStyle(
                      color: isDarkMode ? Colors.white70 : Colors.black87)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAboutDeveloperDialog(bool isDarkMode) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        title: Text('About Developer',
            style:
                TextStyle(color: isDarkMode ? Colors.white : Colors.black87)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Smart Water App',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isDarkMode ? Colors.white : Colors.black87)),
            const SizedBox(height: 4),
            Text(
                'Dikembangkan untuk memudahkan manajemen penjualan air minum isi ulang.',
                style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.black87)),
            const SizedBox(height: 8),
            Text('Contact: support@smartwater.com',
                style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.black87)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await Provider.of<AuthProvider>(ctx, listen: false).logout();
              if (ctx.mounted) {
                Navigator.pushNamedAndRemoveUntil(
                  ctx,
                  '/login',
                  (route) => false,
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}
