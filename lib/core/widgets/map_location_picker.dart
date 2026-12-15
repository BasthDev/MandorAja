import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import 'animated_press_button.dart';

class MapLocationPicker extends StatefulWidget {
  const MapLocationPicker({
    super.key,
    required this.initialLatitude,
    required this.initialLongitude,
  });

  final double initialLatitude;
  final double initialLongitude;

  @override
  State<MapLocationPicker> createState() => _MapLocationPickerState();
}

class _MapLocationPickerState extends State<MapLocationPicker> {
  final MapController _mapController = MapController();
  late LatLng _center;
  Timer? _debounce;
  bool _isSettling = false;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    _center = LatLng(widget.initialLatitude, widget.initialLongitude);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onPositionChanged(MapCamera camera, bool hasGesture) {
    if (!hasGesture) return;
    _debounce?.cancel();
    setState(() {
      _center = camera.center;
      _isSettling = true;
    });
    _debounce = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() => _isSettling = false);
    });
  }

  Future<void> _goToMyLocation() async {
    if (_isLocating) return;
    setState(() => _isLocating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Izin lokasi ditolak. Aktifkan GPS di pengaturan.')),
          );
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (!AppConstants.isWithinIndonesiaBounds(pos.latitude, pos.longitude)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Lokasi GPS di luar wilayah Indonesia.')),
          );
        }
        return;
      }
      final target = LatLng(pos.latitude, pos.longitude);
      _mapController.move(target, 16);
      if (mounted) {
        setState(() {
          _center = target;
          _isSettling = false;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mendapatkan lokasi GPS saat ini.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _confirmSelection() {
    if (!AppConstants.isWithinIndonesiaBounds(_center.latitude, _center.longitude)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lokasi harus berada di dalam wilayah Indonesia.'),
        ),
      );
      return;
    }
    Navigator.of(context).pop(_center);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih Lokasi Proyek'),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            tooltip: 'Lokasi Saya',
            onPressed: _goToMyLocation,
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: 15,
              onPositionChanged: _onPositionChanged,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'id.mandoraja.app',
              ),
            ],
          ),
          // Pin tetap di tengah layar
          const Center(
            child: Padding(
              padding: EdgeInsets.only(bottom: 36),
              child: Icon(
                Icons.location_on,
                size: 44,
                color: AppTheme.primaryRed,
              ),
            ),
          ),
          // Tombol Locate (Lokasi HP Saat Ini) di kanan atas kartu bawah
          Positioned(
            right: 16,
            bottom: 152,
            child: FloatingActionButton.small(
              heroTag: 'locate_me_btn',
              backgroundColor: AppTheme.surfaceWhite,
              foregroundColor: AppTheme.darkNavy,
              onPressed: _isLocating ? null : _goToMyLocation,
              child: _isLocating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),
            ),
          ),
          // Info & tombol pilih di bawah
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _isSettling
                          ? 'Menunggu posisi peta stabil (2 detik)...'
                          : 'Koordinat: ${_center.latitude.toStringAsFixed(5)}, ${_center.longitude.toStringAsFixed(5)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: _isSettling ? Colors.orange.shade800 : AppTheme.darkNavy,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    AnimatedPressButton(
                      onPressed: _isSettling ? null : _confirmSelection,
                      child: const Text('Pilih Lokasi Ini'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
