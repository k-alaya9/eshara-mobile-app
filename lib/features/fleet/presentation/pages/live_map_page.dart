import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/location/location_service.dart';
import '../../../../core/map/map_view.dart';
import '../../../../core/realtime/realtime_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../home/presentation/home_format.dart';
import '../../domain/entities/fleet_vehicle.dart';
import '../../domain/entities/vehicle_filter.dart';
import '../../../offline_maps/presentation/offline_maps_page.dart';
import '../controllers/fleet_controller.dart';
import '../widgets/vehicle_filters_sheet.dart';
import '../widgets/vehicle_widgets.dart';

/// The map's own state: the camera, the filters (S02) and the search text, and the phone's position for «موقعي». The
/// vehicles are [FleetController]'s.
class LiveMapController extends GetxController {
  LiveMapController({FleetController? fleet, LocationService? location})
    : _injectedFleet = fleet,
      _injectedLocation = location;

  final FleetController? _injectedFleet;
  final LocationService? _injectedLocation;
  FleetController get fleet => _injectedFleet ?? Get.find<FleetController>();
  LocationService get _location =>
      _injectedLocation ?? Get.find<LocationService>();

  final map = MapController();

  /// The state chips and the filters sheet edit the same filter. It is kept while the tab lives, which is the
  /// session (S02 rule 2).
  final filter = VehicleFilter.none.obs;
  final search = TextEditingController();
  final query = ''.obs;

  /// The phone's position once «موقعي» found it; shown as a dot until the screen closes. Never sent anywhere.
  final myPosition = Rxn<LatLng>();
  final locating = false.obs;

  /// Why the last «موقعي» did not find a position (M08 `location-denied`); null when it did or nothing was asked.
  final locationIssue = Rxn<LocationOutcome>();

  bool _ready = false;
  bool _fitted = false;
  final List<Worker> _workers = [];

  @override
  void onInit() {
    super.onInit();
    _workers
      ..add(ever(fleet.vehicles, (_) => _onFleetChanged()))
      ..add(ever(fleet.followedId, (_) => _onFleetChanged()));
  }

  @override
  void onClose() {
    for (final worker in _workers) {
      worker.dispose();
    }
    search.dispose();
    map.dispose();
    super.onClose();
  }

  void onMapReady() {
    _ready = true;
    _onFleetChanged();
  }

  /// The vehicles on the map now: with a position, in the chosen state, matching the search.
  List<FleetVehicle> visible() => _matching(filter.value);

  List<FleetVehicle> _matching(VehicleFilter candidate) {
    final at = fleet.now.value;
    return [
      for (final vehicle in fleet.vehicles.values)
        if (vehicle.hasPosition &&
            candidate.matches(vehicle, at) &&
            vehicle.matches(query.value))
          vehicle,
    ];
  }

  /// Opens S02 over the map; the count on its button is the number of vehicles the map would show.
  Future<void> openFilters(BuildContext context) async {
    final next = await showVehicleFiltersSheet(
      context,
      current: filter.value,
      groups: fleet.groupNames,
      branches: fleet.branchNames,
      countOf: (candidate) => _matching(candidate).length,
    );
    if (next != null) {
      filter.value = next;
    }
  }

  /// «موقعي»: asks for the permission when needed, reads the phone's position once and centres the map on it (M08).
  /// A refused permission or a switched-off service is explained with a way to the phone's settings, not retried.
  Future<void> showMyLocation() async {
    if (locating.value) {
      return;
    }
    locating.value = true;
    try {
      final result = await _location.current();
      if (result.isFound) {
        final point = LatLng(result.latitude!, result.longitude!);
        myPosition.value = point;
        locationIssue.value = null;
        fleet.stopFollowing();
        _move(point, 15);
      } else {
        locationIssue.value = result.outcome;
      }
    } finally {
      locating.value = false;
    }
  }

  void dismissLocationIssue() => locationIssue.value = null;

  /// The action of the location message: the location settings when the service is off, else the app's settings.
  Future<void> openLocationSettings() {
    final issue = locationIssue.value;
    return issue == LocationOutcome.serviceOff
        ? _location.openLocationSettings()
        : _location.openAppSettings();
  }

  void onSearchChanged(String text) => query.value = text.trim();

  /// Enter in the search box: the first match is selected and centred.
  void onSearchSubmitted(String _) {
    final first = visible().firstOrNull;
    if (first != null) {
      selectVehicle(first.id, centre: true);
    }
  }

  void selectVehicle(String id, {bool centre = false}) {
    fleet.select(id);
    final vehicle = fleet.vehicle(id);
    if (centre && vehicle != null && vehicle.hasPosition) {
      _move(LatLng(vehicle.latitude!, vehicle.longitude!), 15);
    }
  }

  void closeCard() {
    fleet.select(null);
    fleet.stopFollowing();
  }

  void follow(String id) {
    fleet.follow(id);
    _onFleetChanged();
  }

  /// The user moved the map: following stops until they press «تتبّع» again (M08).
  void onUserMove() => fleet.stopFollowing();

  /// Frames every vehicle with a position.
  void showAll() {
    fleet.stopFollowing();
    _fitted = false;
    _fit();
  }

  void _onFleetChanged() {
    if (!_ready) {
      return;
    }
    final followed = fleet.followedId.value;
    final vehicle = followed == null ? null : fleet.vehicle(followed);
    if (vehicle != null && vehicle.hasPosition) {
      _move(LatLng(vehicle.latitude!, vehicle.longitude!), null);
      return;
    }
    if (!_fitted) {
      _fit();
    }
  }

  void _fit() {
    final points = [
      for (final vehicle in fleet.vehicles.values)
        if (vehicle.hasPosition) LatLng(vehicle.latitude!, vehicle.longitude!),
    ];
    if (!_ready || points.isEmpty) {
      return;
    }
    _fitted = true;
    if (points.length == 1) {
      _move(points.single, 14);
      return;
    }
    try {
      map.fitCamera(
        CameraFit.coordinates(
          coordinates: points,
          padding: const EdgeInsets.fromLTRB(48, 180, 48, 260),
          maxZoom: 15,
        ),
      );
    } on Object {
      // The map is not laid out yet; the next fleet update fits it.
      _fitted = false;
    }
  }

  void _move(LatLng point, double? zoom) {
    try {
      map.move(point, zoom ?? map.camera.zoom);
    } on Object {
      // Not laid out yet.
    }
  }
}

/// M08: every vehicle of the company on the map, in its state's colour, grouped when close; chips by state and the
/// filters sheet (S02); a card for the selected vehicle with details and follow. «موقعي» centres the map on the phone's
/// position, and «عرض كل المركبات» frames the fleet.
class LiveMapPage extends GetView<LiveMapController> {
  const LiveMapPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fleet = controller.fleet;
    return Stack(
      children: [
        Positioned.fill(
          child: Obx(() {
            final now = fleet.now.value;
            final selected = fleet.selectedId.value;
            final pins = [
              for (final vehicle in controller.visible())
                MapPin(
                  id: vehicle.id,
                  point: LatLng(vehicle.latitude!, vehicle.longitude!),
                  size: vehicle.id == selected ? 56 : 46,
                  clusterable:
                      vehicle.statusAt(now) != VehicleLiveStatus.stolen &&
                      vehicle.id != selected,
                  child: VehicleMarker(
                    key: Key('marker-${vehicle.id}'),
                    status: vehicle.statusAt(now),
                    heading: vehicle.heading,
                    selected: vehicle.id == selected,
                    onTap: () => controller.selectVehicle(vehicle.id),
                  ),
                ),
            ];
            return MapView(
              controller: controller.map,
              initialCenter: const LatLng(
                AppConfig.mapDefaultLatitude,
                AppConfig.mapDefaultLongitude,
              ),
              initialZoom: 11,
              onReady: controller.onMapReady,
              onUserMove: controller.onUserMove,
              onTap: controller.closeCard,
              layers: [
                ClusteredPinLayer(pins: pins),
                if (controller.myPosition.value case final mine?)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: mine,
                        width: 28,
                        height: 28,
                        child: Semantics(
                          label: l10n.mapYouAreHere,
                          child: const _MyPositionDot(
                            key: Key('map.myPosition'),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            );
          }),
        ),
        SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Obx(
                () => fleet.offline.value && fleet.lastSync.value != null
                    ? StatusStrip(
                        text: l10n.offlineBanner(
                          clockTime(fleet.lastSync.value!),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const OfflineMapPrompt(),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.s4,
                  AppSpacing.s3,
                  AppSpacing.s4,
                  AppSpacing.s2,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Material(
                        elevation: 2,
                        borderRadius: BorderRadius.circular(AppRadius.r3xl),
                        child: TextField(
                          key: const Key('map.search'),
                          controller: controller.search,
                          onChanged: controller.onSearchChanged,
                          onSubmitted: controller.onSearchSubmitted,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: l10n.mapSearchHint,
                            prefixIcon: const Icon(Icons.search),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.r3xl,
                              ),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.r3xl,
                              ),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s2),
                    Obx(
                      () => FiltersButton(
                        keyPrefix: 'map.filters',
                        activeCount: controller.filter.value.activeCount,
                        onPressed: () =>
                            unawaited(controller.openFilters(context)),
                      ),
                    ),
                  ],
                ),
              ),
              Obx(() {
                final filter = controller.filter.value;
                return StatusChips(
                  floating: true,
                  counts: fleet.counts(within: filter),
                  selected: filter.statuses,
                  onSelected: (state) =>
                      controller.filter.value = filter.withStatuses({?state}),
                );
              }),
              const SizedBox(height: AppSpacing.s2),
              Obx(() {
                final connection = fleet.connection.value;
                final lost =
                    !fleet.offline.value &&
                    (connection == RealtimeState.reconnecting ||
                        connection == RealtimeState.offline);
                final empty =
                    fleet.vehicles.isNotEmpty && controller.visible().isEmpty;
                return Column(
                  children: [
                    if (lost)
                      _Pill(
                        key: const Key('map.reconnecting'),
                        text: l10n.mapReconnecting,
                        colors: FeedbackColors.warning,
                      ),
                    if (empty)
                      _Pill(
                        text: controller.filter.value.isEmpty
                            ? l10n.mapNoPositions
                            : l10n.mapFilterEmpty,
                        colors: FeedbackColors.neutral,
                      ),
                  ],
                );
              }),
              Obx(() {
                final issue = controller.locationIssue.value;
                if (issue == null) {
                  return const SizedBox.shrink();
                }
                return _LocationIssue(
                  key: const Key('map.locationIssue'),
                  text: switch (issue) {
                    LocationOutcome.serviceOff => l10n.locationServiceOff,
                    LocationOutcome.failed => l10n.locationFixFailed,
                    _ => l10n.locationDenied,
                  },
                  // A failed read has nothing to fix in the settings: only a retry, which is the button again.
                  onSettings: issue == LocationOutcome.failed
                      ? null
                      : () => unawaited(controller.openLocationSettings()),
                  onClose: controller.dismissLocationIssue,
                );
              }),
              const Spacer(),
              Padding(
                padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Material(
                        color: AppColors.surface,
                        elevation: 2,
                        borderRadius: BorderRadius.circular(AppRadius.r2xl),
                        child: Obx(
                          () => IconButton(
                            key: const Key('map.myLocation'),
                            tooltip: l10n.mapMyLocation,
                            icon: controller.locating.value
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : Icon(
                                    Icons.my_location,
                                    color: AppColors.primary,
                                  ),
                            onPressed: () =>
                                unawaited(controller.showMyLocation()),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      Material(
                        color: AppColors.surface,
                        elevation: 2,
                        borderRadius: BorderRadius.circular(AppRadius.r2xl),
                        child: IconButton(
                          key: const Key('map.showAll'),
                          tooltip: l10n.mapShowAll,
                          icon: Icon(
                            Icons.zoom_out_map,
                            color: AppColors.primary,
                          ),
                          onPressed: controller.showAll,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Obx(() {
                final id = fleet.selectedId.value;
                final vehicle = id == null ? null : fleet.vehicle(id);
                if (vehicle == null) {
                  return const SizedBox.shrink();
                }
                return _VehicleCard(
                  vehicle: vehicle,
                  now: fleet.now.value,
                  following: fleet.followedId.value == vehicle.id,
                  onFollow: () => controller.follow(vehicle.id),
                  onClose: controller.closeCard,
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

/// The phone's position on the map: a blue dot with a white ring.
class _MyPositionDot extends StatelessWidget {
  const _MyPositionDot({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A73E8),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 6)],
      ),
    );
  }
}

/// «موقعي» did not find a position: what happened, a way to the phone's settings when that helps, and close.
class _LocationIssue extends StatelessWidget {
  const _LocationIssue({
    super.key,
    required this.text,
    required this.onSettings,
    required this.onClose,
  });

  final String text;
  final VoidCallback? onSettings;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.s4,
          AppSpacing.s1,
          AppSpacing.s4,
          0,
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.s4,
          AppSpacing.s2,
          AppSpacing.s1,
          AppSpacing.s2,
        ),
        decoration: BoxDecoration(
          color: FeedbackColors.warning.tint,
          borderRadius: BorderRadius.circular(AppRadius.r2xl),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6)],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text,
                    style: TextStyle(
                      color: FeedbackColors.warning.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (onSettings != null)
                    TextButton(
                      key: const Key('map.locationSettings'),
                      onPressed: onSettings,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, AppSizes.touchTarget),
                        foregroundColor: FeedbackColors.warning.ink,
                      ),
                      child: Text(
                        l10n.locationOpenSettings,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: l10n.closeCard,
              icon: Icon(
                Icons.close,
                size: 20,
                color: FeedbackColors.warning.ink,
              ),
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({super.key, required this.text, required this.colors});

  final String text;
  final StatusColor colors;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsetsDirectional.only(top: AppSpacing.s1),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.s4,
          vertical: AppSpacing.s2,
        ),
        decoration: BoxDecoration(
          color: colors.tint,
          borderRadius: BorderRadius.circular(AppRadius.rfull),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6)],
        ),
        child: Text(
          text,
          style: TextStyle(color: colors.ink, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// The bottom card of the selected vehicle (M08): plate · name, driver, state, speed, ignition, last update counting
/// every second, details and follow.
class _VehicleCard extends StatelessWidget {
  const _VehicleCard({
    required this.vehicle,
    required this.now,
    required this.following,
    required this.onFollow,
    required this.onClose,
  });

  final FleetVehicle vehicle;
  final DateTime now;
  final bool following;
  final VoidCallback onFollow;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = vehicle.statusAt(now);
    final offline = status == VehicleLiveStatus.offline;
    final fix = vehicle.lastFixAt;
    final colors = liveStatusColors(status);
    return Container(
      key: const Key('map.card'),
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.s4,
        AppSpacing.s3,
        AppSpacing.s4,
        AppSpacing.s4,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.rsheet),
        ),
        boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 12)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.tint == colors.solid
                      ? FeedbackColors.danger.tint
                      : colors.tint,
                  borderRadius: BorderRadius.circular(AppRadius.r2xl),
                ),
                child: Icon(liveStatusIcon(status), color: colors.solid),
              ),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.displayName == vehicle.plate
                          ? vehicle.plate
                          : '${vehicle.plate} · ${vehicle.displayName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: AppTextSize.tlg,
                      ),
                    ),
                    Text(
                      vehicle.driverName ?? l10n.unassignedDriver,
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              VehicleStatusBadge(status: status),
              IconButton(
                tooltip: l10n.closeCard,
                icon: const Icon(Icons.close, size: 20),
                onPressed: onClose,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s3),
          Row(
            children: [
              Expanded(
                child: MetricTile(
                  label: l10n.speedLabel,
                  value: speedText(l10n, vehicle, now),
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: MetricTile(
                  label: l10n.ignitionLabel,
                  value: offline || vehicle.ignition == null
                      ? l10n.noValue
                      : vehicle.ignition!
                      ? l10n.ignitionOn
                      : l10n.ignitionOff,
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: MetricTile(
                  label: l10n.lastUpdateLabel,
                  value: fix == null
                      ? l10n.noValue
                      : offline
                      ? l10n.lastSeenAgo(agoShort(l10n, fix, now))
                      : agoShort(l10n, fix, now),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s3),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  key: const Key('map.details'),
                  label: l10n.detailsButton,
                  onPressed: () => Get.toNamed<void>(
                    AppRoutes.vehicleDetails,
                    arguments: vehicle.id,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('map.follow'),
                  onPressed: onFollow,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    backgroundColor: following ? AppColors.primaryTint : null,
                  ),
                  icon: const Icon(Icons.my_location),
                  label: Text(l10n.followButton),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
