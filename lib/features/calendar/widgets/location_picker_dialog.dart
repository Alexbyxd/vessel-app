import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart' hide TextField;
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart'
    show Button, InputFeature, TextField;
import '../models/activity_location.dart';

// ── Nautical Palette Constants ─────────────────
const _kBurgundy = Color(0xFF7E2742);
const _kTeal = Color(0xFF095050);
const _kTealMedium = Color(0xFF1A5C5F);
const _kParchment = Color(0xFFFAF6F2);
const _kParchmentCard = Color(0xFFFCFBF7);
const _kBorder = Color(0xFFF0E9D3);
const _kTextPrimary = Color(0xFF1C1B1B);
const _kTextSecondary = Color(0xFF544245);
const _kTextMuted = Color(0xFF877275);

enum LocationPickerMode {
  picker,
  viewer,
}

class NominatimResult {
  final String displayName;
  final String name;
  final double lat;
  final double lon;

  const NominatimResult({
    required this.displayName,
    required this.name,
    required this.lat,
    required this.lon,
  });

  factory NominatimResult.fromJson(Map<String, dynamic> json) {
    final latStr = json['lat']?.toString() ?? '0';
    final lonStr = json['lon']?.toString() ?? '0';
    final displayName = json['display_name']?.toString() ?? '';
    final name = (json['name']?.toString() ?? '').isNotEmpty
        ? json['name'].toString()
        : displayName.split(',').first.trim();

    return NominatimResult(
      displayName: displayName,
      name: name,
      lat: double.tryParse(latStr) ?? 0.0,
      lon: double.tryParse(lonStr) ?? 0.0,
    );
  }
}

/// Dialog or Sheet for viewing and selecting activity locations using OpenStreetMap.
class LocationPickerDialog extends StatefulWidget {
  final ActivityLocation? initialLocation;
  final LocationPickerMode mode;

  const LocationPickerDialog({
    super.key,
    this.initialLocation,
    this.mode = LocationPickerMode.picker,
  });

  /// Helper to open the dialog as a modal dialog or full-screen dialog.
  static Future<ActivityLocation?> show(
    BuildContext context, {
    ActivityLocation? initialLocation,
    LocationPickerMode mode = LocationPickerMode.picker,
  }) {
    return showDialog<ActivityLocation>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => LocationPickerDialog(
        initialLocation: initialLocation,
        mode: mode,
      ),
    );
  }

  @override
  State<LocationPickerDialog> createState() => _LocationPickerDialogState();
}

class _LocationPickerDialogState extends State<LocationPickerDialog> {
  late final TextEditingController _nameController;
  late final MapController _mapController;
  final FocusNode _searchFocusNode = FocusNode();

  LatLng? _selectedPoint;
  double _currentZoom = 13.0;

  bool _isLocating = false;
  bool _isSearching = false;
  bool _isGeocoding = false;
  List<NominatimResult> _suggestions = [];
  Timer? _debounceTimer;

  // Default coordinate if no initial location is provided (Plaza Mayor, Madrid / central reference)
  static const LatLng _defaultCenter = LatLng(40.4168, -3.7038);

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _nameController =
        TextEditingController(text: widget.initialLocation?.name ?? '');

    if (widget.initialLocation != null &&
        widget.initialLocation!.hasCoordinates) {
      _selectedPoint = LatLng(
        widget.initialLocation!.latitude!,
        widget.initialLocation!.longitude!,
      );
      _currentZoom = 15.0;
    } else {
      _currentZoom = 4.0;
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _nameController.dispose();
    _mapController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    final trimmed = query.trim();
    if (trimmed.length < 3) {
      if (_suggestions.isNotEmpty || _isSearching) {
        setState(() {
          _suggestions = [];
          _isSearching = false;
        });
      }
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      _fetchSuggestions(trimmed);
    });
  }

  Future<void> _fetchSuggestions(String query) async {
    if (!mounted) return;
    setState(() {
      _isSearching = true;
    });

    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(query)}&format=json&limit=5&addressdetails=1',
      );
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 5);
      final request = await client.getUrl(uri);
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'com.example.sam_app/1.0',
      );
      final response =
          await request.close().timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final List<dynamic> data = jsonDecode(body) as List<dynamic>;
        if (mounted) {
          setState(() {
            _suggestions = data
                .map((item) =>
                    NominatimResult.fromJson(item as Map<String, dynamic>))
                .toList();
            _isSearching = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _suggestions = [];
            _isSearching = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _suggestions = [];
          _isSearching = false;
        });
      }
    }
  }

  void _selectSuggestion(NominatimResult suggestion) {
    _debounceTimer?.cancel();
    final point = LatLng(suggestion.lat, suggestion.lon);
    setState(() {
      _selectedPoint = point;
      _nameController.text = suggestion.name.isNotEmpty
          ? suggestion.name
          : suggestion.displayName;
      _suggestions = [];
      _isSearching = false;
    });
    _searchFocusNode.unfocus();
    _mapController.move(point, 15.0);
  }

  Future<void> _reverseGeocode(LatLng point) async {
    if (!mounted) return;
    setState(() {
      _isGeocoding = true;
    });

    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?lat=${point.latitude}&lon=${point.longitude}&format=json',
      );
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 5);
      final request = await client.getUrl(uri);
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'com.example.sam_app/1.0',
      );
      final response =
          await request.close().timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final data = jsonDecode(body);
        if (data is Map<String, dynamic>) {
          final displayName = data['display_name'] as String?;
          final name = data['name'] as String?;
          final placeName =
              (name != null && name.isNotEmpty) ? name : (displayName ?? '');

          if (mounted && placeName.isNotEmpty) {
            if (_nameController.text.trim().isEmpty) {
              setState(() {
                _nameController.text = placeName;
              });
            }
          }
        }
      }
    } catch (_) {
      // Graceful fallback for reverse geocoding
    } finally {
      if (mounted) {
        setState(() {
          _isGeocoding = false;
        });
      }
    }
  }

  Future<void> _getCurrentLocation() async {
    if (_isLocating) return;

    setState(() {
      _isLocating = true;
      _suggestions = [];
    });
    _searchFocusNode.unfocus();

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Los servicios de ubicación están desactivados.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Permiso de ubicación denegado.'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Permiso de ubicación denegado permanentemente. Habilítalo en los ajustes.',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      final point = LatLng(position.latitude, position.longitude);
      if (!mounted) return;

      setState(() {
        _selectedPoint = point;
        _currentZoom = 15.0;
      });

      _mapController.move(point, 15.0);
      _reverseGeocode(point);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo obtener la ubicación GPS: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
      }
    }
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) {
    if (widget.mode == LocationPickerMode.viewer) return;

    setState(() {
      _selectedPoint = point;
      _suggestions = [];
    });
    _searchFocusNode.unfocus();
    _reverseGeocode(point);
  }

  void _zoomIn() {
    final newZoom = (_mapController.camera.zoom + 1.0).clamp(2.0, 18.0);
    _mapController.move(_selectedPoint ?? _mapController.camera.center, newZoom);
  }

  void _zoomOut() {
    final newZoom = (_mapController.camera.zoom - 1.0).clamp(2.0, 18.0);
    _mapController.move(_selectedPoint ?? _mapController.camera.center, newZoom);
  }

  void _centerOnMarker() {
    if (_selectedPoint != null) {
      _mapController.move(_selectedPoint!, 15.0);
    }
  }

  void _clearCoordinates() {
    setState(() {
      _selectedPoint = null;
      _suggestions = [];
    });
  }

  void _confirm() {
    final name = _nameController.text.trim();
    final result = ActivityLocation(
      name: name.isNotEmpty ? name : null,
      latitude: _selectedPoint?.latitude,
      longitude: _selectedPoint?.longitude,
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final isViewer = widget.mode == LocationPickerMode.viewer;
    final initialCenter = _selectedPoint ?? _defaultCenter;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 720),
        decoration: BoxDecoration(
          color: _kParchmentCard,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _kBorder, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Header ─────────────────────────────────
              _buildHeader(isViewer),

              // ── Search / Name Input (Picker mode) ──────
              if (!isViewer) _buildNameInput(),

              // ── Map Container ──────────────────────────
              Expanded(
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: initialCenter,
                        initialZoom: _currentZoom,
                        onTap: _onMapTap,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.all,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.sam_app/1.0',
                          tileBuilder: (context, tileWidget, tile) {
                            return tileWidget;
                          },
                        ),
                        if (_selectedPoint != null)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: _selectedPoint!,
                                width: 48,
                                height: 48,
                                alignment: Alignment.topCenter,
                                child: _buildNauticalPin(),
                              ),
                            ],
                          ),
                      ],
                    ),

                    // Floating Map Controls (Zoom / Recenter / GPS)
                    Positioned(
                      top: 14,
                      right: 14,
                      child: Column(
                        children: [
                          _buildMapControlButton(
                            icon: MingCuteIcons.mgc_add_line,
                            onPressed: _zoomIn,
                            tooltip: 'Acercar',
                          ),
                          const SizedBox(height: 8),
                          _buildMapControlButton(
                            icon: MingCuteIcons.mgc_minimize_line,
                            onPressed: _zoomOut,
                            tooltip: 'Alejar',
                          ),
                          if (!isViewer) ...[
                            const SizedBox(height: 8),
                            _buildMapControlButton(
                              icon: MingCuteIcons.mgc_navigation_fill,
                              onPressed: _getCurrentLocation,
                              tooltip: 'Usar mi ubicación real',
                              isLoading: _isLocating,
                            ),
                          ],
                          if (_selectedPoint != null) ...[
                            const SizedBox(height: 8),
                            _buildMapControlButton(
                              icon: MingCuteIcons.mgc_target_line,
                              onPressed: _centerOnMarker,
                              tooltip: 'Centrar en marcador',
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Instruction Banner (Picker Mode without selected point)
                    if (!isViewer &&
                        _selectedPoint == null &&
                        _suggestions.isEmpty)
                      Positioned(
                        top: 14,
                        left: 14,
                        right: 70,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _kParchmentCard.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _kBorder),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                MingCuteIcons.mgc_information_line,
                                size: 16,
                                color: _kTealMedium,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Tocá el mapa o buscá una dirección',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _kTextSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Search Suggestions Dropdown Overlay
                    if (_suggestions.isNotEmpty)
                      Positioned(
                        top: 8,
                        left: 14,
                        right: 70,
                        child: Container(
                          constraints: const BoxConstraints(maxHeight: 220),
                          decoration: BoxDecoration(
                            color: _kParchmentCard,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _kBorder, width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: ListView.separated(
                              shrinkWrap: true,
                              padding: EdgeInsets.zero,
                              itemCount: _suggestions.length,
                              separatorBuilder: (context, index) =>
                                  const Divider(
                                height: 1,
                                color: _kBorder,
                              ),
                              itemBuilder: (context, index) {
                                final item = _suggestions[index];
                                return Material(
                                  color: Colors.transparent,
                                  child: ListTile(
                                    dense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    leading: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: _kTealMedium
                                            .withValues(alpha: 0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        MingCuteIcons.mgc_map_pin_line,
                                        size: 16,
                                        color: _kTealMedium,
                                      ),
                                    ),
                                    title: Text(
                                      item.name,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: _kTextPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      item.displayName,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: _kTextMuted,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onTap: () => _selectSuggestion(item),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),

                    // Coordinates & Location details chip (Bottom)
                    if (_selectedPoint != null ||
                        (isViewer &&
                            widget.initialLocation?.name != null &&
                            widget.initialLocation!.name!.isNotEmpty))
                      Positioned(
                        bottom: 14,
                        left: 14,
                        right: 14,
                        child: _buildLocationSummaryBadge(isViewer),
                      ),
                  ],
                ),
              ),

              // ── Bottom Action Bar ──────────────────────
              _buildBottomActions(isViewer),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isViewer) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      decoration: const BoxDecoration(
        color: _kParchmentCard,
        border: Border(bottom: BorderSide(color: _kBorder, width: 1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _kBurgundy.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              MingCuteIcons.mgc_map_pin_line,
              size: 20,
              color: _kBurgundy,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isViewer ? 'Ubicación en el Mapa' : 'Seleccionar Ubicación',
                  style: const TextStyle(
                    fontFamily: 'serif',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _kBurgundy,
                  ),
                ),
                Text(
                  isViewer
                      ? 'Vista detallada de la coordenada'
                      : 'Buscá una dirección o tocá un punto en el mapa',
                  style: const TextStyle(
                    fontSize: 12,
                    color: _kTextMuted,
                  ),
                ),
              ],
            ),
          ),
          Button.ghost(
            onPressed: () => Navigator.of(context).pop(),
            child: const Icon(
              MingCuteIcons.mgc_close_line,
              size: 20,
              color: _kTextSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNameInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: _kParchment,
      child: TextField(
        controller: _nameController,
        focusNode: _searchFocusNode,
        onChanged: _onSearchChanged,
        style: const TextStyle(fontSize: 14, color: _kTextPrimary),
        placeholder: const Text(
          'Buscar lugar o ingresar nombre...',
          style: TextStyle(color: _kTextMuted, fontSize: 13),
        ),
        features: [
          const InputFeature.leading(
            Icon(
              MingCuteIcons.mgc_search_line,
              size: 18,
              color: _kTealMedium,
            ),
          ),
          if (_isSearching || _isGeocoding)
            const InputFeature.trailing(
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(_kTealMedium),
                ),
              ),
            )
          else if (_nameController.text.isNotEmpty)
            InputFeature.trailing(
              GestureDetector(
                onTap: () {
                  setState(() {
                    _nameController.clear();
                    _suggestions = [];
                    _isSearching = false;
                  });
                },
                child: const Icon(
                  MingCuteIcons.mgc_close_circle_line,
                  size: 18,
                  color: _kTextMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNauticalPin() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _kBurgundy,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: _kBurgundy.withValues(alpha: 0.4),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              MingCuteIcons.mgc_sailboat_fill,
              size: 18,
              color: Colors.white,
            ),
          ),
        ),
        Container(
          width: 3,
          height: 8,
          decoration: BoxDecoration(
            color: _kBurgundy,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }

  Widget _buildMapControlButton({
    required IconData icon,
    required VoidCallback onPressed,
    required String tooltip,
    bool isLoading = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _kParchmentCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _kBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(_kTeal),
                      ),
                    )
                  : Icon(icon, size: 20, color: _kTeal),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLocationSummaryBadge(bool isViewer) {
    final name = isViewer
        ? (widget.initialLocation?.name ?? '')
        : _nameController.text.trim();
    final lat = _selectedPoint?.latitude ?? widget.initialLocation?.latitude;
    final lng = _selectedPoint?.longitude ?? widget.initialLocation?.longitude;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _kParchmentCard.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            MingCuteIcons.mgc_map_pin_fill,
            size: 18,
            color: _kBurgundy,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (name.isNotEmpty)
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _kTextPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                if (lat != null && lng != null)
                  Text(
                    'Lat: ${lat.toStringAsFixed(5)}, Lng: ${lng.toStringAsFixed(5)}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: _kTealMedium,
                    ),
                  ),
              ],
            ),
          ),
          if (!isViewer && _selectedPoint != null)
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              icon: const Icon(
                MingCuteIcons.mgc_close_circle_line,
                size: 18,
                color: _kTextMuted,
              ),
              onPressed: _clearCoordinates,
              tooltip: 'Quitar punto',
            ),
        ],
      ),
    );
  }

  Widget _buildBottomActions(bool isViewer) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: const BoxDecoration(
        color: _kParchmentCard,
        border: Border(top: BorderSide(color: _kBorder, width: 1)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (isViewer) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Button.primary(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Cerrar',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          }

          final isNarrow = constraints.maxWidth < 360;

          if (isNarrow) {
            return Wrap(
              alignment: WrapAlignment.spaceBetween,
              runAlignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Button.outline(
                  onPressed: () {
                    _nameController.clear();
                    _clearCoordinates();
                    Navigator.of(context).pop(const ActivityLocation());
                  },
                  child: const Text('Limpiar'),
                ),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Button.ghost(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancelar'),
                    ),
                    Button.primary(
                      onPressed: _confirm,
                      leading: const Icon(
                        MingCuteIcons.mgc_check_line,
                        size: 16,
                      ),
                      child: const Text(
                        'Aceptar',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            );
          }

          return Row(
            children: [
              Button.outline(
                onPressed: () {
                  _nameController.clear();
                  _clearCoordinates();
                  Navigator.of(context).pop(const ActivityLocation());
                },
                child: const Text('Limpiar'),
              ),
              const Spacer(),
              Button.ghost(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
              const SizedBox(width: 8),
              Button.primary(
                onPressed: _confirm,
                leading: const Icon(
                  MingCuteIcons.mgc_check_line,
                  size: 16,
                ),
                child: const Text(
                  'Aceptar',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
