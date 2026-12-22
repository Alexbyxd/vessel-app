import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_button.dart';
import 'package:vessel_app/shared/ui/app_snack_bar.dart';
import 'package:vessel_app/shared/ui/app_text_field.dart';
import 'package:vessel_app/shared/ui/glass_surface.dart';
import 'package:vessel_app/shared/ui/press_scale.dart';
import 'package:vessel_app/shared/ui/tokens.dart';

import '../models/activity_location.dart';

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
  List<NominatimResult> _suggestions = <NominatimResult>[];
  Timer? _debounceTimer;

  static const LatLng _defaultCenter = LatLng(40.4168, -3.7038);

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _nameController = TextEditingController(
      text: widget.initialLocation?.name ?? '',
    );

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
          _suggestions = <NominatimResult>[];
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
      final response = await request
          .close()
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final List<dynamic> data = jsonDecode(body) as List<dynamic>;
        if (mounted) {
          setState(() {
            _suggestions = data
                .map(
                  (item) => NominatimResult.fromJson(
                    item as Map<String, dynamic>,
                  ),
                )
                .toList();
            _isSearching = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _suggestions = <NominatimResult>[];
            _isSearching = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _suggestions = <NominatimResult>[];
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
      _suggestions = <NominatimResult>[];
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
      final response = await request
          .close()
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final data = jsonDecode(body);
        if (data is Map<String, dynamic>) {
          final displayName = data['display_name'] as String?;
          final name = data['name'] as String?;
          final placeName = (name != null && name.isNotEmpty)
              ? name
              : (displayName ?? '');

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

  void _showMessage(String message) {
    if (!mounted) return;
    AppSnackBar.show(context, message: message, tone: AppAlertTone.error);
  }

  Future<void> _getCurrentLocation() async {
    if (_isLocating) return;

    setState(() {
      _isLocating = true;
      _suggestions = <NominatimResult>[];
    });
    _searchFocusNode.unfocus();

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showMessage('Los servicios de ubicación están desactivados.');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showMessage('Permiso de ubicación denegado.');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _showMessage(
          'Permiso de ubicación denegado permanentemente. Habilítalo en los ajustes.',
        );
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
      _showMessage('No se pudo obtener la ubicación GPS: $e');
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
      _suggestions = <NominatimResult>[];
    });
    _searchFocusNode.unfocus();
    _reverseGeocode(point);
  }

  void _zoomIn() {
    final newZoom = (_mapController.camera.zoom + 1.0).clamp(2.0, 18.0);
    _mapController.move(
      _selectedPoint ?? _mapController.camera.center,
      newZoom,
    );
  }

  void _zoomOut() {
    final newZoom = (_mapController.camera.zoom - 1.0).clamp(2.0, 18.0);
    _mapController.move(
      _selectedPoint ?? _mapController.camera.center,
      newZoom,
    );
  }

  void _centerOnMarker() {
    if (_selectedPoint != null) {
      _mapController.move(_selectedPoint!, 15.0);
    }
  }

  void _clearCoordinates() {
    setState(() {
      _selectedPoint = null;
      _suggestions = <NominatimResult>[];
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
      backgroundColor: AppColors.surfaceContainerLowest.withValues(alpha: 0),
      surfaceTintColor: AppColors.surfaceContainerLowest.withValues(alpha: 0),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 720),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadii.standard.xl),
          border: Border.all(
            color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
          ),
          boxShadow: AppShadows.standard.dock,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.standard.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildHeader(isViewer),
              if (!isViewer) _buildNameInput(),
              Expanded(
                child: Stack(
                  children: <Widget>[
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
                      children: <Widget>[
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.sam_app/1.0',
                        ),
                        if (_selectedPoint != null)
                          MarkerLayer(
                            markers: <Marker>[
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
                    Positioned(
                      top: 14,
                      right: 14,
                      child: Column(
                        children: <Widget>[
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
                          if (!isViewer) ...<Widget>[
                            const SizedBox(height: 8),
                            _buildMapControlButton(
                              icon: MingCuteIcons.mgc_navigation_fill,
                              onPressed: _getCurrentLocation,
                              tooltip: 'Usar mi ubicación real',
                              isLoading: _isLocating,
                            ),
                          ],
                          if (_selectedPoint != null) ...<Widget>[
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
                            color: AppColors.surfaceContainerLowest.withValues(
                              alpha: 0.92,
                            ),
                            borderRadius: BorderRadius.circular(
                              AppRadii.standard.md,
                            ),
                            border: Border.all(
                              color: AppColors.outlineVariant.withValues(
                                alpha: 0.6,
                              ),
                            ),
                            boxShadow: AppShadows.standard.card,
                          ),
                          child: Row(
                            children: <Widget>[
                              const Icon(
                                MingCuteIcons.mgc_information_line,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Tocá el mapa o buscá una dirección',
                                  style: AppTypography.bodyMd.copyWith(
                                    fontSize: 12,
                                    height: 15 / 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (_suggestions.isNotEmpty)
                      Positioned(
                        top: 8,
                        left: 14,
                        right: 70,
                        child: Container(
                          constraints: const BoxConstraints(maxHeight: 220),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(
                              AppRadii.standard.lg,
                            ),
                            border: Border.all(
                              color: AppColors.outlineVariant.withValues(
                                alpha: 0.6,
                              ),
                            ),
                            boxShadow: AppShadows.standard.card,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              AppRadii.standard.lg,
                            ),
                            child: ListView.separated(
                              shrinkWrap: true,
                              padding: EdgeInsets.zero,
                              itemCount: _suggestions.length,
                              separatorBuilder: (context, index) => Container(
                                height: 1,
                                color: AppColors.outlineVariant.withValues(
                                  alpha: 0.4,
                                ),
                              ),
                              itemBuilder: (context, index) {
                                final item = _suggestions[index];
                                return Material(
                                  type: MaterialType.transparency,
                                  child: ListTile(
                                    dense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    leading: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: AppColors.secondaryContainer,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        MingCuteIcons.mgc_map_pin_line,
                                        size: 16,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    title: Text(
                                      item.name,
                                      style: AppTypography.bodyMd.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.onSurface,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      item.displayName,
                                      style: AppTypography.bodyMd.copyWith(
                                        fontSize: 11,
                                        color: AppColors.onSurfaceVariant,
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
              _buildBottomActions(isViewer),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isViewer) {
    return GlassSurface(
      borderRadius: 0,
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: AppColors.primaryFixed,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              MingCuteIcons.mgc_map_pin_line,
              size: 20,
              color: AppColors.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  isViewer ? 'Ubicación en el Mapa' : 'Seleccionar Ubicación',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.headlineSm.copyWith(
                    fontSize: 18,
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  isViewer
                      ? 'Vista detallada de la coordenada'
                      : 'Buscá una dirección o tocá un punto en el mapa',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMd.copyWith(
                    fontSize: 12,
                    height: 15 / 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          PressScale(
            semanticLabel: 'Cerrar',
            onTap: () => Navigator.of(context).pop(),
            scale: 0.96,
            child: ExcludeSemantics(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest.withValues(
                    alpha: 0.72,
                  ),
                  borderRadius: BorderRadius.circular(AppRadii.standard.md),
                  border: Border.all(
                    color: AppColors.surfaceContainerLowest.withValues(
                      alpha: 0.9,
                    ),
                  ),
                ),
                child: const Center(
                  child: Icon(
                    MingCuteIcons.mgc_close_line,
                    size: 20,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNameInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: AppColors.surfaceContainerLow,
      child: Row(
        children: <Widget>[
          const Icon(
            MingCuteIcons.mgc_search_line,
            size: 18,
            color: AppColors.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: AppTextField(
              controller: _nameController,
              focusNode: _searchFocusNode,
              onChanged: _onSearchChanged,
              hint: 'Buscar lugar o ingresar nombre...',
              semanticLabel: 'Buscar lugar',
            ),
          ),
          if (_isSearching || _isGeocoding) ...<Widget>[
            const SizedBox(width: 8),
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          ] else if (_nameController.text.isNotEmpty) ...<Widget>[
            const SizedBox(width: 8),
            Semantics(
              label: 'Limpiar búsqueda',
              button: true,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() {
                    _nameController.clear();
                    _suggestions = <NominatimResult>[];
                    _isSearching = false;
                  });
                },
                child: const Icon(
                  MingCuteIcons.mgc_close_circle_line,
                  size: 18,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNauticalPin() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.onPrimary, width: 2.5),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.4),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              MingCuteIcons.mgc_sailboat_fill,
              size: 18,
              color: AppColors.onPrimary,
            ),
          ),
        ),
        Container(
          width: 3,
          height: 8,
          decoration: BoxDecoration(
            color: AppColors.primary,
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
      child: PressScale(
        semanticLabel: tooltip,
        onTap: isLoading ? null : onPressed,
        scale: 0.96,
        child: ExcludeSemantics(
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(AppRadii.standard.md),
              border: Border.all(
                color: AppColors.outlineVariant.withValues(alpha: 0.6),
              ),
              boxShadow: AppShadows.standard.card,
            ),
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  : Icon(icon, size: 20, color: AppColors.primary),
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
    final lng =
        _selectedPoint?.longitude ?? widget.initialLocation?.longitude;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(AppRadii.standard.lg),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.5),
        ),
        boxShadow: AppShadows.standard.card,
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            MingCuteIcons.mgc_map_pin_fill,
            size: 18,
            color: AppColors.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (name.isNotEmpty)
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMd.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                if (lat != null && lng != null)
                  Text(
                    'Lat: ${lat.toStringAsFixed(5)}, Lng: ${lng.toStringAsFixed(5)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMd.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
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
                color: AppColors.onSurfaceVariant,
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
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(
          top: BorderSide(
            color: AppColors.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (isViewer) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                AppButton(
                  label: 'Cerrar',
                  expand: false,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            );
          }

          final isNarrow = constraints.maxWidth < 360;
          final clearButton = AppButton(
            label: 'Limpiar',
            variant: AppButtonVariant.outlined,
            expand: false,
            onPressed: () {
              _nameController.clear();
              _clearCoordinates();
              Navigator.of(context).pop(const ActivityLocation());
            },
          );
          final cancelButton = AppButton(
            label: 'Cancelar',
            variant: AppButtonVariant.text,
            expand: false,
            onPressed: () => Navigator.of(context).pop(),
          );
          final acceptButton = AppButton(
            label: 'Aceptar',
            expand: false,
            icon: MingCuteIcons.mgc_check_line,
            onPressed: _confirm,
          );

          if (isNarrow) {
            return Wrap(
              alignment: WrapAlignment.spaceBetween,
              runAlignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                clearButton,
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[cancelButton, acceptButton],
                ),
              ],
            );
          }

          return Row(
            children: <Widget>[
              clearButton,
              const Spacer(),
              cancelButton,
              const SizedBox(width: 8),
              acceptButton,
            ],
          );
        },
      ),
    );
  }
}
