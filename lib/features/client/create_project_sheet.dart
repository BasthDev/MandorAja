import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/animated_press_button.dart';
import '../../main.dart';

class CreateProjectSheet extends ConsumerStatefulWidget {
  const CreateProjectSheet({super.key, required this.onCreated});

  final VoidCallback onCreated;

  @override
  ConsumerState<CreateProjectSheet> createState() => _CreateProjectSheetState();
}

class _CreateProjectSheetState extends ConsumerState<CreateProjectSheet> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _addressController = TextEditingController();
  String _category = 'Renovasi';
  double _latitude = -6.2088; // Default Jakarta
  double _longitude = 106.8456;
  bool _hasGps = false;
  bool _isLocating = false;
  bool _isSubmitting = false;

  static const _categories = [
    'Renovasi',
    'Bangun Baru',
    'Atap & Plafon',
    'Cat & Finishing',
    'Listrik & Air',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    if (_isLocating) return;
    setState(() => _isLocating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        _showSnack('Izin lokasi ditolak. Menggunakan koordinat default.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (!AppConstants.isWithinIndonesiaBounds(pos.latitude, pos.longitude)) {
        if (!mounted) return;
        _showSnack('Lokasi terdeteksi di luar wilayah Indonesia.');
        return;
      }
      if (!mounted) return;
      setState(() {
        _latitude = pos.latitude;
        _longitude = pos.longitude;
        _hasGps = true;
      });
    } catch (_) {
      if (mounted) _showSnack('Gagal mengambil GPS. Lanjutkan dengan alamat manual.');
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final title = _titleController.text.trim();
    final desc = _descController.text.trim();
    final address = _addressController.text.trim();

    if (title.length < 3) {
      _showSnack('Judul proyek minimal 3 karakter.');
      return;
    }
    if (desc.length < 5) {
      _showSnack('Deskripsi minimal 5 karakter.');
      return;
    }
    if (address.length < 5) {
      _showSnack('Alamat lengkap minimal 5 karakter.');
      return;
    }

    setState(() => _isSubmitting = true);
    final res = await ref.read(supabaseServiceProvider).createProjectRequest(
          title: title,
          category: _category,
          description: desc,
          address: address,
          latitude: _latitude,
          longitude: _longitude,
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res.isErr) {
      _showSnack(res.errorOrNull ?? 'Gagal mengajukan survei.');
    } else {
      Navigator.of(context).pop();
      widget.onCreated();
      _showSnack('Permintaan survei berhasil dikirim!');
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Ajukan Survei Baru',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.darkNavy,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Judul Proyek (mis. Renovasi Dapur)'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: _categories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _category = v);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Deskripsi Pekerjaan'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _addressController,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Alamat Lengkap & Patokan'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _isLocating ? null : _getCurrentLocation,
              icon: _isLocating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(_hasGps ? Icons.check_circle : Icons.my_location),
              label: Text(
                _hasGps
                    ? 'GPS Terkunci (${_latitude.toStringAsFixed(4)}, ${_longitude.toStringAsFixed(4)})'
                    : 'Ambil Titik GPS Lokasi',
              ),
            ),
            const SizedBox(height: 16),
            AnimatedPressButton(
              onPressed: _isSubmitting ? null : _submit,
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Kirim Permintaan Survei'),
            ),
          ],
        ),
      ),
    );
  }
}
