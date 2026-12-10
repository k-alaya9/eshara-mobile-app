import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../app/app_routes.dart';
import '../../../core/state/view_status.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../home/presentation/home_format.dart';
import '../domain/offline_map.dart';
import 'offline_map_controller.dart';

/// Offline maps: the published countries, what is on the phone, the running download and «Wi-Fi only». Opened from
/// settings and from the map's «no map» strip.
class OfflineMapsPage extends StatefulWidget {
  const OfflineMapsPage({super.key});

  @override
  State<OfflineMapsPage> createState() => _OfflineMapsPageState();
}

class _OfflineMapsPageState extends State<OfflineMapsPage> {
  OfflineMapController get _maps => Get.find<OfflineMapController>();

  @override
  void initState() {
    super.initState();
    unawaited(_maps.loadCountries());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.offlineMapsTitle)),
      body: RefreshIndicator(
        onRefresh: _maps.loadCountries,
        child: Obx(() {
          final status = _maps.countriesStatus.value;
          final installed = _maps.index.value.countries;
          // Published countries first, then maps on the phone the server no longer lists.
          final rows = <_Row>[
            for (final c in _maps.countries)
              _Row(
                code: c.code,
                name: c.name(language),
                sizeBytes: c.sizeBytes,
                installed: installed[c.code],
                published: c,
              ),
            for (final m in installed.values)
              if (!_maps.countries.any((c) => c.code == m.code))
                _Row(
                  code: m.code,
                  name: m.name(language),
                  sizeBytes: m.sizeBytes,
                  installed: m,
                ),
          ];
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
            children: [
              Text(
                l10n.offlineMapsIntro,
                style: TextStyle(color: AppColors.textSecondary, height: 1.5),
              ),
              const SizedBox(height: AppSpacing.s4),
              _card(
                SwitchListTile(
                  key: const Key('maps.wifiOnly'),
                  value: _maps.index.value.wifiOnly,
                  onChanged: (v) => unawaited(_maps.setWifiOnly(v)),
                  title: Text(l10n.offlineMapsWifiOnly),
                  subtitle: Text(l10n.offlineMapsWifiOnlyNote),
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              if (_maps.forbidden.value)
                InlineMessage(text: l10n.offlineMapsForbidden)
              else if (status == ViewStatus.error && rows.isEmpty)
                StateView(
                  icon: Icons.map_outlined,
                  title: l10n.offlineMapsLoadFailed,
                  body: _maps.countriesFailure.value?.requestId,
                  actions: [
                    OutlinedButton(
                      onPressed: () => unawaited(_maps.loadCountries()),
                      child: Text(l10n.retry),
                    ),
                  ],
                )
              else if (status == ViewStatus.loading && rows.isEmpty)
                for (var i = 0; i < 2; i++) ...[
                  const SkeletonBox(height: 88),
                  const SizedBox(height: AppSpacing.s3),
                ]
              else if (rows.isEmpty)
                StateView(
                  icon: Icons.map_outlined,
                  title: l10n.offlineMapsEmpty,
                )
              else ...[
                if (status == ViewStatus.error)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      bottom: AppSpacing.s3,
                    ),
                    child: InlineMessage(
                      text: l10n.offlineMapsLoadFailed,
                      tone: MessageTone.info,
                    ),
                  ),
                for (final row in rows) ...[
                  _card(_CountryTile(row: row, onStart: _start)),
                  const SizedBox(height: AppSpacing.s3),
                ],
              ],
            ],
          );
        }),
      ),
    );
  }

  Widget _card(Widget child) => Material(
    color: AppColors.surface,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.r3xl),
      side: BorderSide(color: AppColors.border),
    ),
    child: child,
  );

  /// Asks before a big download (size, Wi-Fi), then starts it.
  Future<void> _start(_Row row) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final size = formatMapSize(l10n, row.sizeBytes);
    final resuming = _maps.paused.containsKey(row.code);
    if (!resuming) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.offlineMapsConfirmTitle(row.name)),
          content: Text(l10n.offlineMapsConfirmBody(size)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('maps.confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.offlineMapsDownload),
            ),
          ],
        ),
      );
      if (ok != true) {
        return;
      }
    }
    var result = await _maps.download(row.code);
    if (result == MapStartResult.needsWifi && mounted) {
      final useData = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(l10n.offlineMapsNeedsWifi),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('maps.useData'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.offlineMapsUseData),
            ),
          ],
        ),
      );
      if (useData != true) {
        return;
      }
      result = await _maps.download(row.code, overrideWifi: true);
    }
    final message = switch (result) {
      MapStartResult.offline => l10n.offlineMapsOffline,
      MapStartResult.busy => l10n.offlineMapsBusy,
      _ => null,
    };
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }
}

class _Row {
  const _Row({
    required this.code,
    required this.name,
    required this.sizeBytes,
    this.installed,
    this.published,
  });

  final String code;
  final String name;
  final int sizeBytes;
  final InstalledMap? installed;
  final MapCountry? published;
}

class _CountryTile extends StatelessWidget {
  const _CountryTile({required this.row, required this.onStart});

  final _Row row;
  final Future<void> Function(_Row row) onStart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final maps = Get.find<OfflineMapController>();
    return Obx(() {
      final task = maps.task.value;
      final running = task?.code == row.code ? task : null;
      final installed = row.installed;
      final pausedBytes = maps.paused[row.code];
      final error = maps.errors[row.code];
      final published = row.published;
      final update =
          installed != null &&
          ((published != null && published.version != installed.version) ||
              maps.updateAvailable(row.code));
      final lines = <Widget>[];
      if (installed != null) {
        lines.add(
          Text(
            l10n.offlineMapsInstalled(installed.version),
            textDirection: TextDirection.ltr,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        );
        if (installed.osmDataDate != null) {
          lines.add(
            Text(
              l10n.offlineMapsDataDate(ltrIsolate(installed.osmDataDate!)),
              style: TextStyle(color: AppColors.textMuted),
            ),
          );
        }
      }
      if (update && running == null) {
        lines.add(
          Text(
            l10n.offlineMapsUpdateAvailable,
            style: TextStyle(
              color: FeedbackColors.info.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }
      if (running != null) {
        lines.add(const SizedBox(height: AppSpacing.s2));
        lines.add(
          Text(switch (running.stage) {
            MapTaskStage.style => l10n.offlineMapsStageStyle,
            MapTaskStage.tiles => l10n.offlineMapsStageTiles,
            MapTaskStage.verifying => l10n.offlineMapsStageVerifying,
            MapTaskStage.installing => l10n.offlineMapsStageInstalling,
          }),
        );
        lines.add(const SizedBox(height: AppSpacing.s2));
        lines.add(
          LinearProgressIndicator(
            key: Key('maps.progress.${row.code}'),
            value:
                running.stage == MapTaskStage.verifying ||
                    running.stage == MapTaskStage.installing
                ? null
                : running.fraction,
          ),
        );
        if (running.total > 0) {
          lines.add(const SizedBox(height: AppSpacing.s1));
          lines.add(
            Text(
              l10n.offlineMapsProgress(
                formatMapSize(l10n, running.received),
                formatMapSize(l10n, running.total),
              ),
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: AppTextSize.tsm,
              ),
            ),
          );
        }
      } else if (pausedBytes != null && row.sizeBytes > 0) {
        lines.add(
          Text(
            l10n.offlineMapsPaused(
              formatMapSize(l10n, pausedBytes),
              formatMapSize(l10n, row.sizeBytes),
            ),
            style: TextStyle(color: AppColors.textMuted),
          ),
        );
      }
      if (error != null && running == null) {
        lines.add(const SizedBox(height: AppSpacing.s2));
        lines.add(
          InlineMessage(
            text: switch (error) {
              MapTaskError.interrupted => l10n.offlineMapsErrorInterrupted,
              MapTaskError.checksumMismatch => l10n.offlineMapsErrorChecksum,
              MapTaskError.noSpace => l10n.offlineMapsErrorNoSpace,
              MapTaskError.unsupportedFormat => l10n.offlineMapsErrorFormat,
              MapTaskError.noStyle => l10n.offlineMapsErrorNoStyle,
              MapTaskError.notPublished => l10n.offlineMapsErrorNotPublished,
              MapTaskError.forbidden => l10n.offlineMapsForbidden,
            },
            tone: error == MapTaskError.interrupted
                ? MessageTone.warning
                : MessageTone.danger,
          ),
        );
      }
      final actions = <Widget>[
        if (running != null)
          OutlinedButton(
            key: Key('maps.stop.${row.code}'),
            onPressed: maps.cancel,
            child: Text(l10n.offlineMapsStop),
          )
        else ...[
          if (published != null &&
              (installed == null || update || pausedBytes != null))
            FilledButton(
              key: Key('maps.download.${row.code}'),
              onPressed: task == null ? () => unawaited(onStart(row)) : null,
              child: Text(
                pausedBytes != null
                    ? l10n.offlineMapsResume
                    : installed != null
                    ? l10n.offlineMapsUpdate
                    : l10n.offlineMapsDownload,
              ),
            ),
          if (installed != null)
            TextButton(
              key: Key('maps.delete.${row.code}'),
              onPressed: () => unawaited(_confirmDelete(context, maps)),
              style: TextButton.styleFrom(
                foregroundColor: FeedbackColors.danger.solid,
              ),
              child: Text(l10n.offlineMapsDelete),
            ),
        ],
      ];
      return Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  installed != null ? Icons.map : Icons.map_outlined,
                  color: installed != null
                      ? AppColors.primary
                      : AppColors.textMuted,
                ),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: Text(
                    row.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: AppTextSize.tlg,
                    ),
                  ),
                ),
                if (row.sizeBytes > 0)
                  Text(
                    formatMapSize(l10n, row.sizeBytes),
                    style: TextStyle(color: AppColors.textMuted),
                  ),
              ],
            ),
            if (lines.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s2),
              ...lines,
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s3),
              Wrap(
                spacing: AppSpacing.s2,
                runSpacing: AppSpacing.s2,
                alignment: WrapAlignment.end,
                children: actions,
              ),
            ],
          ],
        ),
      );
    });
  }

  Future<void> _confirmDelete(
    BuildContext context,
    OfflineMapController maps,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.offlineMapsDeleteTitle(row.name)),
        content: Text(l10n.offlineMapsDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('maps.deleteConfirm'),
            style: FilledButton.styleFrom(
              backgroundColor: FeedbackColors.danger.solid,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.offlineMapsDelete),
          ),
        ],
      ),
    );
    if (ok == true) {
      await maps.delete(row.code);
    }
  }
}

/// «734 MB», «1.2 GB».
String formatMapSize(AppLocalizations l10n, int bytes) {
  const mb = 1024 * 1024;
  const gb = 1024 * mb;
  if (bytes >= gb) {
    return l10n.offlineMapsSizeGb(NumberFormat('0.0', 'en').format(bytes / gb));
  }
  return l10n.offlineMapsSizeMb(
    NumberFormat('0', 'en').format((bytes / mb).ceil()),
  );
}

/// The strip on the live map while no map is on the phone: it opens the offline maps screen.
class OfflineMapPrompt extends StatelessWidget {
  const OfflineMapPrompt({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<OfflineMapController>()) {
      return const SizedBox.shrink();
    }
    final maps = Get.find<OfflineMapController>();
    final l10n = AppLocalizations.of(context);
    return Obx(() {
      if (maps.hasMap || maps.forbidden.value) {
        return const SizedBox.shrink();
      }
      final colors = FeedbackColors.info;
      return Material(
        color: colors.tint,
        child: InkWell(
          key: const Key('map.downloadPrompt'),
          onTap: () => Get.toNamed<void>(AppRoutes.offlineMaps),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.s4,
              vertical: AppSpacing.s2,
            ),
            child: Row(
              children: [
                Icon(Icons.map_outlined, size: 18, color: colors.ink),
                const SizedBox(width: AppSpacing.s2),
                Expanded(
                  child: Text(
                    l10n.offlineMapsNoMapPrompt,
                    style: TextStyle(color: colors.ink),
                  ),
                ),
                Text(
                  l10n.offlineMapsDownload,
                  style: TextStyle(
                    color: colors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
