import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/state/view_status.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../home/presentation/home_format.dart';
import '../../domain/entities/app_notification.dart';
import '../bindings/notification_binding.dart';
import '../controllers/notification_controller.dart';

class NotificationsInboxBinding extends Bindings {
  @override
  void dependencies() => NotificationBinding().dependencies();
}

/// The notification centre (the bell): the caller's notifications, newest first, unread ones marked. «All / unread»
/// switches the list; a tap marks the entry read and opens its record; «mark all read» clears the badge.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _controller = Get.find<NotificationController>();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    unawaited(_controller.loadFeed());
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 300) unawaited(_controller.loadMore());
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = _controller;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.moreNotifications),
        actions: [
          Obx(
            () => TextButton(
              key: const Key('inbox.readAll'),
              onPressed: c.unread.value == 0 || c.markingAll.value
                  ? null
                  : () => unawaited(c.markAllRead()),
              child: Text(l10n.inboxMarkAllRead),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.s4,
              AppSpacing.s3,
              AppSpacing.s4,
              AppSpacing.s2,
            ),
            child: Obx(
              () => SegmentedButton<bool>(
                key: const Key('inbox.filter'),
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: false, label: Text(l10n.inboxAll)),
                  ButtonSegment(
                    value: true,
                    label: Text(l10n.inboxUnread(c.unread.value)),
                  ),
                ],
                selected: {c.unreadOnly.value},
                onSelectionChanged: (value) =>
                    unawaited(c.setUnreadOnly(value.first)),
              ),
            ),
          ),
          Expanded(child: Obx(() => _body(context, l10n))),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, AppLocalizations l10n) {
    final c = _controller;
    switch (c.status.value) {
      case ViewStatus.idle:
      case ViewStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case ViewStatus.error:
        return Center(
          child: StateView(
            icon: Icons.error_outline,
            title: l10n.loginErrorGeneric,
            actions: [
              FilledButton(
                key: const Key('inbox.retry'),
                onPressed: () => unawaited(c.loadFeed()),
                child: Text(l10n.retry),
              ),
            ],
          ),
        );
      case ViewStatus.empty:
        return Center(
          child: StateView(
            key: const Key('inbox.empty'),
            icon: Icons.notifications_none,
            title: c.unreadOnly.value ? l10n.inboxNoUnread : l10n.inboxEmpty,
          ),
        );
      default:
        final items = c.notifications;
        return RefreshIndicator(
          onRefresh: c.loadFeed,
          child: ListView.separated(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: items.length + (c.hasMore ? 1 : 0),
            separatorBuilder: (_, _) =>
                Divider(height: 1, color: AppColors.border),
            itemBuilder: (context, index) {
              if (index >= items.length) {
                return const Padding(
                  padding: EdgeInsets.all(AppSpacing.s4),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final n = items[index];
              return _Entry(notification: n, onTap: () => unawaited(c.open(n)));
            },
          ),
        );
    }
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final n = notification;
    final tone = n.critical ? FeedbackColors.danger : _tone(n.route.type);
    final at = n.occurredAt;
    return Material(
      color: n.read ? AppColors.surface : AppColors.primarySoft,
      child: InkWell(
        key: Key('inbox.item.${n.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.s4,
            vertical: AppSpacing.s3,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tone.tint,
                  borderRadius: BorderRadius.circular(AppRadius.rlg),
                ),
                child: Icon(_icon(n.route.type), color: tone.solid, size: 22),
              ),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n.title,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: AppTextSize.tmd,
                        fontWeight: n.read ? FontWeight.w500 : FontWeight.w700,
                      ),
                    ),
                    if (n.body != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        n.body!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: AppTextSize.tsm,
                        ),
                      ),
                    ],
                    if (at != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        ltrIsolate(alertTime(l10n, at)),
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: AppTextSize.txs,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!n.read)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.s2,
                    top: 6,
                  ),
                  child: Container(
                    key: Key('inbox.unread.${n.id}'),
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _icon(NotificationTargetType type) => switch (type) {
    NotificationTargetType.alert => Icons.warning_amber_rounded,
    NotificationTargetType.incident => Icons.shield_outlined,
    NotificationTargetType.vehicle => Icons.directions_car_outlined,
    NotificationTargetType.command => Icons.settings_remote_outlined,
    NotificationTargetType.unknown => Icons.notifications_none,
  };

  static StatusColor _tone(NotificationTargetType type) => switch (type) {
    NotificationTargetType.alert => FeedbackColors.warning,
    NotificationTargetType.incident => FeedbackColors.danger,
    NotificationTargetType.vehicle => FeedbackColors.danger,
    NotificationTargetType.command => FeedbackColors.info,
    NotificationTargetType.unknown => FeedbackColors.neutral,
  };
}
