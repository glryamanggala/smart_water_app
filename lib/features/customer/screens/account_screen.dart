import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/theme_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/formatters.dart';
import 'address_list_screen.dart'; // ✅ TAMBAHKAN IMPORT

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        final user = authProvider.currentUser;

        if (user == null) {
          return Center(
            child: Text(
              '❌ User data tidak ditemukan',
              style: TextStyle(
                  color: isDarkMode ? Colors.white70 : Colors.black87),
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile Header
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.primaryColor,
                            const Color(0xFF1565C0)
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          user.name.isNotEmpty
                              ? user.name[0].toUpperCase()
                              : 'C',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user.name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: isDarkMode ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        user.role,
                        style: TextStyle(
                          color: AppTheme.primaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Personal Data Section
              Text(
                'Data Diri',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isDarkMode ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 14),

              _buildInfoCard(
                icon: Icons.email_outlined,
                label: 'Email',
                value: user.email,
                isDarkMode: isDarkMode,
              ),
              const SizedBox(height: 10),

              _buildInfoCard(
                icon: Icons.phone_outlined,
                label: 'Nomor Telepon',
                value: user.phone,
                isDarkMode: isDarkMode,
              ),
              const SizedBox(height: 10),

              _buildInfoCard(
                icon: Icons.verified_user_outlined,
                label: 'Status',
                value: user.status == 'active' ? 'Aktif' : 'Nonaktif',
                isDarkMode: isDarkMode,
              ),
              const SizedBox(height: 20),

              // Edit Profile Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () =>
                      _showEditProfileDialog(context, user, isDarkMode),
                  icon: Icon(Icons.edit_outlined, color: AppTheme.primaryColor),
                  label: Text(
                    'Edit Profil',
                    style: TextStyle(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w500),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppTheme.primaryColor),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Settings Section
              Text(
                'Pengaturan',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isDarkMode ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 14),

              _buildSettingItem(
                icon: Icons.dark_mode_outlined,
                label: 'Mode Gelap',
                isDarkMode: isDarkMode,
                trailing: Switch(
                  value: isDarkMode,
                  onChanged: (value) => themeProvider.setDarkMode(value),
                  activeColor: AppTheme.primaryColor,
                ),
                onTap: () {},
              ),
              const SizedBox(height: 8),

              // ✅ TAMBAHKAN: Menu Alamat Saya
              _buildSettingItem(
                icon: Icons.location_on_outlined,
                label: 'Alamat Saya',
                isDarkMode: isDarkMode,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddressListScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),

              _buildSettingItem(
                icon: Icons.privacy_tip_outlined,
                label: 'Kebijakan Privasi',
                isDarkMode: isDarkMode,
                onTap: () => _showPrivacyDialog(context, isDarkMode),
              ),
              const SizedBox(height: 8),

              _buildSettingItem(
                icon: Icons.help_outline,
                label: 'Pusat Bantuan',
                isDarkMode: isDarkMode,
                onTap: () => _showHelpDialog(context, isDarkMode),
              ),
              const SizedBox(height: 8),

              _buildSettingItem(
                icon: Icons.info_outline,
                label: 'Tentang Aplikasi',
                isDarkMode: isDarkMode,
                onTap: () => _showAboutDialog(context, isDarkMode),
              ),
              const SizedBox(height: 28),

              const Divider(),
              const SizedBox(height: 16),

              // Logout Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _showLogoutDialog(context, isDarkMode),
                  icon: const Icon(Icons.logout, size: 18),
                  label: const Text(
                    'Logout',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String label,
    required String value,
    required bool isDarkMode,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: isDarkMode ? Colors.grey[800]! : Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryColor, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        color: isDarkMode ? Colors.white54 : Colors.grey[500],
                        fontSize: 11)),
                const SizedBox(height: 2),
                Text(value,
                    style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                        color: isDarkMode ? Colors.white : Colors.black87)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String label,
    required bool isDarkMode,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: isDarkMode ? Colors.grey[800]! : Colors.grey[200]!),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.primaryColor, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                    fontSize: 14,
                    color: isDarkMode ? Colors.white : Colors.black87),
              ),
            ),
            if (trailing != null)
              trailing
            else
              Icon(Icons.chevron_right,
                  size: 18,
                  color: isDarkMode ? Colors.white54 : Colors.grey[400]),
          ],
        ),
      ),
    );
  }

  void _showEditProfileDialog(
      BuildContext context, dynamic user, bool isDarkMode) {
    final nameController = TextEditingController(text: user.name);
    final phoneController = TextEditingController(text: user.phone);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        title: Text('Edit Profil',
            style:
                TextStyle(color: isDarkMode ? Colors.white : Colors.black87)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              style:
                  TextStyle(color: isDarkMode ? Colors.white : Colors.black87),
              decoration: InputDecoration(
                labelText: 'Nama',
                labelStyle: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.grey[600]),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneController,
              style:
                  TextStyle(color: isDarkMode ? Colors.white : Colors.black87),
              decoration: InputDecoration(
                labelText: 'Nomor Telepon',
                labelStyle: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.grey[600]),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final authProvider = context.read<AuthProvider>();
              final success = await authProvider.updateProfile(
                userId: user.id,
                name: nameController.text,
                phone: phoneController.text,
              );
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success
                        ? '✅ Profil berhasil diperbarui'
                        : '❌ Gagal memperbarui profil'),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context, bool isDarkMode) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        title: Text('Tentang Aplikasi',
            style:
                TextStyle(color: isDarkMode ? Colors.white : Colors.black87)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Smart Water System',
                style: TextStyle(
                    color: isDarkMode ? Colors.white : Colors.black87)),
            const SizedBox(height: 6),
            Text('Versi: 1.0.0',
                style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.black87)),
            const SizedBox(height: 6),
            Text('Aplikasi pemesanan dan pengiriman air minum bersih.',
                style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.black87)),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup')),
        ],
      ),
    );
  }

  void _showPrivacyDialog(BuildContext context, bool isDarkMode) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        title: Text('Kebijakan Privasi',
            style:
                TextStyle(color: isDarkMode ? Colors.white : Colors.black87)),
        content: Column(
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
                    fontSize: 12,
                    color: isDarkMode ? Colors.white70 : Colors.black87)),
            Text('• Data hanya digunakan untuk keperluan operasional aplikasi.',
                style: TextStyle(
                    fontSize: 12,
                    color: isDarkMode ? Colors.white70 : Colors.black87)),
            Text('• Anda dapat menghapus akun kapan saja.',
                style: TextStyle(
                    fontSize: 12,
                    color: isDarkMode ? Colors.white70 : Colors.black87)),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup')),
        ],
      ),
    );
  }

  void _showHelpDialog(BuildContext context, bool isDarkMode) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        title: Text('Pusat Bantuan',
            style:
                TextStyle(color: isDarkMode ? Colors.white : Colors.black87)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hubungi Customer Service:',
                style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.black87)),
            const SizedBox(height: 8),
            Text('📞 Telepon: (021) 1234-5678',
                style: TextStyle(
                    fontSize: 12,
                    color: isDarkMode ? Colors.white70 : Colors.black87)),
            Text('✉️ Email: support@smartwater.com',
                style: TextStyle(
                    fontSize: 12,
                    color: isDarkMode ? Colors.white70 : Colors.black87)),
            Text('💬 WhatsApp: 0812-3456-7890',
                style: TextStyle(
                    fontSize: 12,
                    color: isDarkMode ? Colors.white70 : Colors.black87)),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup')),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context, bool isDarkMode) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        title: Text('Konfirmasi Logout',
            style:
                TextStyle(color: isDarkMode ? Colors.white : Colors.black87)),
        content: Text('Apakah Anda yakin ingin keluar?',
            style:
                TextStyle(color: isDarkMode ? Colors.white70 : Colors.black87)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(
            onPressed: () async {
              await Provider.of<AuthProvider>(ctx, listen: false).logout();
              if (ctx.mounted) {
                Navigator.pushNamedAndRemoveUntil(
                    ctx, '/login', (route) => false);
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
