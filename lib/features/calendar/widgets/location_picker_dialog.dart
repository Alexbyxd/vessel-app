import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/shared/ui/app_alert.dart';
import 'package:vessel_app/shared/ui/app_snack_bar.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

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
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Navigator.of(context, rootNavigator: true).push<ActivityLocation>(
      _FaroLocationDialogRoute<ActivityLocation>(
        reduceMotion: reduceMotion,
        barrierDismissible: true,
        barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
        barrierColor: FaroColors.ink.withValues(alpha: 0.32),
        pageBuilder: (ctx, animation, secondaryAnimation) =>
            LocationPickerDialog(
              initialLocation: initialLocation,
              mode: mode,
            ),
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
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final radius = BorderRadius.circular(FaroRadii.card);

    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 22),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        namesRoute: true,
        label: isViewer ? 'Ubicación en el Mapa' : 'Seleccionar Ubicación',
        child: Container(
          constraints: const BoxConstraints(maxWidth: 600, maxHeight: 720),
          decoration: BoxDecoration(
            color: FaroColors.paper,
            borderRadius: radius,
            border: Border.all(color: FaroGlass.borderLight),
            boxShadow: <BoxShadow>[
              ...FaroShadows.card,
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.22),
                blurRadius: 64,
                spreadRadius: -32,
                offset: const Offset(0, 34),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildHeader(isViewer),
                if (!isViewer) _buildSearchBar(reduceMotion),
                Expanded(
                  child: _buildMap(isViewer, initialCenter, reduceMotion),
                ),
                _buildBottomActions(isViewer, reduceMotion),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isViewer) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
      decoration: BoxDecoration(
        color: FaroColors.paper.withValues(alpha: 0.72),
        border: Border(
          bottom: BorderSide(color: FaroColors.ink.withValues(alpha: 0.08)),
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: FaroColors.lavender,
              borderRadius: BorderRadius.circular(FaroRadii.md),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: FaroColors.paper.withValues(alpha: 0.95),
                  offset: const Offset(0, 1),
                  blurRadius: 0,
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                MingCuteIcons.mgc_map_pin_line,
                size: 21,
                color: FaroColors.purpleInk,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  isViewer ? 'Ubicación en el Mapa' : 'Seleccionar Ubicación',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FaroText.titleScreen.copyWith(
                    fontSize: 19,
                    height: 21 / 19,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.665,
                    color: FaroColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isViewer
                      ? 'Vista detallada de la coordenada'
                      : 'Buscá una dirección o tocá un punto en el mapa',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: FaroText.bodyMd.copyWith(
                    fontSize: 11.5,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: FaroColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Cerrar',
            child: _FaroPressable(
              semanticLabel: 'Cerrar',
              onTap: () => Navigator.of(context).pop(),
              scale: 0.96,
              child: ExcludeSemantics(
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: FaroColors.paper,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: FaroColors.ink.withValues(alpha: 0.12),
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: FaroColors.paper.withValues(alpha: 0.95),
                        offset: const Offset(0, 1),
                        blurRadius: 0,
                      ),
                      BoxShadow(
                        color: FaroColors.ink.withValues(alpha: 0.16),
                        blurRadius: 14,
                        spreadRadius: -12,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      MingCuteIcons.mgc_close_line,
                      size: 19,
                      color: FaroColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(bool reduceMotion) {
    final isLoading = _isSearching || _isGeocoding;
    final hasText = _nameController.text.isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      color: FaroColors.surfaceContainer,
      child: Row(
        children: <Widget>[
          const Icon(
            MingCuteIcons.mgc_search_line,
            size: 18,
            color: FaroColors.lavenderDeep,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _FaroSearchField(
              controller: _nameController,
              focusNode: _searchFocusNode,
              onChanged: _onSearchChanged,
              hint: 'Buscar lugar o ingresar nombre...',
              semanticLabel: 'Buscar lugar',
              reduceMotion: reduceMotion,
              trailing: isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: FaroColors.lavenderDeep,
                      ),
                    )
                  : (hasText
                      ? _FaroPressable(
                          semanticLabel: 'Limpiar búsqueda',
                          onTap: () {
                            setState(() {
                              _nameController.clear();
                              _suggestions = <NominatimResult>[];
                              _isSearching = false;
                            });
                          },
                          scale: 0.96,
                          child: const ExcludeSemantics(
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Center(
                                child: Icon(
                                  MingCuteIcons.mgc_close_circle_line,
                                  size: 18,
                                  color: FaroColors.ink,
                                ),
                              ),
                            ),
                          ),
                        )
                      : null),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap(
    bool isViewer,
    LatLng initialCenter,
    bool reduceMotion,
  ) {
    final showSummary = _selectedPoint != null ||
        (isViewer &&
            widget.initialLocation?.name != null &&
            widget.initialLocation!.name!.isNotEmpty);
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: ColoredBox(
            color: FaroColors.surfaceContainer,
            child: FlutterMap(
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
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.sam_app/1.0',
                ),
                if (_selectedPoint != null)
                  MarkerLayer(
                    markers: <Marker>[
                      Marker(
                        point: _selectedPoint!,
                        width: 52,
                        height: 56,
                        alignment: Alignment.topCenter,
                        child: _FaroPinDrop(
                          key: ValueKey<LatLng>(_selectedPoint!),
                          reduceMotion: reduceMotion,
                          child: _buildNauticalPin(),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 12,
          right: 12,
          child: Column(
            children: <Widget>[
              _buildMapControlButton(
                icon: MingCuteIcons.mgc_add_line,
                onPressed: _zoomIn,
                tooltip: 'Acercar',
                reduceMotion: reduceMotion,
              ),
              const SizedBox(height: 8),
              _buildMapControlButton(
                icon: MingCuteIcons.mgc_minimize_line,
                onPressed: _zoomOut,
                tooltip: 'Alejar',
                reduceMotion: reduceMotion,
              ),
              if (!isViewer) ...<Widget>[
                const SizedBox(height: 8),
                _buildMapControlButton(
                  icon: MingCuteIcons.mgc_navigation_fill,
                  onPressed: _getCurrentLocation,
                  tooltip: 'Usar mi ubicación real',
                  isLoading: _isLocating,
                  reduceMotion: reduceMotion,
                ),
              ],
              if (_selectedPoint != null) ...<Widget>[
                const SizedBox(height: 8),
                _buildMapControlButton(
                  icon: MingCuteIcons.mgc_target_line,
                  onPressed: _centerOnMarker,
                  tooltip: 'Centrar en marcador',
                  reduceMotion: reduceMotion,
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
                color: FaroColors.paper.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(FaroRadii.md),
                border: Border.all(
                  color: FaroColors.ink.withValues(alpha: 0.08),
                ),
                boxShadow: FaroShadows.card,
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    MingCuteIcons.mgc_information_line,
                    size: 16,
                    color: FaroColors.purpleInk,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tocá el mapa o buscá una dirección',
                      style: FaroText.bodyMd.copyWith(
                        fontSize: 12,
                        height: 15 / 12,
                        fontWeight: FontWeight.w600,
                        color: FaroColors.muted,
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
            right: 64,
            child: _FaroSheetReveal(
              key: ValueKey<String>(
                'suggestions_${_suggestions.first.displayName}_${_suggestions.length}',
              ),
              reduceMotion: reduceMotion,
              child: _FaroGlassSurface(
                reduceMotion: reduceMotion,
                borderRadius: BorderRadius.circular(FaroRadii.lg),
                boxShadow: FaroShadows.card,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(5),
                    itemCount: _suggestions.length,
                    separatorBuilder: (context, index) => Divider(
                      height: 1,
                      thickness: 1,
                      indent: 8,
                      endIndent: 8,
                      color: FaroColors.hairline.withValues(alpha: 0.9),
                    ),
                    itemBuilder: (context, index) =>
                        _buildSuggestionItem(_suggestions[index]),
                  ),
                ),
              ),
            ),
          ),
        if (showSummary)
          Positioned(
            bottom: 12,
            left: 12,
            right: 12,
            child: _FaroStateReveal(
              key: ValueKey<String>(
                'coords_${_selectedPoint?.latitude}_${_selectedPoint?.longitude}_${widget.initialLocation?.name}',
              ),
              reduceMotion: reduceMotion,
              child: _buildLocationSummaryBadge(isViewer),
            ),
          ),
      ],
    );
  }

  Widget _buildSuggestionItem(NominatimResult item) {
    return _FaroPressable(
      semanticLabel: '${item.name}, ${item.displayName}',
      onTap: () => _selectSuggestion(item),
      scale: 0.985,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: FaroColors.lavender,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    MingCuteIcons.mgc_map_pin_line,
                    size: 16,
                    color: FaroColors.purpleInk,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FaroText.bodyMd.copyWith(
                        fontSize: 12,
                        height: 16 / 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.12,
                        color: FaroColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FaroText.bodyMd.copyWith(
                        fontSize: 10.5,
                        height: 14 / 10.5,
                        fontWeight: FontWeight.w700,
                        color: FaroColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNauticalPin() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: 44,
          height: 42,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: FaroColors.purple.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: FaroColors.purple.withValues(alpha: 0.55),
                    width: 2,
                  ),
                ),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: FaroColors.purple,
                  shape: BoxShape.circle,
                  border: Border.all(color: FaroColors.paper, width: 2.5),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: FaroColors.ink.withValues(alpha: 0.35),
                      blurRadius: 14,
                      spreadRadius: -8,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    MingCuteIcons.mgc_sailboat_fill,
                    size: 18,
                    color: FaroColors.paper,
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 3,
          height: 8,
          decoration: BoxDecoration(
            color: FaroColors.purple,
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
    required bool reduceMotion,
    bool isLoading = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: _FaroPressable(
        semanticLabel: tooltip,
        onTap: isLoading ? null : onPressed,
        scale: 0.96,
        child: ExcludeSemantics(
          child: _FaroGlassSurface(
            reduceMotion: reduceMotion,
            borderRadius: BorderRadius.circular(FaroRadii.md),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: FaroColors.ink.withValues(alpha: 0.22),
                blurRadius: 22,
                spreadRadius: -18,
                offset: const Offset(0, 12),
              ),
            ],
            child: AnimatedContainer(
              duration: reduceMotion ? Duration.zero : FaroMotion.state,
              curve: FaroMotion.ease,
              width: 44,
              height: 44,
              alignment: Alignment.center,
              child: AnimatedSwitcher(
                duration: reduceMotion ? Duration.zero : FaroMotion.state,
                switchInCurve: FaroMotion.ease,
                switchOutCurve: FaroMotion.ease,
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: Tween<double>(begin: 0.9, end: 1).animate(animation),
                  child: child,
                ),
                child: isLoading
                    ? const SizedBox(
                        key: ValueKey<String>('map_control_loading'),
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: FaroColors.lavenderDeep,
                        ),
                      )
                    : Icon(
                        icon,
                        key: ValueKey<IconData>(icon),
                        size: 20,
                        color: FaroColors.lavenderDeep,
                      ),
              ),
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
    final hasCoords = lat != null && lng != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: FaroColors.ink.withValues(alpha: 0.10),
        ),
        boxShadow: <BoxShadow>[
          ...FaroShadows.card,
          BoxShadow(
            color: FaroColors.paper.withValues(alpha: 0.95),
            offset: const Offset(0, 1),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            MingCuteIcons.mgc_map_pin_fill,
            size: 19,
            color: FaroColors.orangeDeep,
          ),
          const SizedBox(width: 9),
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
                    style: FaroText.bodyMd.copyWith(
                      fontSize: 12.5,
                      height: 16 / 12.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.125,
                      color: FaroColors.ink,
                    ),
                  ),
                if (hasCoords)
                  Text(
                    'Lat: ${lat.toStringAsFixed(5)}, Lng: ${lng.toStringAsFixed(5)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FaroText.bodyMd.copyWith(
                      fontSize: 10.5,
                      height: 14 / 10.5,
                      fontWeight: FontWeight.w700,
                      color: FaroColors.purpleInk,
                      fontFeatures: const <ui.FontFeature>[
                        ui.FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (!isViewer && _selectedPoint != null)
            Tooltip(
              message: 'Quitar punto',
              child: _FaroPressable(
                semanticLabel: 'Quitar punto',
                onTap: _clearCoordinates,
                scale: 0.96,
                child: ExcludeSemantics(
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: FaroColors.surfaceContainer,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: FaroColors.ink.withValues(alpha: 0.08),
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        MingCuteIcons.mgc_close_circle_line,
                        size: 19,
                        color: FaroColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomActions(bool isViewer, bool reduceMotion) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 13),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        border: Border(
          top: BorderSide(color: FaroColors.ink.withValues(alpha: 0.08)),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (isViewer) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                _FaroActionButton(
                  label: 'Cerrar',
                  icon: MingCuteIcons.mgc_check_line,
                  variant: _FaroButtonVariant.primary,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            );
          }

          final isNarrow = constraints.maxWidth < 360;
          final clearButton = _FaroActionButton(
            label: 'Limpiar',
            variant: _FaroButtonVariant.outlined,
            onPressed: () {
              _nameController.clear();
              _clearCoordinates();
              Navigator.of(context).pop(const ActivityLocation());
            },
          );
          final cancelButton = _FaroActionButton(
            label: 'Cancelar',
            variant: _FaroButtonVariant.text,
            onPressed: () => Navigator.of(context).pop(),
          );
          final acceptButton = _FaroActionButton(
            label: 'Aceptar',
            icon: MingCuteIcons.mgc_check_line,
            variant: _FaroButtonVariant.primary,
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

// -----------------------------------------------------------------------------
// Faro Pastel primitives (local to this dialog)
// -----------------------------------------------------------------------------

enum _FaroButtonVariant { primary, outlined, text }

class _FaroActionButton extends StatelessWidget {
  const _FaroActionButton({
    required this.label,
    required this.variant,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final _FaroButtonVariant variant;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    late final Color background;
    late final Color foreground;
    Color? borderColor;
    List<BoxShadow>? shadows;
    switch (variant) {
      case _FaroButtonVariant.primary:
        background = FaroColors.ink;
        foreground = FaroColors.paper;
        shadows = <BoxShadow>[
          BoxShadow(
            color: FaroColors.ink.withValues(alpha: 0.45),
            blurRadius: 24,
            spreadRadius: -16,
            offset: const Offset(0, 16),
          ),
        ];
        break;
      case _FaroButtonVariant.outlined:
        background = FaroColors.paper;
        foreground = FaroColors.ink;
        borderColor = FaroColors.ink.withValues(alpha: 0.14);
        shadows = <BoxShadow>[
          BoxShadow(
            color: FaroColors.paper.withValues(alpha: 0.95),
            offset: const Offset(0, 1),
            blurRadius: 0,
          ),
        ];
        break;
      case _FaroButtonVariant.text:
        background = Colors.transparent;
        foreground = FaroColors.ink;
        break;
    }

    return _FaroPressable(
      semanticLabel: label,
      onTap: onPressed,
      scale: 0.96,
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 44),
          padding: EdgeInsets.symmetric(
            horizontal: variant == _FaroButtonVariant.text ? 12 : 16,
          ),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(FaroRadii.full),
            border: borderColor == null
                ? null
                : Border.all(color: borderColor),
            boxShadow: shadows,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 17, color: foreground),
                const SizedBox(width: 7),
              ],
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FaroText.bodyMd.copyWith(
                  fontSize: 12.5,
                  height: 16 / 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.125,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaroPressable extends StatefulWidget {
  const _FaroPressable({
    required this.child,
    required this.onTap,
    this.scale = 0.96,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final String? semanticLabel;

  @override
  State<_FaroPressable> createState() => _FaroPressableState();
}

class _FaroPressableState extends State<_FaroPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final enabled = widget.onTap != null;
    final scale = (!reduceMotion && _pressed && enabled) ? widget.scale : 1.0;
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      onTap: widget.onTap,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: enabled ? (_) => _setPressed(true) : null,
        onPointerUp: enabled ? (_) => _setPressed(false) : null,
        onPointerCancel: enabled ? (_) => _setPressed(false) : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: widget.onTap,
          onTapCancel: enabled ? () => _setPressed(false) : null,
          child: AnimatedScale(
            scale: scale,
            duration: reduceMotion ? Duration.zero : FaroMotion.press,
            curve: FaroMotion.ease,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _FaroSearchField extends StatefulWidget {
  const _FaroSearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.hint,
    required this.semanticLabel,
    required this.reduceMotion,
    this.trailing,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final String hint;
  final String semanticLabel;
  final bool reduceMotion;
  final Widget? trailing;

  @override
  State<_FaroSearchField> createState() => _FaroSearchFieldState();
}

class _FaroSearchFieldState extends State<_FaroSearchField> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focused = widget.focusNode.hasFocus;
    widget.focusNode.addListener(_handleFocus);
  }

  @override
  void didUpdateWidget(covariant _FaroSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_handleFocus);
      widget.focusNode.addListener(_handleFocus);
      _focused = widget.focusNode.hasFocus;
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_handleFocus);
    super.dispose();
  }

  void _handleFocus() {
    if (!mounted) return;
    final focused = widget.focusNode.hasFocus;
    if (focused != _focused) {
      setState(() => _focused = focused);
    }
  }

  @override
  Widget build(BuildContext context) {
    final borderColor =
        _focused ? FaroColors.lavenderDeep : FaroColors.ink.withValues(alpha: 0.12);
    return AnimatedContainer(
      duration: widget.reduceMotion ? Duration.zero : FaroMotion.state,
      curve: FaroMotion.ease,
      height: 48,
      padding: const EdgeInsets.only(left: 14, right: 4),
      decoration: BoxDecoration(
        color: FaroColors.paper,
        borderRadius: BorderRadius.circular(FaroRadii.squircle),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: <BoxShadow>[
          if (_focused)
            BoxShadow(
              color: FaroColors.lavenderDeep.withValues(alpha: 0.28),
              blurRadius: 0,
              spreadRadius: 3,
            ),
          BoxShadow(
            color: FaroColors.paper.withValues(alpha: 0.95),
            offset: const Offset(0, 1),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Semantics(
              label: widget.semanticLabel,
              child: TextField(
                controller: widget.controller,
                focusNode: widget.focusNode,
                onChanged: widget.onChanged,
                style: FaroText.bodyMd.copyWith(
                  fontSize: 13,
                  height: 16 / 13,
                  fontWeight: FontWeight.w700,
                  color: FaroColors.ink,
                ),
                cursorColor: FaroColors.lavenderDeep,
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: FaroText.bodyMd.copyWith(
                    fontSize: 13,
                    height: 16 / 13,
                    fontWeight: FontWeight.w600,
                    color: FaroColors.ink.withValues(alpha: 0.62),
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  counterText: '',
                ),
              ),
            ),
          ),
          if (widget.trailing != null)
            SizedBox(
              width: 44,
              height: 44,
              child: Center(child: widget.trailing),
            ),
        ],
      ),
    );
  }
}

class _FaroGlassSurface extends StatelessWidget {
  const _FaroGlassSurface({
    required this.child,
    required this.borderRadius,
    required this.reduceMotion,
    this.boxShadow,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final bool reduceMotion;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final surface = Container(
      decoration: BoxDecoration(
        color: reduceMotion
            ? FaroColors.paper
            : FaroColors.paper.withValues(alpha: 0.86),
        borderRadius: borderRadius,
        border: Border.all(
          color: FaroColors.ink.withValues(alpha: 0.10),
        ),
      ),
      child: child,
    );
    final clipped = ClipRRect(
      borderRadius: borderRadius,
      child: reduceMotion
          ? surface
          : BackdropFilter(
              filter: ui.ImageFilter.blur(
                sigmaX: FaroGlass.blurSmall,
                sigmaY: FaroGlass.blurSmall,
              ),
              child: surface,
            ),
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: boxShadow ?? FaroShadows.card,
      ),
      child: clipped,
    );
  }
}

class _FaroPinDrop extends StatelessWidget {
  const _FaroPinDrop({
    super.key,
    required this.reduceMotion,
    required this.child,
  });

  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: FaroMotion.spring,
      curve: FaroMotion.springCurve,
      builder: (context, t, child) {
        return Transform.translate(
          offset: Offset(0, -16 * (1 - t)),
          child: child,
        );
      },
      child: child,
    );
  }
}

class _FaroStateReveal extends StatelessWidget {
  const _FaroStateReveal({
    super.key,
    required this.reduceMotion,
    required this.child,
  });

  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: FaroMotion.state,
      curve: FaroMotion.ease,
      builder: (context, t, child) {
        return Transform.scale(
          scale: 0.97 + 0.03 * t,
          alignment: Alignment.bottomCenter,
          child: child,
        );
      },
      child: child,
    );
  }
}

class _FaroSheetReveal extends StatelessWidget {
  const _FaroSheetReveal({
    super.key,
    required this.reduceMotion,
    required this.child,
  });

  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: FaroMotion.sheet,
      curve: FaroMotion.sheetCurve,
      builder: (context, t, child) {
        return Transform.translate(
          offset: Offset(0, 10 * (1 - t)),
          child: child,
        );
      },
      child: child,
    );
  }
}

class _FaroLocationDialogRoute<T> extends RawDialogRoute<T> {
  _FaroLocationDialogRoute({
    required super.pageBuilder,
    required bool reduceMotion,
    super.barrierDismissible = true,
    super.barrierLabel,
    super.barrierColor,
  })  : _reduceMotion = reduceMotion,
        super(
          transitionDuration:
              reduceMotion ? Duration.zero : FaroMotion.sheet,
          transitionBuilder: (context, animation, secondaryAnimation, child) {
            if (reduceMotion) return child;
            return AnimatedBuilder(
              animation: animation,
              builder: (context, child) {
                final t = FaroMotion.sheetCurve
                    .transform(animation.value.clamp(0.0, 1.0).toDouble());
                return Transform.scale(
                  scale: 0.965 + 0.035 * t,
                  child: child,
                );
              },
              child: child,
            );
          },
        );

  final bool _reduceMotion;

  @override
  Duration get reverseTransitionDuration =>
      _reduceMotion ? Duration.zero : FaroMotion.sheetClose;
}
