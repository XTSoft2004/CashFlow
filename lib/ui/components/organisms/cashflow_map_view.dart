import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';

/// Immutable marker descriptor for [CashFlowMapView].
@immutable
class CashFlowMapMarker {
  const CashFlowMapMarker({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.title,
    this.count = 1,
    this.snippet,
    this.onTap,
  });

  final String id;
  final double latitude;
  final double longitude;
  final String title;
  final int count;
  final String? snippet;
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
  });

  final List<CashFlowMapMarker> markers;
  final double height;
  final bool interactive;
  final BorderRadius? borderRadius;
  final String? overlayBadgeText;

  @override
  State<CashFlowMapView> createState() => _CashFlowMapViewState();
}

class _CashFlowMapViewState extends State<CashFlowMapView> {
  static const _libertyStyleUrl =
      'https://tiles.openfreemap.org/styles/liberty';

  MapLibreMapController? _controller;
  bool _styleLoaded = false;

  bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  LatLng get _initialCenter {
    if (widget.markers.isEmpty) {
      return const LatLng(10.7769, 106.7009);
    }
    return LatLng(
      widget.markers.first.latitude,
      widget.markers.first.longitude,
    );
  }

  Future<void> _syncMarkersAndCamera() async {
    final controller = _controller;
    if (controller == null || !_styleLoaded) return;

    await controller.clearCircles();
    if (widget.markers.isNotEmpty) {
      final haloOptions = widget.markers
          .map(
            (m) => CircleOptions(
              geometry: LatLng(m.latitude, m.longitude),
              circleRadius: 16,
              circleColor: '#059669',
              circleOpacity: 0.22,
            ),
          )
          .toList();
      await controller.addCircles(haloOptions);

      final dotOptions = widget.markers
          .map(
            (m) => CircleOptions(
              geometry: LatLng(m.latitude, m.longitude),
              circleRadius: 8.5,
              circleColor: '#059669',
              circleStrokeWidth: 2.5,
              circleStrokeColor: '#FFFFFF',
            ),
          )
          .toList();
      final dotData = widget.markers.map((m) => {'id': m.id}).toList();
      await controller.addCircles(dotOptions, dotData);
    }

    if (widget.markers.length > 1) {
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
  }

  void _handleCircleTap(Circle circle) {
    final id = circle.data?['id'] as String?;
    if (id == null) return;
    for (final m in widget.markers) {
      if (m.id == id) {
        m.onTap?.call();
        break;
      }
    }
  }

  @override
  void didUpdateWidget(covariant CashFlowMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.markers != widget.markers) {
      _syncMarkersAndCamera();
    }
  }

  @override
  void dispose() {
    _controller?.onCircleTapped.remove(_handleCircleTap);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = widget.borderRadius ?? BorderRadius.circular(AppRadius.lg);

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(
              child: _isWidgetTest
                  ? _MapTestPlaceholder(markers: widget.markers)
                  : MapLibreMap(
                      styleString: _libertyStyleUrl,
                      initialCameraPosition: CameraPosition(
                        target: _initialCenter,
                        zoom: widget.markers.length <= 1 ? 16.5 : 12.5,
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
                      myLocationEnabled: false,
                      attributionButtonPosition:
                          AttributionButtonPosition.bottomRight,
                      onMapCreated: (controller) {
                        _controller = controller;
                        controller.onCircleTapped.add(_handleCircleTap);
                      },
                      onStyleLoadedCallback: () {
                        _styleLoaded = true;
                        _syncMarkersAndCamera();
                      },
                    ),
            ),
            if (widget.overlayBadgeText != null)
              Positioned(
                left: AppSpacing.sm,
                top: AppSpacing.sm,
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
                      Icon(
                        Icons.map_rounded,
                        size: 13,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.overlayBadgeText!,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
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
    return Container(
      color: scheme.surfaceContainer,
      alignment: Alignment.center,
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        alignment: WrapAlignment.center,
        children: markers
            .map(
              (m) => ActionChip(
                avatar: Icon(
                  Icons.location_on_rounded,
                  size: 16,
                  color: scheme.primary,
                ),
                label: Text(m.title),
                onPressed: m.onTap,
              ),
            )
            .toList(),
      ),
    );
  }
}
