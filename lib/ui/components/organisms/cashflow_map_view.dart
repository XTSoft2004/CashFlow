import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/core/utils/location_clusterer.dart';

/// Geographic bounding box for filtering items visible inside the map viewport.
@immutable
class CashFlowGeoBounds {
  const CashFlowGeoBounds({
    required this.south,
    required this.north,
    required this.west,
    required this.east,
  });

  final double south;
  final double north;
  final double west;
  final double east;

  bool contains(double latitude, double longitude) {
    if (latitude < south || latitude > north) return false;
    if (west <= east) {
      return longitude >= west && longitude <= east;
    }
    return longitude >= west || longitude <= east;
  }

  @override
  bool operator ==(Object other) =>
      other is CashFlowGeoBounds &&
      other.south == south &&
      other.north == north &&
      other.west == west &&
      other.east == east;

  @override
  int get hashCode => Object.hash(south, north, west, east);
}

/// Immutable marker descriptor for [CashFlowMapView].
@immutable
class CashFlowMapMarker {
  const CashFlowMapMarker({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.title,
    this.count = 1,
    this.signedAmount,
    this.snippet,
    this.photoPath,
    this.icon,
    this.color,
    this.onTap,
  });

  final String id;
  final double latitude;
  final double longitude;
  final String title;
  final int count;
  final int? signedAmount;
  final String? snippet;
  final String? photoPath;
  final IconData? icon;
  final Color? color;
  final VoidCallback? onTap;
}

/// Shared MapLibre GL native GPU map widget used across CashFlow
/// (TransactionsMapScreen & TransactionDetailSheet) with OpenFreeMap Liberty.
class CashFlowMapView extends StatefulWidget {
  const CashFlowMapView({
    super.key,
    required this.markers,
    this.height = 240,
    this.interactive = true,
    this.borderRadius,
    this.overlayBadgeText,
    this.enableClustering = false,
    this.clusterRadiusKm = 0.1,
    this.clusterExpandZoom = 15.5,
    this.focusUserCity = false,
    this.cityWideZoom = 12.2,
    this.onViewportChanged,
    this.onClusterTap,
  });

  final List<CashFlowMapMarker> markers;
  final double? height;
  final bool interactive;
  final BorderRadius? borderRadius;
  final String? overlayBadgeText;
  final bool enableClustering;
  final double clusterRadiusKm;
  final double clusterExpandZoom;
  final bool focusUserCity;
  final double cityWideZoom;
  final ValueChanged<CashFlowGeoBounds>? onViewportChanged;
  final ValueChanged<List<CashFlowMapMarker>>? onClusterTap;

  @override
  State<CashFlowMapView> createState() => _CashFlowMapViewState();
}

class _CashFlowMapViewState extends State<CashFlowMapView> {
  static const _libertyStyleUrl =
      'https://tiles.openfreemap.org/styles/liberty';

  /// Plain paper ground, so pins still show when the basemap cannot load.
  static final String _blankStyleJson = jsonEncode({
    'version': 8,
    'sources': <String, Object>{},
    'layers': [
      {
        'id': 'paper',
        'type': 'background',
        'paint': {'background-color': '#FFF1D6'},
      },
    ],
  });
  static const _styleTimeout = Duration(seconds: 15);

  MapLibreMapController? _controller;
  bool _styleLoaded = false;
  bool _isDisposed = false;
  bool _hasInitializedCamera = false;
  bool _basemapFailed = false;
  Timer? _styleTimer;
  AppLifecycleListener? _lifecycle;
  late double _currentZoom;
  LatLng? _userCityCenter;
  List<CashFlowMapMarker> _renderedMarkers = const [];
  List<CashFlowMapMarker>? _clusteredMarkers;
  double? _clusterZoom;
  bool _renderingMarkers = false;
  bool _renderAgain = false;
  bool _updateCameraNext = false;
  final Map<String, Uint8List> _markerBytesCache = {};
  static const int _maxMarkerCacheSize = 80;

  bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  bool get _shouldCluster =>
      widget.enableClustering && _currentZoom < widget.clusterExpandZoom;

  @override
  void initState() {
    super.initState();
    _currentZoom = widget.focusUserCity
        ? widget.cityWideZoom
        : (widget.markers.length <= 1 ? 16.5 : 12.5);
    if (!_isWidgetTest) {
      _lifecycle = AppLifecycleListener(onResume: _redraw);
      _styleTimer = Timer(_styleTimeout, () {
        if (_isDisposed || !mounted || _styleLoaded) return;
        setState(() => _basemapFailed = true);
      });
      if (widget.focusUserCity) {
        _resolveUserCityCenter();
      }
    }
  }

  /// The native map draws only when something changes, so it stays black after
  /// a system dialog (speech input, a permission) covered the app. Moving the
  /// camera one pixel and back makes it draw again.
  Future<void> _redraw() async {
    await Future<void>.delayed(AppDurations.normal);
    try {
      for (final dx in const [1.0, -1.0]) {
        if (_isDisposed || !mounted || !_styleLoaded) return;
        await _controller?.moveCamera(CameraUpdate.scrollBy(dx, 0));
      }
    } catch (_) {
      // The native view may be gone already.
    }
  }

  Future<void> _resolveUserCityCenter() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return;
      }
      final pos =
          await Geolocator.getLastKnownPosition() ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.low,
              timeLimit: Duration(seconds: 4),
            ),
          );
      if (_isDisposed || !mounted) return;
      _userCityCenter = LatLng(pos.latitude, pos.longitude);
      final controller = _controller;
      if (controller != null && _styleLoaded) {
        _hasInitializedCamera = true;
        await controller.animateCamera(
          CameraUpdate.newLatLngZoom(_userCityCenter!, widget.cityWideZoom),
        );
      } else if (mounted) {
        setState(() {});
      }
    } catch (_) {
      // Fall back to marker centroid or default city center.
    }
  }

  LatLng get _initialCenter {
    if (_userCityCenter != null) return _userCityCenter!;
    if (widget.markers.isEmpty) {
      return const LatLng(10.7769, 106.7009);
    }
    final avgLat =
        widget.markers.fold<double>(0, (s, m) => s + m.latitude) /
        widget.markers.length;
    final avgLng =
        widget.markers.fold<double>(0, (s, m) => s + m.longitude) /
        widget.markers.length;
    return LatLng(avgLat, avgLng);
  }

  Future<Uint8List> _buildMarkerBytes(CashFlowMapMarker marker) async {
    final cacheKey =
        '${marker.count}_${marker.photoPath ?? ''}_${marker.icon?.codePoint ?? 0}_${marker.color?.toARGB32() ?? 0}';
    final cached = _markerBytesCache[cacheKey];
    if (cached != null) return cached;

    final fillColor = marker.color ?? AppColors.ink;

    const shadowPad = 14.0;
    const cardSize = 86.0;
    const cardRadius = 18.0;
    const borderWidth = 4.0;
    const tailWidth = 18.0;
    const tailHeight = 11.0;

    const canvasWidth = cardSize + shadowPad * 2;
    const canvasHeight = shadowPad + cardSize + tailHeight + shadowPad;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    const cardRect = Rect.fromLTWH(shadowPad, shadowPad, cardSize, cardSize);
    final cardRRect = RRect.fromRectAndRadius(
      cardRect,
      const Radius.circular(cardRadius),
    );
    const tipX = canvasWidth / 2;
    const tipY = shadowPad + cardSize + tailHeight;

    final pinPath = Path()
      ..addRRect(cardRRect)
      ..moveTo(tipX - tailWidth / 2, shadowPad + cardSize - 2)
      ..lineTo(tipX, tipY)
      ..lineTo(tipX + tailWidth / 2, shadowPad + cardSize - 2)
      ..close();

    // Soft ambient shadow
    canvas.drawPath(
      pinPath.shift(const Offset(0, 4)),
      Paint()
        ..color = const Color(0x40000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Crisp white frame + pointer
    canvas.drawPath(pinPath, Paint()..color = Colors.white);

    final innerRect = cardRect.deflate(borderWidth);
    final innerRRect = RRect.fromRectAndRadius(
      innerRect,
      const Radius.circular(cardRadius - borderWidth),
    );

    ui.Image? photoImage;
    final path = marker.photoPath;
    if (path != null &&
        !kIsWeb &&
        !path.startsWith('receipt_') &&
        File(path).existsSync()) {
      try {
        final raw = await File(path).readAsBytes();
        final codec = await ui.instantiateImageCodec(
          raw,
          targetWidth: (innerRect.width * 2).toInt(),
          targetHeight: (innerRect.height * 2).toInt(),
        );
        final frame = await codec.getNextFrame();
        photoImage = frame.image;
      } catch (_) {
        photoImage = null;
      }
    }

    canvas.save();
    canvas.clipRRect(innerRRect);

    if (photoImage != null) {
      paintImage(
        canvas: canvas,
        rect: innerRect,
        image: photoImage,
        fit: BoxFit.cover,
      );
      photoImage.dispose();
    } else {
      final pastelBg = Color.lerp(fillColor, Colors.white, 0.82)!;
      canvas.drawRect(innerRect, Paint()..color = pastelBg);

      final effectiveIcon = marker.icon ?? LucideIcons.mapPin;
      final tp = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: String.fromCharCode(effectiveIcon.codePoint),
          style: TextStyle(
            fontSize: 34,
            fontFamily: effectiveIcon.fontFamily,
            package: effectiveIcon.fontPackage,
            color: fillColor,
          ),
        ),
      )..layout();
      tp.paint(
        canvas,
        Offset(
          innerRect.center.dx - tp.width / 2,
          innerRect.center.dy - tp.height / 2,
        ),
      );
    }

    if (marker.count > 1) {
      final countText = '${marker.count}';
      final tp = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: countText,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            height: 1.0,
          ),
        ),
      )..layout();

      const badgePadH = 8.0;
      const badgePadV = 4.0;
      final badgeW = tp.width + badgePadH * 2;
      final badgeH = tp.height + badgePadV * 2;
      final badgeRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          innerRect.left + 6,
          innerRect.bottom - badgeH - 6,
          badgeW,
          badgeH,
        ),
        const Radius.circular(8),
      );
      canvas.drawRRect(
        badgeRect,
        Paint()..color = const Color(0xA6000000),
      );
      tp.paint(
        canvas,
        Offset(
          badgeRect.left + badgePadH,
          badgeRect.top + badgePadV,
        ),
      );
    }

    canvas.restore();

    final picture = recorder.endRecording();
    final image = await picture.toImage(
      canvasWidth.ceil(),
      canvasHeight.ceil(),
    );
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final bytes = byteData!.buffer.asUint8List();

    if (_markerBytesCache.length >= _maxMarkerCacheSize) {
      _markerBytesCache.remove(_markerBytesCache.keys.first);
    }
    _markerBytesCache[cacheKey] = bytes;
    return bytes;
  }

  double _effectiveClusterRadiusKm(double zoom) {
    final zoomDelta = (widget.clusterExpandZoom - zoom).clamp(0.0, 8.0);
    return math.max(widget.clusterRadiusKm, 0.1 * math.pow(2, zoomDelta));
  }

  List<CashFlowMapMarker> _computeDisplayMarkers() {
    if (!_shouldCluster || widget.markers.length <= 1) {
      return widget.markers;
    }
    final zoomBucket = (_currentZoom * 2).floor() / 2;
    final cached = _clusteredMarkers;
    if (cached != null && _clusterZoom == zoomBucket) return cached;
    final groups = LocationClusterer.groupNearby(
      widget.markers,
      (marker) => (marker.latitude, marker.longitude),
      radiusKm: _effectiveClusterRadiusKm(zoomBucket),
    );
    final clustered = <CashFlowMapMarker>[];
    for (final group in groups) {
      final anchor = group.first;
      if (group.length == 1) {
        clustered.add(anchor);
      } else {
        final avgLat =
            group.fold<double>(0, (s, m) => s + m.latitude) / group.length;
        final avgLng = LocationClusterer.meanLongitude(
          group.map((marker) => marker.longitude),
        );
        final showsMoney = group.any((marker) => marker.signedAmount != null);
        final net = group.fold<int>(0, (s, m) => s + (m.signedAmount ?? 0));
        final sign = net >= 0 ? '+' : '-';
        final compact = CurrencyFormatter.formatCompactVnd(net.abs());
        final clusterColor = net >= 0 ? AppColors.income : AppColors.expense;

        String? firstPhotoPath;
        IconData? firstIcon;
        for (final m in group) {
          if (firstPhotoPath == null &&
              m.photoPath != null &&
              !m.photoPath!.startsWith('receipt_') &&
              (kIsWeb || File(m.photoPath!).existsSync())) {
            firstPhotoPath = m.photoPath;
          }
          firstIcon ??= m.icon;
        }

        final minLat = group.map((m) => m.latitude).reduce(math.min);
        final maxLat = group.map((m) => m.latitude).reduce(math.max);
        final minLng = group.map((m) => m.longitude).reduce(math.min);
        final maxLng = group.map((m) => m.longitude).reduce(math.max);
        final isCoLocated =
            (maxLat - minLat).abs() < 0.0002 &&
            (maxLng - minLng).abs() < 0.0002;

        clustered.add(
          CashFlowMapMarker(
            id: 'cluster-${group.map((m) => m.id).join("_")}',
            latitude: avgLat,
            longitude: avgLng,
            title: '${group.length} giao dịch',
            count: group.length,
            signedAmount: showsMoney ? net : null,
            snippet: showsMoney ? '$sign$compact' : null,
            photoPath: firstPhotoPath,
            icon: firstIcon,
            color: clusterColor,
            onTap: () {
              if (widget.onClusterTap != null &&
                  (isCoLocated || _currentZoom >= widget.clusterExpandZoom - 0.5)) {
                widget.onClusterTap!(group);
                return;
              }
              final controller = _controller;
              if (controller != null && !_isDisposed) {
                if (isCoLocated) {
                  widget.onClusterTap?.call(group);
                  return;
                }
                final targetZoom = math.min(
                  18.0,
                  math.max(_currentZoom + 2.0, widget.clusterExpandZoom + 0.3),
                );
                controller.animateCamera(
                  CameraUpdate.newLatLngZoom(
                    LatLng(avgLat, avgLng),
                    targetZoom,
                  ),
                );
              }
            },
          ),
        );
      }
    }
    _clusterZoom = zoomBucket;
    return _clusteredMarkers = clustered;
  }

  Future<void> _syncMarkersAndCamera({bool updateCamera = true}) async {
    _renderAgain = true;
    _updateCameraNext |= updateCamera;
    if (_renderingMarkers) return;
    _renderingMarkers = true;
    try {
      while (_renderAgain && !_isDisposed && mounted) {
        _renderAgain = false;
        final shouldUpdateCamera = _updateCameraNext;
        _updateCameraNext = false;
        await _renderMarkers(updateCamera: shouldUpdateCamera);
      }
    } on Exception {
      _renderedMarkers = const [];
    } finally {
      _renderingMarkers = false;
    }
  }

  Future<void> _renderMarkers({required bool updateCamera}) async {
    final controller = _controller;
    if (controller == null || !_styleLoaded || _isDisposed || !mounted) return;

    final allMarkers = _computeDisplayMarkers();
    final displayMarkers =
        _hasInitializedCamera &&
            widget.enableClustering &&
            allMarkers.length > 20
        ? _markersInRegion(allMarkers, await controller.getVisibleRegion())
        : allMarkers;
    if (_isDisposed || !mounted) return;

    if (!_markersEqual(_renderedMarkers, displayMarkers)) {
      await controller.clearSymbols();
      await controller.clearCircles();
      if (_isDisposed || !mounted) return;
      final symbolOptions = <SymbolOptions>[];
      final symbolData = <Map<String, dynamic>>[];

      for (var i = 0; i < displayMarkers.length; i++) {
        final m = displayMarkers[i];
        final imageName =
            'cashflow-pin-v4-${m.id}-${m.count}-${m.photoPath ?? m.icon?.codePoint ?? 0}-${m.color?.toARGB32() ?? 0}';
        final bytes = await _buildMarkerBytes(m);
        if (_isDisposed || !mounted) return;

        await controller.addImage(imageName, bytes);
        if (_isDisposed || !mounted) return;

        symbolOptions.add(
          SymbolOptions(
            geometry: LatLng(m.latitude, m.longitude),
            iconImage: imageName,
            iconSize: 0.92,
            iconAnchor: 'bottom',
          ),
        );
        symbolData.add({'id': m.id});
      }

      await controller.setSymbolIconAllowOverlap(true);
      await controller.setSymbolIconIgnorePlacement(true);
      if (symbolOptions.isNotEmpty) {
        await controller.addSymbols(symbolOptions, symbolData);
      }
      if (_isDisposed || !mounted) return;
    }

    _renderedMarkers = displayMarkers;

    if (updateCamera && !_hasInitializedCamera) {
      _hasInitializedCamera = true;
      if (widget.focusUserCity) {
        await controller.animateCamera(
          CameraUpdate.newLatLngZoom(_initialCenter, widget.cityWideZoom),
        );
      } else if (widget.markers.length > 1) {
        final lats = widget.markers.map((m) => m.latitude);
        final lngs = widget.markers.map((m) => m.longitude);
        final bounds = LatLngBounds(
          southwest: LatLng(lats.reduce(math.min), lngs.reduce(math.min)),
          northeast: LatLng(lats.reduce(math.max), lngs.reduce(math.max)),
        );
        await controller.animateCamera(
          CameraUpdate.newLatLngBounds(
            bounds,
            left: 48,
            top: 64,
            right: 48,
            bottom: 48,
          ),
        );
      }
      unawaited(_notifyViewportChanged());
    }
  }

  Future<void> _notifyViewportChanged() async {
    final callback = widget.onViewportChanged;
    final controller = _controller;
    if (callback == null || controller == null || _isDisposed || !mounted) {
      return;
    }
    try {
      final region = await controller.getVisibleRegion();
      if (_isDisposed || !mounted) return;
      callback(
        CashFlowGeoBounds(
          south: region.southwest.latitude,
          north: region.northeast.latitude,
          west: region.southwest.longitude,
          east: region.northeast.longitude,
        ),
      );
    } catch (_) {
      // Map controller may not be ready yet during rapid teardown.
    }
  }

  List<CashFlowMapMarker> _markersInRegion(
    List<CashFlowMapMarker> markers,
    LatLngBounds bounds,
  ) {
    final south = bounds.southwest.latitude;
    final north = bounds.northeast.latitude;
    final latMargin = (north - south).abs() * 0.15;
    final west = bounds.southwest.longitude;
    final east = bounds.northeast.longitude;
    final span = east - west >= 360 ? 360.0 : (east - west) % 360;
    final lonMargin = span * 0.15;
    return markers
        .where(
          (marker) =>
              marker.latitude >= south - latMargin &&
              marker.latitude <= north + latMargin &&
              ((marker.longitude - west + lonMargin) % 360 <=
                  span + 2 * lonMargin),
        )
        .toList(growable: false);
  }

  bool _markersEqual(List<CashFlowMapMarker> a, List<CashFlowMapMarker> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id ||
          a[i].latitude != b[i].latitude ||
          a[i].longitude != b[i].longitude ||
          a[i].title != b[i].title ||
          a[i].count != b[i].count ||
          a[i].signedAmount != b[i].signedAmount ||
          a[i].snippet != b[i].snippet ||
          a[i].photoPath != b[i].photoPath ||
          a[i].color != b[i].color ||
          a[i].icon != b[i].icon) {
        return false;
      }
    }
    return true;
  }

  void _handleSymbolTap(Symbol symbol) {
    final id = symbol.data?['id'] as String?;
    if (id == null) return;
    for (final m in _renderedMarkers) {
      if (m.id == id) {
        m.onTap?.call();
        break;
      }
    }
  }

  void _handleCameraIdle() {
    if (_isDisposed || !mounted) return;
    unawaited(_notifyViewportChanged());
    if (!widget.enableClustering) return;
    final zoom = _controller?.cameraPosition?.zoom;
    if (zoom == null) return;
    _currentZoom = zoom;
    unawaited(_syncMarkersAndCamera(updateCamera: false));
  }

  @override
  void didUpdateWidget(covariant CashFlowMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.markers, widget.markers) ||
        oldWidget.enableClustering != widget.enableClustering ||
        oldWidget.clusterRadiusKm != widget.clusterRadiusKm ||
        oldWidget.clusterExpandZoom != widget.clusterExpandZoom) {
      _clusteredMarkers = null;
      unawaited(_syncMarkersAndCamera());
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _lifecycle?.dispose();
    _styleTimer?.cancel();
    _controller?.onSymbolTapped.remove(_handleSymbolTap);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = widget.borderRadius ?? BorderRadius.circular(AppRadius.lg);

    final mapStack = Stack(
      children: [
        Positioned.fill(
          child: _isWidgetTest
              ? _MapTestPlaceholder(markers: widget.markers)
              : MapLibreMap(
                  styleString: _basemapFailed
                      ? _blankStyleJson
                      : _libertyStyleUrl,
                  trackCameraPosition: true,
                  initialCameraPosition: CameraPosition(
                    target: _initialCenter,
                    zoom: _currentZoom,
                  ),
                  minMaxZoomPreference: const MinMaxZoomPreference(
                    3.0,
                    19.0,
                  ),
                  compassEnabled: false,
                  rotateGesturesEnabled: false,
                  tiltGesturesEnabled: false,
                  scrollGesturesEnabled: widget.interactive,
                  zoomGesturesEnabled: widget.interactive,
                  doubleClickZoomEnabled: widget.interactive,
                  myLocationEnabled: widget.focusUserCity,
                  attributionButtonPosition:
                      AttributionButtonPosition.bottomRight,
                  onMapCreated: (controller) {
                    if (_isDisposed || !mounted) return;
                    _controller = controller;
                    controller.onSymbolTapped.add(_handleSymbolTap);
                  },
                  onCameraIdle: _handleCameraIdle,
                  onStyleLoadedCallback: () {
                    if (_isDisposed || !mounted) return;
                    setState(() => _styleLoaded = true);
                    _styleTimer?.cancel();
                    _renderedMarkers = const [];
                    _syncMarkersAndCamera();
                  },
                ),
        ),
        // The native view is black until its first style arrives.
        if (!_isWidgetTest && !_styleLoaded)
          const Positioned.fill(child: _MapLoadingCover()),
        if (_basemapFailed)
          const Align(
            alignment: Alignment.bottomCenter,
            child: _BasemapNotice(),
          ),
        if (widget.overlayBadgeText != null)
          Positioned(
            left: AppSpacing.sm,
            right: AppSpacing.sm,
            top: AppSpacing.sm,
            child: Align(
              alignment: Alignment.topLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(alpha: 0.92),
                  borderRadius: AppRadius.chip,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.mapPin, size: 13, color: scheme.primary),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        widget.overlayBadgeText!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );

    return ClipRRect(
      borderRadius: radius,
      child: widget.height != null
          ? SizedBox(
              height: widget.height,
              width: double.infinity,
              child: mapStack,
            )
          : ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 120),
              child: SizedBox(width: double.infinity, child: mapStack),
            ),
    );
  }
}

class _MapTestPlaceholder extends StatelessWidget {
  const _MapTestPlaceholder({required this.markers});

  final List<CashFlowMapMarker> markers;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
      ),
      child: Center(
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: markers.isEmpty
              ? [Icon(LucideIcons.mapPin, size: 28, color: scheme.primary)]
              : markers
                    .map(
                      (m) => FittedBox(
                        fit: BoxFit.scaleDown,
                        child: ActionChip(
                          avatar: Icon(
                            m.icon ?? LucideIcons.mapPin,
                            size: 14,
                            color: m.color ?? scheme.primary,
                          ),
                          label: Text(
                            m.count > 1 ? '${m.title} (${m.count})' : m.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: m.onTap,
                        ),
                      ),
                    )
                    .toList(),
        ),
      ),
    );
  }
}

class _MapLoadingCover extends StatelessWidget {
  const _MapLoadingCover();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.softSurfaceFor(context),
      child: const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

class _BasemapNotice extends StatelessWidget {
  const _BasemapNotice();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Text(
          'Chưa tải được nền bản đồ. Kiểm tra mạng rồi mở lại.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
