import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

import '../../features/offline_maps/presentation/offline_map_controller.dart';
import '../theme/app_tokens.dart';

/// The one place the map package is used (handoff: `flutter_map` behind `MapView`), so the provider can change
/// without touching the screens. The base map is the offline map downloaded from `map-service` when one is installed
/// (read from the phone, no network). With no offline map, the OpenStreetMap raster tiles are loaded online instead.
class MapView extends StatelessWidget {
  const MapView({
    super.key,
    required this.initialCenter,
    this.initialZoom = 12,
    this.controller,
    this.layers = const [],
    this.onTap,
    this.onUserMove,
    this.onReady,
    this.interactive = true,
  });

  /// The base map (offline or online OpenStreetMap) and its credit. Widget tests switch them off: no map file is
  /// opened and no tile is fetched in a test.
  static bool showTiles = true;

  final LatLng initialCenter;
  final double initialZoom;
  final MapController? controller;
  final List<Widget> layers;
  final VoidCallback? onTap;

  /// The user dragged or zoomed the map (not a programmatic move).
  final VoidCallback? onUserMove;

  /// The map is laid out; [controller] may move it from now on.
  final VoidCallback? onReady;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: initialCenter,
        initialZoom: initialZoom,
        minZoom: 3,
        maxZoom: 18,
        backgroundColor: AppColors.surfaceMuted,
        onMapReady: onReady,
        onTap: onTap == null ? null : (_, _) => onTap!(),
        onPositionChanged: (_, hasGesture) {
          if (hasGesture) {
            onUserMove?.call();
          }
        },
        interactionOptions: InteractionOptions(
          flags: interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
      ),
      children: [
        if (showTiles) const _BaseLayer(),
        ...layers,
        if (showTiles) const _BaseAttribution(),
      ],
    );
  }
}

/// The online fallback base map: OpenStreetMap's standard raster tiles (tile usage policy: real User-Agent, max
/// native zoom 19, credit shown).
const _osmUrlTemplate = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const _osmUserAgentPackage = 'com.pro.eshara';
const _osmAttribution = '© OpenStreetMap contributors';

/// The streets under the vehicles. When an offline map is installed it is drawn from the phone (maps guide
/// 2026-11-17), with no network. With no offline map (or no offline-maps controller), the OpenStreetMap tiles are
/// loaded online; with no connection either, the background stays plain and the vehicles are still drawn.
class _BaseLayer extends StatelessWidget {
  const _BaseLayer();

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<OfflineMapController>()) {
      return _darkened(const _OnlineBaseLayer());
    }
    final maps = Get.find<OfflineMapController>();
    return Obx(() {
      final base = maps.base.value;
      if (base == null) {
        return _darkened(const _OnlineBaseLayer());
      }
      final layer = VectorTileLayer(
        key: ValueKey(base),
        theme: base.theme,
        tileProviders: base.providers,
        sprites: base.sprites,
        // Tiles are read from the phone: no file cache is needed on top.
        fileCacheMaximumSizeInBytes: 0,
      );
      return _darkened(layer);
    });
  }

  /// Dark mode: the light map is inverted and hue-rotated, so it does not glare.
  static Widget _darkened(Widget layer) => AppColors.dark
      ? ColorFiltered(colorFilter: _darkMatrix, child: layer)
      : layer;

  static const _darkMatrix = ColorFilter.matrix(<double>[
    0.574, -1.43, -0.144, 0, 255, //
    -0.426, -0.43, -0.144, 0, 255, //
    -0.426, -1.43, 0.856, 0, 255, //
    0, 0, 0, 1, 0, //
  ]);
}

/// The online OpenStreetMap raster tiles, used when no offline map is installed.
class _OnlineBaseLayer extends StatelessWidget {
  const _OnlineBaseLayer();

  @override
  Widget build(BuildContext context) {
    return TileLayer(
      urlTemplate: _osmUrlTemplate,
      userAgentPackageName: _osmUserAgentPackage,
      maxNativeZoom: 19,
    );
  }
}

/// The OpenStreetMap credit of the base map in use (installed or online), always on the map (its licence requires
/// it).
class _BaseAttribution extends StatelessWidget {
  const _BaseAttribution();

  static const _online = SimpleAttributionWidget(source: Text(_osmAttribution));

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<OfflineMapController>()) {
      return _online;
    }
    final maps = Get.find<OfflineMapController>();
    return Obx(() {
      final base = maps.base.value;
      if (base == null) {
        return _online;
      }
      return SimpleAttributionWidget(source: Text(base.attribution));
    });
  }
}

/// A point on the map with its screen marker. [clusterable] markers close to each other at the current zoom are
/// drawn as one circle with their count.
class MapPin {
  const MapPin({
    required this.id,
    required this.point,
    required this.child,
    this.size = 44,
    this.clusterable = true,
  });

  final String id;
  final LatLng point;
  final Widget child;
  final double size;
  final bool clusterable;
}

/// Draws [pins], grouping clusterable ones that fall in the same [cellSize] screen cell at the current zoom. A tap on
/// a group zooms in on it. Pins that are not clusterable (a stolen vehicle, M08 rule 3) are drawn last, on top.
class ClusteredPinLayer extends StatelessWidget {
  const ClusteredPinLayer({
    super.key,
    required this.pins,
    this.cellSize = 56,
    this.disableClusteringAtZoom = 15,
  });

  final List<MapPin> pins;
  final double cellSize;
  final double disableClusteringAtZoom;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final markers = <Marker>[];
    final groups = <(int, int), List<MapPin>>{};
    final single = <MapPin>[];
    final onTop = <MapPin>[];
    final clustering = camera.zoom < disableClusteringAtZoom;
    for (final pin in pins) {
      if (!pin.clusterable) {
        onTop.add(pin);
      } else if (!clustering) {
        single.add(pin);
      } else {
        final offset = camera.getOffsetFromOrigin(pin.point);
        final cell = (
          (offset.dx / cellSize).floor(),
          (offset.dy / cellSize).floor(),
        );
        (groups[cell] ??= []).add(pin);
      }
    }
    for (final group in groups.values) {
      if (group.length == 1) {
        single.add(group.single);
        continue;
      }
      final lat =
          group.map((p) => p.point.latitude).reduce((a, b) => a + b) /
          group.length;
      final lon =
          group.map((p) => p.point.longitude).reduce((a, b) => a + b) /
          group.length;
      final centre = LatLng(lat, lon);
      markers.add(
        Marker(
          point: centre,
          width: 52,
          height: 52,
          child: _Cluster(
            count: group.length,
            onTap: () =>
                MapController.maybeOf(context)
                    ?.move(centre, (camera.zoom + 2).clamp(3, 18).toDouble()),
          ),
        ),
      );
    }
    for (final pin in [...single, ...onTop]) {
      markers.add(
        Marker(
          key: ValueKey('pin-${pin.id}'),
          point: pin.point,
          width: pin.size,
          height: pin.size,
          child: pin.child,
        ),
      );
    }
    return MarkerLayer(markers: markers);
  }
}

class _Cluster extends StatelessWidget {
  const _Cluster({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primaryTint, width: 5),
        ),
        alignment: Alignment.center,
        child: Text(
          '$count',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: AppTextSize.tlg,
          ),
        ),
      ),
    );
  }
}
