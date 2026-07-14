import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../../../models/address_model.dart';
import '../../../services/address_service.dart';
import '../../../providers/auth_provider.dart';
import '../../../theme/app_theme.dart';

class AddressInputScreen extends StatefulWidget {
  final LatLng? initialLocation;
  final AddressModel? existingAddress; // ✅ TAMBAHKAN untuk edit

  const AddressInputScreen({
    super.key,
    this.initialLocation,
    this.existingAddress,
  });

  @override
  State<AddressInputScreen> createState() => _AddressInputScreenState();
}

class _AddressInputScreenState extends State<AddressInputScreen> {
  late MapController _mapController;
  late LatLng _selectedLocation;

  final _receiverNameController = TextEditingController();
  final _addressController = TextEditingController();

  bool _isDefault = false;
  bool _isLoading = false;
  bool _isLoadingLocation = false;
  int _currentStep = 0;

  final AddressService _addressService = AddressService();

  @override
  void initState() {
    super.initState();
    _mapController = MapController();

    // Jika edit, isi data yang sudah ada
    if (widget.existingAddress != null) {
      _receiverNameController.text = widget.existingAddress!.fullName;
      _addressController.text = widget.existingAddress!.street;
      _selectedLocation = LatLng(
        widget.existingAddress!.latitude,
        widget.existingAddress!.longitude,
      );
      _isDefault = widget.existingAddress!.isDefault;
      _currentStep = 1;
    } else {
      _selectedLocation =
          widget.initialLocation ?? const LatLng(-0.5500, 120.8250);
    }
  }

  @override
  void dispose() {
    _receiverNameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      bool isEnabled = await Geolocator.isLocationServiceEnabled();
      if (!isEnabled) {
        _showSnack('GPS tidak aktif. Aktifkan GPS terlebih dahulu.',
            isError: true);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        _showSnack('Izin GPS ditolak permanen. Buka pengaturan.',
            isError: true);
        return;
      }
      if (permission == LocationPermission.denied) {
        _showSnack('Izin GPS ditolak.', isError: true);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        timeLimit: const Duration(seconds: 30),
      );

      final location = LatLng(position.latitude, position.longitude);
      setState(() => _selectedLocation = location);
      _mapController.move(location, 16);
      _showSnack('Lokasi berhasil dimuat', isError: false);
    } catch (e) {
      _showSnack('Error: $e', isError: true);
    } finally {
      setState(() => _isLoadingLocation = false);
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _goToForm() => setState(() => _currentStep = 1);

  Future<void> _saveAddress() async {
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.currentUser;

    final name = _receiverNameController.text.trim();
    final address = _addressController.text.trim();

    if (name.isEmpty) {
      _showSnack('Nama penerima harus diisi', isError: true);
      return;
    }
    if (address.isEmpty) {
      _showSnack('Alamat lengkap harus diisi', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    final addressModel = AddressModel(
      id: widget.existingAddress?.id ??
          'ADDR-${DateTime.now().millisecondsSinceEpoch}',
      userId: user?.id ?? '',
      fullName: name,
      phoneNumber: user?.phone ?? '',
      province: '',
      city: '',
      district: '',
      postalCode: '',
      street: address,
      details: '',
      latitude: _selectedLocation.latitude,
      longitude: _selectedLocation.longitude,
      isDefault: _isDefault,
      createdAt: widget.existingAddress?.createdAt ?? DateTime.now(),
    );

    AddressModel? result;

    if (widget.existingAddress != null) {
      // Update existing address
      result = await _addressService.updateAddress(addressModel);
    } else {
      // Save new address
      result = await _addressService.saveAddress(addressModel);
    }

    setState(() => _isLoading = false);

    if (result != null && mounted) {
      Navigator.pop(context, result);
    } else {
      _showSnack('Gagal menyimpan alamat', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF121212) : Colors.grey[50],
      appBar: AppBar(
        title: Text(
          widget.existingAddress != null
              ? 'Edit Alamat'
              : (_currentStep == 0 ? 'Pilih Lokasi' : 'Detail Penerima'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        backgroundColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: AppTheme.primaryColor,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _currentStep == 0
              ? _buildMapStep(isDarkMode)
              : _buildFormStep(isDarkMode),
    );
  }

  Widget _buildMapStep(bool isDarkMode) {
    return Column(
      children: [
        Expanded(
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selectedLocation,
              initialZoom: 15,
              onTap: (tapPosition, latLng) {
                setState(() => _selectedLocation = latLng);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.smart_water_app',
                maxZoom: 19,
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    width: 50,
                    height: 50,
                    point: _selectedLocation,
                    child: const Icon(
                      Icons.location_pin,
                      color: Colors.red,
                      size: 42,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.touch_app, color: Colors.blue, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Ketuk peta atau seret pin untuk memilih lokasi',
                    style: TextStyle(
                        color: isDarkMode ? Colors.white70 : Colors.grey[600],
                        fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          _isLoadingLocation ? null : _getCurrentLocation,
                      icon: _isLoadingLocation
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location, size: 18),
                      label: Text(
                        _isLoadingLocation ? 'Memuat...' : 'Lokasi Saat Ini',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryColor,
                        side: BorderSide(color: AppTheme.primaryColor),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _goToForm,
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: const Text('Lanjut'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFormStep(bool isDarkMode) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Map Preview
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 140,
              child: Stack(
                children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCenter: _selectedLocation,
                      initialZoom: 15,
                      interactionOptions:
                          const InteractionOptions(flags: InteractiveFlag.none),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.smart_water_app',
                        maxZoom: 19,
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            width: 36,
                            height: 36,
                            point: _selectedLocation,
                            child: const Icon(Icons.location_pin,
                                color: Colors.red, size: 32),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.3)
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),

          TextButton.icon(
            onPressed: () => setState(() => _currentStep = 0),
            icon: Icon(Icons.edit_location_alt,
                size: 16, color: AppTheme.primaryColor),
            label: Text('Ubah Lokasi',
                style: TextStyle(color: AppTheme.primaryColor)),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
          ),
          const SizedBox(height: 20),

          // Nama Penerima
          _buildLabel('Nama Penerima'),
          const SizedBox(height: 8),
          TextField(
            controller: _receiverNameController,
            textCapitalization: TextCapitalization.words,
            decoration: _inputDecoration(
                hint: 'Contoh: Budi Santoso',
                icon: Icons.person_outline,
                isDarkMode: isDarkMode),
          ),
          const SizedBox(height: 20),

          // Alamat Lengkap
          _buildLabel('Alamat Lengkap'),
          const SizedBox(height: 8),
          TextField(
            controller: _addressController,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: _inputDecoration(
                hint: 'Contoh: Jl. Merdeka No. 12',
                icon: Icons.home_outlined,
                isDarkMode: isDarkMode),
          ),
          const SizedBox(height: 20),

          // Set as Default
          Row(
            children: [
              Checkbox(
                value: _isDefault,
                onChanged: (value) =>
                    setState(() => _isDefault = value ?? false),
                activeColor: AppTheme.primaryColor,
              ),
              const Text('Jadikan alamat default'),
            ],
          ),
          const SizedBox(height: 20),

          // Save Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveAddress,
              icon: const Icon(Icons.save_outlined),
              label: Text(
                widget.existingAddress != null
                    ? 'Update Alamat'
                    : 'Simpan Alamat',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => setState(() => _currentStep = 0),
              icon: Icon(Icons.arrow_back,
                  size: 18, color: AppTheme.primaryColor),
              label: Text('Kembali ke Peta',
                  style: TextStyle(color: AppTheme.primaryColor)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppTheme.primaryColor),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
          fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black87),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    required bool isDarkMode,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
          color: isDarkMode ? Colors.white54 : Colors.grey[400], fontSize: 13),
      prefixIcon: Icon(icon,
          color: isDarkMode ? Colors.white54 : Colors.grey[500], size: 20),
      filled: true,
      fillColor: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
            color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
            color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }
}
