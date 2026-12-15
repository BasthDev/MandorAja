import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/animated_press_button.dart';
import '../../core/widgets/map_location_picker.dart';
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
  final _scrollController = ScrollController();
  String _category = 'Renovasi';
  double _latitude = -6.2088; // Default Jakarta
  double _longitude = 106.8456;
  bool _hasPickedLocation = false;
  bool _isSubmitting = false;
  String? _inlineError;
  final List<XFile> _selectedPhotos = [];
  final ImagePicker _picker = ImagePicker();

  static const _categories = [
    'Renovasi',
    'Bangun Baru',
    'Atap & Plafon',
    'Cat & Finishing',
    'Listrik & Air',
  ];

  @override
  void dispose() {
    _scrollController.dispose();
    _titleController.dispose();
    _descController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _openMapPicker() async {
    final picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => MapLocationPicker(
          initialLatitude: _latitude,
          initialLongitude: _longitude,
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _latitude = picked.latitude;
        _longitude = picked.longitude;
        _hasPickedLocation = true;
      });
    }
  }

  Future<void> _pickPhotos() async {
    if (_selectedPhotos.length >= 5) {
      _showSnack('Maksimal 5 foto kondisi awal.');
      return;
    }
    final picked = await _picker.pickMultiImage(
      imageQuality: 75,
      maxWidth: 1600,
    );
    if (picked.isNotEmpty && mounted) {
      setState(() {
        final remaining = 5 - _selectedPhotos.length;
        _selectedPhotos.addAll(picked.take(remaining));
      });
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
          photos: _selectedPhotos,
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res.isErr) {
      _showSnack(res.errorOrNull ?? 'Gagal mengajukan survei.');
    } else {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      widget.onCreated();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Permintaan survei berhasil dikirim!'),
          behavior: SnackBarBehavior.fixed,
        ),
      );
    }
  }

  void _showSnack(String msg) {
    if (mounted) {
      setState(() => _inlineError = msg);
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Ajukan Survei Baru',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.darkNavy,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Lengkapi detail pekerjaan dan tentukan titik lokasi proyek Anda di peta.',
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
            if (_inlineError != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.primaryRed.withValues(alpha: 0.4)),
                ),
                child: Text(
                  _inlineError!,
                  style: const TextStyle(color: AppTheme.primaryRed, fontSize: 13),
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Judul Proyek (mis. Renovasi Dapur)'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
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
              onPressed: _openMapPicker,
              icon: Icon(_hasPickedLocation ? Icons.check_circle : Icons.map_outlined),
              label: Text(
                _hasPickedLocation
                    ? 'Lokasi Dipilih (${_latitude.toStringAsFixed(4)}, ${_longitude.toStringAsFixed(4)})'
                    : 'Pilih Lokasi di Peta',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickPhotos,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text('Tambah Foto Kondisi (${_selectedPhotos.length}/5)'),
            ),
            if (_selectedPhotos.isNotEmpty) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 76,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _selectedPhotos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(
                            File(_selectedPhotos[index].path),
                            width: 76,
                            height: 76,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedPhotos.removeAt(index)),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close, size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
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
