import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/brand_header.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/fleet_vehicle.dart';
import '../../domain/entities/vehicle_filter.dart';
import 'vehicle_widgets.dart';

/// S02: the filters sheet of the map and the vehicle list. Returns the filter to apply, or null when the user closes
/// the sheet without applying (drag down, tap outside).
///
/// - States: several can be chosen («or»); none chosen means all. Group and branch: one of the company's, or all.
/// - The button counts the vehicles the filters would show, from the vehicles already loaded, so it updates at once
///   and also works offline (S02 states `counting` and `offline`). With none it reads «ما في مركبات» and is disabled.
/// - «مسح الكل» resets the fields without closing.
Future<VehicleFilter?> showVehicleFiltersSheet(
  BuildContext context, {
  required VehicleFilter current,
  required List<String> groups,
  required List<String> branches,
  required int Function(VehicleFilter filter) countOf,
}) {
  return showModalBottomSheet<VehicleFilter>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _FiltersSheet(
      current: current,
      groups: groups,
      branches: branches,
      countOf: countOf,
    ),
  );
}

class _FiltersSheet extends StatefulWidget {
  const _FiltersSheet({
    required this.current,
    required this.groups,
    required this.branches,
    required this.countOf,
  });

  final VehicleFilter current;
  final List<String> groups;
  final List<String> branches;
  final int Function(VehicleFilter filter) countOf;

  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<_FiltersSheet> {
  late VehicleFilter _filter = widget.current;

  void _toggle(VehicleLiveStatus state) {
    final next = {..._filter.statuses};
    if (!next.remove(state)) {
      next.add(state);
    }
    setState(() => _filter = _filter.withStatuses(next));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = widget.countOf(_filter);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSizes.pagePadding,
          0,
          AppSizes.pagePadding,
          AppSizes.pagePadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.filtersTitle,
              style: const TextStyle(
                fontSize: AppTextSize.txl,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            _Section(
              title: l10n.filtersStatus,
              children: [
                for (final state in StatusChips.states)
                  _Pill(
                    key: Key('filters.status.${state.name}'),
                    label: liveStatusLabel(l10n, state),
                    selected: _filter.statuses.contains(state),
                    onTap: () => _toggle(state),
                  ),
              ],
            ),
            if (widget.groups.isNotEmpty)
              _Section(
                title: l10n.filtersGroup,
                children: [
                  _Pill(
                    key: const Key('filters.group.all'),
                    label: l10n.statusAll,
                    selected: _filter.group == null,
                    onTap: () =>
                        setState(() => _filter = _filter.withGroup(null)),
                  ),
                  for (final name in widget.groups)
                    _Pill(
                      key: Key('filters.group.$name'),
                      label: name,
                      selected: _filter.group == name,
                      onTap: () =>
                          setState(() => _filter = _filter.withGroup(name)),
                    ),
                ],
              ),
            if (widget.branches.isNotEmpty)
              _Section(
                title: l10n.filtersBranch,
                children: [
                  _Pill(
                    key: const Key('filters.branch.all'),
                    label: l10n.statusAll,
                    selected: _filter.branch == null,
                    onTap: () =>
                        setState(() => _filter = _filter.withBranch(null)),
                  ),
                  for (final name in widget.branches)
                    _Pill(
                      key: Key('filters.branch.$name'),
                      label: name,
                      selected: _filter.branch == name,
                      onTap: () =>
                          setState(() => _filter = _filter.withBranch(name)),
                    ),
                ],
              ),
            const SizedBox(height: AppSpacing.s2),
            PrimaryButton(
              key: const Key('filters.apply'),
              label: count == 0
                  ? l10n.vehiclesNoResults
                  : l10n.filtersShow(count),
              onPressed: count == 0
                  ? null
                  : () => Navigator.of(context).pop(_filter),
            ),
            const SizedBox(height: AppSpacing.s1),
            TextButton(
              key: const Key('filters.clear'),
              onPressed: _filter.isEmpty
                  ? null
                  : () => setState(() => _filter = VehicleFilter.none),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSizes.touchTarget),
                foregroundColor: AppColors.text,
              ),
              child: Text(
                l10n.filtersClear,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.s2),
          Wrap(
            spacing: AppSpacing.s2,
            runSpacing: AppSpacing.s2,
            children: children,
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.rfull),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.s4,
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.rfull),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          // widthFactor: the pill is as wide as its label, so several sit on one line (a plain `alignment` would
          // stretch each to the full width).
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.primary : AppColors.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The filters button of a screen with the number of active filters as a badge (S02). [keyPrefix] names its keys
/// (`<prefix>.open`, `<prefix>.badge`) because the map and the list are both built inside the shell. [onBrand]: the
/// pill of a brand header; otherwise a floating round button over the map.
class FiltersButton extends StatelessWidget {
  const FiltersButton({
    super.key,
    required this.keyPrefix,
    required this.activeCount,
    required this.onPressed,
    this.onBrand = false,
  });

  final String keyPrefix;
  final int activeCount;
  final VoidCallback onPressed;
  final bool onBrand;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final badge = Text('$activeCount', key: Key('$keyPrefix.badge'));
    if (onBrand) {
      return Badge(
        isLabelVisible: activeCount > 0,
        label: badge,
        child: BrandHeaderAction(
          key: Key('$keyPrefix.open'),
          icon: Icons.tune_rounded,
          label: l10n.filtersTitle,
          onPressed: onPressed,
        ),
      );
    }
    return Material(
      color: AppColors.surface,
      elevation: 2,
      borderRadius: BorderRadius.circular(AppRadius.r2xl),
      child: IconButton(
        key: Key('$keyPrefix.open'),
        tooltip: l10n.filtersTitle,
        onPressed: onPressed,
        icon: Badge(
          isLabelVisible: activeCount > 0,
          label: badge,
          child: Icon(Icons.tune_rounded, color: AppColors.primary),
        ),
      ),
    );
  }
}
