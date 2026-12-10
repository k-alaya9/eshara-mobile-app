import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/state/view_status.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/brand_header.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../home/presentation/home_format.dart';
import '../../domain/entities/fleet_vehicle.dart';
import '../../domain/entities/vehicle_filter.dart';
import '../controllers/fleet_controller.dart';
import '../widgets/vehicle_filters_sheet.dart';
import '../widgets/vehicle_widgets.dart';

/// The search box and the chip of the vehicle list. The search applies 300 ms after the last key (M09), and only
/// from two characters.
class VehicleBrowseController extends GetxController {
  static const debounceTime = Duration(milliseconds: 300);
  static const minSearchLength = 2;

  final search = TextEditingController();
  final _typed = ''.obs;
  final query = ''.obs;

  /// The state chips and the filters sheet (S02) edit the same filter. It is kept while the tab lives, which is the
  /// session (S02 rule 2).
  final filter = VehicleFilter.none.obs;
  Worker? _debounce;

  @override
  void onInit() {
    super.onInit();
    _debounce = debounce<String>(_typed, (value) {
      final trimmed = value.trim();
      query.value = trimmed.length < minSearchLength ? '' : trimmed;
    }, time: debounceTime);
  }

  void onTyped(String value) => _typed.value = value;

  void clearSearch() {
    search.clear();
    _typed.value = '';
    query.value = '';
  }

  /// Opens S02 over the list; the count on its button is the number of rows the list would show.
  Future<void> openFilters(BuildContext context, FleetController fleet) async {
    final next = await showVehicleFiltersSheet(
      context,
      current: filter.value,
      groups: fleet.groupNames,
      branches: fleet.branchNames,
      countOf: (candidate) =>
          fleet.sorted(filter: candidate, query: query.value).length,
    );
    if (next != null) {
      filter.value = next;
    }
  }

  @override
  void onClose() {
    _debounce?.dispose();
    search.dispose();
    super.onClose();
  }
}

/// M09: the company's vehicles, the most urgent first, with search and state chips. Read-only; editing is on the web.
class VehiclesPage extends StatelessWidget {
  const VehiclesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fleet = Get.find<FleetController>();
    final browse = Get.find<VehicleBrowseController>();
    return Obx(() {
      final status = fleet.status.value;
      final filter = browse.filter.value;
      final counts = fleet.counts(within: filter);
      final list = fleet.sorted(filter: filter, query: browse.query.value);
      final now = fleet.now.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BrandHeader(
            title: l10n.vehiclesTitle,
            subtitle: fleet.vehicles.isEmpty
                ? null
                : l10n.vehiclesCount(fleet.vehicles.length),
            trailing: fleet.vehicles.isEmpty
                ? null
                : FiltersButton(
                    keyPrefix: 'vehicles.filters',
                    onBrand: true,
                    activeCount: filter.activeCount,
                    onPressed: () =>
                        unawaited(browse.openFilters(context, fleet)),
                  ),
            bottom: fleet.vehicles.isEmpty
                ? null
                : StatusChips(
                    counts: counts,
                    selected: filter.statuses,
                    onSelected: (state) =>
                        browse.filter.value = filter.withStatuses({?state}),
                    onBrand: true,
                  ),
            child: BrandSearchField(
              key: const Key('vehicles.search'),
              controller: browse.search,
              onChanged: browse.onTyped,
              hint: l10n.vehiclesSearchHint,
              showClear: browse.query.value.isNotEmpty,
              onClear: browse.clearSearch,
              clearTooltip: l10n.clearSearch,
            ),
          ),
          if (fleet.offline.value && fleet.lastSync.value != null)
            StatusStrip(
              text: l10n.offlineBanner(clockTime(fleet.lastSync.value!)),
            ),
          if (status == ViewStatus.refreshing)
            const LinearProgressIndicator(minHeight: 2),
          const SizedBox(height: AppSpacing.s3),
          Expanded(
            child: RefreshIndicator(
              onRefresh: fleet.load,
              child: switch (status) {
                ViewStatus.loading || ViewStatus.idle
                    when fleet.vehicles.isEmpty =>
                  const _ListSkeleton(),
                ViewStatus.error when fleet.vehicles.isEmpty => _Message(
                  icon: fleet.offline.value
                      ? Icons.wifi_off_rounded
                      : Icons.error_outline,
                  title: fleet.offline.value
                      ? l10n.splashOfflineTitle
                      : l10n.vehiclesLoadError,
                  action: l10n.retry,
                  onAction: fleet.load,
                ),
                ViewStatus.empty => _Message(
                  icon: Icons.directions_car_outlined,
                  title: l10n.vehiclesEmptyTitle,
                  body: l10n.vehiclesEmptyBody,
                ),
                _ when list.isEmpty => _Message(
                  icon: Icons.search_off,
                  title: l10n.vehiclesNoResults,
                  action: !filter.isEmpty
                      ? l10n.filtersClearAction
                      : browse.query.value.isEmpty
                      ? null
                      : l10n.clearSearch,
                  onAction: () async {
                    if (filter.isEmpty) {
                      browse.clearSearch();
                    } else {
                      browse.filter.value = VehicleFilter.none;
                    }
                  },
                ),
                _ => ListView.separated(
                  key: const Key('vehicles.list'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.s4,
                    0,
                    AppSpacing.s4,
                    AppSpacing.s6,
                  ),
                  itemCount: list.length + (fleet.truncated.value ? 1 : 0),
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.s3),
                  itemBuilder: (context, index) {
                    if (index == list.length) {
                      return Text(
                        l10n.vehiclesTruncated(fleet.vehicles.length),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textMuted),
                      );
                    }
                    return VehicleRow(vehicle: list[index], now: now);
                  },
                ),
              },
            ),
          ),
        ],
      );
    });
  }
}

/// One vehicle: state icon, «plate · name», driver and state, speed and how long ago it reported.
class VehicleRow extends StatelessWidget {
  const VehicleRow({super.key, required this.vehicle, required this.now});

  final FleetVehicle vehicle;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = vehicle.statusAt(now);
    final colors = liveStatusColors(status);
    final stolen = status == VehicleLiveStatus.stolen;
    final offline = status == VehicleLiveStatus.offline;
    final fix = vehicle.lastFixAt;
    final ago = fix == null ? l10n.noValue : agoShort(l10n, fix, now);
    return Material(
      key: Key('vehicle-${vehicle.id}'),
      color: stolen ? FeedbackColors.danger.tint : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r3xl),
        side: BorderSide(
          color: stolen ? FeedbackColors.danger.solid : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            Get.toNamed<void>(AppRoutes.vehicleDetails, arguments: vehicle.id),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: stolen ? colors.solid : colors.tint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  liveStatusIcon(status),
                  color: stolen ? Colors.white : colors.ink,
                ),
              ),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: vehicle.plate,
                            style: const TextStyle(fontFamily: AppFonts.mono),
                          ),
                          if (vehicle.displayName != vehicle.plate)
                            TextSpan(text: ' · ${vehicle.displayName}'),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: vehicle.driverName ?? l10n.unassignedDriver,
                          ),
                          const TextSpan(text: ' · '),
                          TextSpan(
                            text: liveStatusLabel(l10n, status),
                            style: TextStyle(
                              color: colors.ink == Colors.white
                                  ? colors.solid
                                  : colors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    speedText(l10n, vehicle, now),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    offline ? l10n.lastSeenAgo(ago) : ago,
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontWeight: offline ? FontWeight.w700 : FontWeight.w400,
                      fontSize: AppTextSize.tsm,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    this.body,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? body;
  final String? action;
  final Future<void> Function()? onAction;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: AppSpacing.s12),
        StateView(
          icon: icon,
          title: title,
          body: body,
          actions: [
            if (action != null && onAction != null)
              OutlinedButton(
                onPressed: () => unawaited(onAction!()),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(160, AppSizes.touchTarget),
                ),
                child: Text(action!),
              ),
          ],
        ),
      ],
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      key: const Key('vehicles.skeleton'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpacing.s4),
      itemCount: 8,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s3),
      itemBuilder: (_, _) =>
          const SkeletonBox(height: 80, radius: AppRadius.r3xl),
    );
  }
}
