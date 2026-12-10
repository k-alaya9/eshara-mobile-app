import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_routes.dart';
import '../../../core/config/app_config.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/network/api_client.dart';
import '../../../core/state/view_status.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/data/datasources/auth_remote_data_source.dart';
import '../../auth/data/repositories/mfa_repository_impl.dart';
import '../../auth/domain/entities/auth_session.dart';
import '../../auth/domain/repositories/mfa_repository.dart';
import '../../home/presentation/home_controller.dart';
import '../../home/presentation/home_format.dart';
import '../../home/presentation/home_page.dart';
import '../../offline_maps/presentation/offline_map_controller.dart';
import '../data/session_repository_impl.dart';
import '../domain/account_rules.dart';
import '../domain/sessions.dart';
import 'account_controllers.dart';
import 'mfa_controller.dart';
import 'mfa_pages.dart';

class ProfileBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut<ProfileController>(ProfileController.new);
}

class SecurityBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<SessionRepository>()) {
      Get.lazyPut<SessionRepository>(
        () => SessionRepositoryImpl(api: Get.find<ApiClient>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<MfaRepository>()) {
      Get.lazyPut<MfaRepository>(
        () => MfaRepositoryImpl(
          remote: Get.isRegistered<AuthRemoteDataSource>()
              ? Get.find<AuthRemoteDataSource>()
              : AuthRemoteDataSource(Get.find<ApiClient>()),
        ),
        fenix: true,
      );
    }
    Get.lazyPut<ChangePasswordController>(ChangePasswordController.new);
    Get.lazyPut<SessionsController>(SessionsController.new);
    Get.lazyPut<MfaController>(MfaController.new);
  }
}

/// The user's role in their company, as the screens name it.
String roleLabel(AppLocalizations l10n, AppUser? user) {
  final roles = user?.roles ?? const <String>{};
  if (roles.contains('COMPANY_ADMIN')) {
    return l10n.roleCompanyAdmin;
  }
  if (roles.contains('FLEET_MANAGER')) {
    return l10n.roleFleetManager;
  }
  return roles.isEmpty ? l10n.noValue : roles.first;
}

String? get _companyName => Get.isRegistered<HomeController>()
    ? Get.find<HomeController>().snapshot.value?.companyName
    : null;

/// M23: the user's own details. Name and phone can be changed; the e-mail, company and role only by an administrator.
class ProfilePage extends GetView<ProfileController> {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Obx(() {
      final profile = controller.profile;
      final online = controller.online.value;
      final editing = controller.editing.value;
      return Scaffold(
        appBar: AppBar(
          title: Text(l10n.moreProfile),
          actions: [
            if (profile != null && !editing)
              TextButton(
                key: const Key('profile.edit'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  disabledForegroundColor: Colors.white54,
                ),
                onPressed: online && profile.editable
                    ? controller.startEditing
                    : null,
                child: Text(l10n.editButton),
              ),
          ],
        ),
        body: _profileBody(context, l10n, profile, online, editing),
      );
    });
  }

  Widget _profileBody(
    BuildContext context,
    AppLocalizations l10n,
    UserProfile? profile,
    bool online,
    bool editing,
  ) {
    final status = controller.status.value;
    if (profile == null) {
      if (status == ViewStatus.error) {
        return Center(
          child: StateView(
            icon: Icons.error_outline,
            title: l10n.profileLoadError,
            actions: [
              OutlinedButton(
                onPressed: () => unawaited(controller.reload()),
                child: Text(l10n.retry),
              ),
            ],
          ),
        );
      }
      return ListView(
        key: const Key('profile.skeleton'),
        padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
        children: const [
          SkeletonBox(height: 96, radius: AppRadius.r3xl),
          SizedBox(height: AppSpacing.s4),
          SkeletonBox(height: 260, radius: AppRadius.r3xl),
        ],
      );
    }
    final user = controller.user;
    final issue = controller.issue.value;
    return RefreshIndicator(
      onRefresh: controller.reload,
      child: ListView(
        padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
        children: [
          if (!online) ...[
            StatusStrip(text: l10n.profileOffline, warning: true),
            const SizedBox(height: AppSpacing.s3),
          ],
          _Card(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.primaryTint,
                  child: Text(
                    initialsOf(profile.fullName),
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: AppTextSize.txl,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.fullName.isEmpty
                            ? l10n.noValue
                            : profile.fullName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: AppTextSize.txl,
                        ),
                      ),
                      Text(
                        [roleLabel(l10n, user), ?_companyName].join(' · '),
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          if (editing)
            _editForm(context, l10n)
          else
            _Card(
              padding: EdgeInsetsDirectional.zero,
              child: Column(
                children: [
                  _InfoRow(
                    label: l10n.fullNameLabel,
                    value: profile.fullName.isEmpty
                        ? l10n.noValue
                        : profile.fullName,
                  ),
                  _InfoRow(
                    key: const Key('profile.phone.value'),
                    label: l10n.phoneLabel,
                    value: profile.phone == null
                        ? l10n.noValue
                        : formatLocalPhone(profile.phone),
                    ltr: true,
                  ),
                  _InfoRow(
                    label: l10n.emailLabel,
                    value: profile.email ?? l10n.noValue,
                    ltr: true,
                  ),
                  _InfoRow(
                    label: l10n.companyLabel,
                    value: _companyName ?? l10n.noValue,
                  ),
                  _InfoRow(
                    label: l10n.roleLabel,
                    value: roleLabel(l10n, user),
                    last: true,
                  ),
                ],
              ),
            ),
          if (issue != null) ...[
            const SizedBox(height: AppSpacing.s3),
            InlineMessage(
              key: const Key('profile.issue'),
              text: switch (issue) {
                ProfileIssue.offline => l10n.profileOffline,
                ProfileIssue.notEditable => l10n.profileNotEditable,
                ProfileIssue.generic => l10n.loginErrorGeneric,
              },
              tone: issue == ProfileIssue.offline
                  ? MessageTone.warning
                  : MessageTone.danger,
            ),
          ],
          const SizedBox(height: AppSpacing.s3),
          Text(
            l10n.profileAdminNote,
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: AppTextSize.tsm,
            ),
          ),
        ],
      ),
    );
  }

  Widget _editForm(BuildContext context, AppLocalizations l10n) {
    final saving = controller.saving.value;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabeledField(
            label: l10n.fullNameLabel,
            child: TextField(
              key: const Key('profile.name'),
              controller: controller.name,
              enabled: !saving,
              maxLength: 60,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                counterText: '',
                errorText: controller.nameInvalid.value
                    ? l10n.nameLength
                    : null,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s3),
          LabeledField(
            label: l10n.phoneLabel,
            child: TextField(
              key: const Key('profile.phone'),
              controller: controller.phone,
              enabled: !saving,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              autofillHints: const [AutofillHints.telephoneNumber],
              decoration: InputDecoration(
                hintText: '0933 507 112',
                errorText: controller.phoneInvalid.value
                    ? l10n.phoneInvalid
                    : null,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppSizes.button),
                  ),
                  onPressed: saving ? null : controller.cancelEditing,
                  child: Text(l10n.cancel),
                ),
              ),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: PrimaryButton(
                  key: const Key('profile.save'),
                  label: l10n.saveButton,
                  loading: saving,
                  onPressed: saving
                      ? null
                      : () async {
                          final messenger = ScaffoldMessenger.of(context);
                          await controller.save();
                          if (controller.saved.value) {
                            controller.saved.value = false;
                            messenger
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(content: Text(l10n.profileSaved)),
                              );
                          }
                        },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// M24: language (applied at once, the direction flips), appearance, and the notification and security screens.
///
/// The backend has no field for the language or the theme, so both stay on the device (as on the web). Only the light
/// theme exists so far; dark and «system» are shown and disabled.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Get.find<LocaleController>();
    final appearance = Get.find<ThemeController>();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.moreSettings)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
        children: [
          _SectionTitle(l10n.moreLanguage),
          _Card(
            padding: EdgeInsetsDirectional.zero,
            child: Obx(
              () => RadioGroup<String>(
                groupValue: locale.locale.value.languageCode,
                onChanged: (code) {
                  if (code != null) {
                    unawaited(locale.setLanguage(code));
                  }
                },
                child: Column(
                  children: [
                    RadioListTile<String>(
                      key: const Key('settings.language.ar'),
                      value: 'ar',
                      title: Text(l10n.languageArabic),
                    ),
                    RadioListTile<String>(
                      key: const Key('settings.language.en'),
                      value: 'en',
                      title: Text(l10n.languageEnglish),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _Note(l10n.languageDeviceNote),
          const SizedBox(height: AppSpacing.s4),
          _SectionTitle(l10n.appearanceLabel),
          _Card(
            padding: EdgeInsetsDirectional.zero,
            child: Obx(
              () => RadioGroup<AppThemeMode>(
                groupValue: appearance.mode.value,
                onChanged: (mode) {
                  if (mode != null) {
                    unawaited(appearance.setMode(mode));
                  }
                },
                child: Column(
                  children: [
                    for (final (mode, label, icon) in [
                      (
                        AppThemeMode.light,
                        l10n.themeLight,
                        Icons.light_mode_outlined,
                      ),
                      (
                        AppThemeMode.dark,
                        l10n.themeDark,
                        Icons.dark_mode_outlined,
                      ),
                      (
                        AppThemeMode.system,
                        l10n.themeSystem,
                        Icons.brightness_auto_outlined,
                      ),
                    ])
                      RadioListTile<AppThemeMode>(
                        key: Key('settings.theme.${mode.name}'),
                        value: mode,
                        secondary: Icon(icon),
                        title: Text(label),
                      ),
                  ],
                ),
              ),
            ),
          ),
          _Note(l10n.themeDeviceNote),
          const SizedBox(height: AppSpacing.s4),
          _Card(
            padding: EdgeInsetsDirectional.zero,
            child: Column(
              children: [
                ListTile(
                  key: const Key('settings.notifications'),
                  leading: const Icon(Icons.notifications_none),
                  title: Text(l10n.moreNotifications),
                  subtitle: Text(l10n.notifySettingsSubtitle),
                  trailing: const _Chevron(),
                  onTap: () =>
                      Get.toNamed<void>(AppRoutes.notificationSettings),
                ),
                if (Get.isRegistered<OfflineMapController>()) ...[
                  Divider(height: 1, color: AppColors.divider),
                  Obx(() {
                    final maps = Get.find<OfflineMapController>();
                    final language = Localizations.localeOf(context)
                        .languageCode;
                    final installed = maps.index.value.countries.values;
                    return ListTile(
                      key: const Key('settings.offlineMaps'),
                      leading: const Icon(Icons.map_outlined),
                      title: Text(l10n.offlineMapsTitle),
                      subtitle: Text(
                        installed.isEmpty
                            ? l10n.offlineMapsNone
                            : installed.map((m) => m.name(language)).join('، '),
                      ),
                      trailing: const _Chevron(),
                      onTap: () => Get.toNamed<void>(AppRoutes.offlineMaps),
                    );
                  }),
                ],
                Divider(height: 1, color: AppColors.divider),
                ListTile(
                  key: const Key('settings.security'),
                  leading: const Icon(Icons.lock_outline),
                  title: Text(l10n.securityTitle),
                  subtitle: Text(l10n.securitySubtitle),
                  trailing: const _Chevron(),
                  onTap: () => Get.toNamed<void>(AppRoutes.security),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// M26: changing the password, the authenticator app (any role; required for admins), the account's sessions and
/// «sign out of every device». Biometric sign-in is not built.
class SecurityPage extends GetView<ChangePasswordController> {
  const SecurityPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String? text(PasswordIssue? issue) => switch (issue) {
      PasswordIssue.currentRequired => l10n.currentPasswordRequired,
      PasswordIssue.currentInvalid => l10n.currentPasswordInvalid,
      PasswordIssue.rateLimited => l10n.passwordRateLimited,
      PasswordIssue.weak => l10n.passwordWeak,
      PasswordIssue.same => l10n.passwordSame,
      PasswordIssue.history => l10n.passwordHistory,
      PasswordIssue.mismatch => l10n.passwordMismatch,
      PasswordIssue.offline => l10n.passwordOffline,
      PasswordIssue.generic => l10n.loginErrorGeneric,
      null => null,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.securityTitle)),
      body: Obx(() {
        final busy = controller.busy.value;
        final check = controller.check.value;
        return ListView(
          padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
          children: [
            _SectionTitle(l10n.changePasswordTitle),
            _Card(
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (controller.done.value) ...[
                      InlineMessage(
                        key: const Key('security.done'),
                        text: l10n.passwordChanged,
                        tone: MessageTone.success,
                      ),
                      const SizedBox(height: AppSpacing.s3),
                    ],
                    LabeledField(
                      label: l10n.currentPasswordLabel,
                      child: TextField(
                        key: const Key('security.current'),
                        controller: controller.current,
                        obscureText: true,
                        enabled: !busy,
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(
                          errorText: text(controller.currentIssue.value),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s3),
                    LabeledField(
                      label: l10n.newPasswordLabel,
                      child: TextField(
                        key: const Key('security.next'),
                        controller: controller.next,
                        obscureText: true,
                        enabled: !busy,
                        autofillHints: const [AutofillHints.newPassword],
                        decoration: InputDecoration(
                          errorText: text(controller.nextIssue.value),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s2),
                    for (final (met, label) in [
                      (check.length, l10n.ruleLength),
                      (check.mixedCase, l10n.ruleCase),
                      (check.digit, l10n.ruleDigit),
                      (check.symbol, l10n.ruleSymbol),
                    ])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          bottom: AppSpacing.s1,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              met ? Icons.check_circle : Icons.circle_outlined,
                              size: 18,
                              color: met
                                  ? FeedbackColors.success.solid
                                  : AppColors.textDisabled,
                            ),
                            const SizedBox(width: AppSpacing.s2),
                            Text(
                              label,
                              style: TextStyle(
                                color: met
                                    ? AppColors.text
                                    : AppColors.textMuted,
                                fontSize: AppTextSize.tsm,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: AppSpacing.s2),
                    LabeledField(
                      label: l10n.confirmPasswordLabel,
                      child: TextField(
                        key: const Key('security.confirm'),
                        controller: controller.confirm,
                        obscureText: true,
                        enabled: !busy,
                        autofillHints: const [AutofillHints.newPassword],
                        decoration: InputDecoration(
                          errorText: text(controller.confirmIssue.value),
                        ),
                      ),
                    ),
                    if (text(controller.formIssue.value) case final issue?) ...[
                      const SizedBox(height: AppSpacing.s3),
                      InlineMessage(
                        key: const Key('security.issue'),
                        text: issue,
                        tone: MessageTone.warning,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.s4),
                    PrimaryButton(
                      key: const Key('security.submit'),
                      label: l10n.changePasswordButton,
                      loading: busy,
                      onPressed: busy
                          ? null
                          : () => unawaited(controller.submit()),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s5),
            const MfaSection(),
            const SizedBox(height: AppSpacing.s5),
            const _SessionsSection(),
          ],
        );
      }),
    );
  }
}

/// M26: the account's sessions (when the server lists them for this account) and «sign out of every device».
class _SessionsSection extends StatelessWidget {
  const _SessionsSection();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = Get.find<SessionsController>();
    return Obx(() {
      final issue = controller.issue.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(l10n.sessionsTitle),
          switch (controller.view.value) {
            SessionsView.loading => const Column(
              key: Key('sessions.loading'),
              children: [
                SkeletonBox(height: 64, radius: AppRadius.r2xl),
                SizedBox(height: AppSpacing.s2),
                SkeletonBox(height: 64, radius: AppRadius.r2xl),
              ],
            ),
            SessionsView.error => _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.sessionsError),
                  const SizedBox(height: AppSpacing.s2),
                  OutlinedButton(
                    key: const Key('sessions.retry'),
                    onPressed: () => unawaited(controller.load()),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            ),
            SessionsView.data || SessionsView.thisDeviceOnly => _Card(
              key: controller.view.value == SessionsView.thisDeviceOnly
                  ? const Key('sessions.thisDeviceOnly')
                  : null,
              padding: EdgeInsetsDirectional.zero,
              child: Column(
                children: [
                  for (final (index, session) in controller.sessions.indexed)
                    _SessionRow(
                      session: session,
                      last: index == controller.sessions.length - 1,
                      ending: controller.ending.value == session.sessionId,
                      onEnd: () async {
                        final yes = await _confirm(
                          title: l10n.endSessionTitle,
                          body: l10n.endSessionBody,
                          confirm: l10n.endSession,
                        );
                        if (yes) {
                          await controller.end(session);
                        }
                      },
                    ),
                ],
              ),
            ),
          },
          _Note(l10n.sessionsOneAtATime),
          if (issue != null) ...[
            const SizedBox(height: AppSpacing.s3),
            InlineMessage(
              key: const Key('sessions.issue'),
              text: switch (issue) {
                SessionIssue.offline => l10n.actionNeedsConnection,
                SessionIssue.endNotAllowed => l10n.sessionEndNotAllowed,
                SessionIssue.endFailed => l10n.sessionEndFailed,
                SessionIssue.everywhereFailed => l10n.signOutEverywhereFailed,
              },
              tone: issue == SessionIssue.offline
                  ? MessageTone.warning
                  : MessageTone.danger,
            ),
          ],
          const SizedBox(height: AppSpacing.s4),
          OutlinedButton.icon(
            key: const Key('sessions.everywhere'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSizes.button),
              foregroundColor: FeedbackColors.danger.ink,
              side: BorderSide(color: FeedbackColors.danger.solid),
            ),
            icon: controller.signingOut.value
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout),
            label: Text(l10n.signOutEverywhere),
            onPressed: controller.signingOut.value
                ? null
                : () async {
                    final yes = await _confirm(
                      title: l10n.signOutEverywhereTitle,
                      body: l10n.signOutEverywhereBody,
                      confirm: l10n.signOutEverywhereConfirm,
                    );
                    if (yes) {
                      await controller.signOutEverywhere();
                    }
                  },
          ),
        ],
      );
    });
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({
    required this.session,
    required this.last,
    required this.ending,
    required this.onEnd,
  });

  final AccountSession session;
  final bool last;
  final bool ending;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final started = session.startedAt;
    final active = session.lastActivityAt;
    final device = session.device;
    final deviceLine = [
      device?.system,
      if (device?.appVersion case final version? when !device!.isWeb)
        l10n.sessionAppVersion(version),
    ].whereType<String>().join(' · ');
    final detail = [
      if (started != null) l10n.sessionStarted(alertTime(l10n, started)),
      if (active != null) l10n.sessionLastActive(since(l10n, active)),
    ].join(' · ');
    final title =
        device?.name ??
        (session.current
            ? l10n.thisDevice
            : device == null
            ? l10n.sessionUnknownDevice
            : l10n.otherSession);
    return Container(
      key: Key('sessions.row.${session.sessionId}'),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s4,
        vertical: AppSpacing.s3,
      ),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          Icon(
            device == null
                ? (session.current ? Icons.smartphone : Icons.devices_other)
                : device.isWeb
                ? Icons.computer
                : Icons.smartphone,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        key: Key('sessions.device.${session.sessionId}'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (session.connected && !session.current) ...[
                      const SizedBox(width: AppSpacing.s2),
                      Icon(
                        Icons.circle,
                        size: 8,
                        color: FeedbackColors.success.solid,
                        semanticLabel: l10n.sessionConnected,
                      ),
                    ],
                  ],
                ),
                if (deviceLine.isNotEmpty)
                  Text(
                    deviceLine,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: AppTextSize.tsm,
                    ),
                  ),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: AppTextSize.tsm,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s2),
          if (session.current)
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s2,
                vertical: AppSpacing.s1,
              ),
              decoration: BoxDecoration(
                color: AppColors.primaryTint,
                borderRadius: BorderRadius.circular(AppRadius.rfull),
              ),
              child: Text(
                l10n.sessionCurrent,
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: AppTextSize.txs,
                ),
              ),
            )
          else
            TextButton(
              key: Key('sessions.end.${session.sessionId}'),
              style: TextButton.styleFrom(
                foregroundColor: FeedbackColors.danger.ink,
              ),
              onPressed: ending ? null : onEnd,
              child: ending
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.endSession),
            ),
        ],
      ),
    );
  }
}

/// A red confirmation sheet (M26 `confirm-all`). True when the user confirmed.
Future<bool> _confirm({
  required String title,
  required String body,
  required String confirm,
}) async {
  final result = await Get.bottomSheet<bool>(
    Builder(
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSizes.pagePadding,
              AppSpacing.s5,
              AppSizes.pagePadding,
              AppSpacing.s4,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: AppTextSize.txl,
                    color: FeedbackColors.danger.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.s2),
                Text(body, style: TextStyle(color: AppColors.textMuted)),
                const SizedBox(height: AppSpacing.s5),
                FilledButton(
                  key: const Key('confirm.yes'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppSizes.button),
                    backgroundColor: FeedbackColors.danger.solid,
                  ),
                  onPressed: () => Get.back<bool>(result: true),
                  child: Text(confirm),
                ),
                const SizedBox(height: AppSpacing.s2),
                TextButton(
                  key: const Key('confirm.no'),
                  onPressed: () => Get.back<bool>(result: false),
                  child: Text(l10n.cancel),
                ),
              ],
            ),
          ),
        );
      },
    ),
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.rsheet),
      ),
    ),
  );
  return result ?? false;
}

/// M27: version, last data update, monitoring centre, support and the open-source licences. Legal pages have no
/// address yet, so they are not listed.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final home = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>()
        : null;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.moreAbout)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
        children: [
          const Center(child: BrandLogo(size: 64)),
          const SizedBox(height: AppSpacing.s4),
          _Card(
            padding: EdgeInsetsDirectional.zero,
            child: Column(
              children: [
                const _InfoRow.version(),
                Obx(() {
                  final at = home?.lastSync.value;
                  return _InfoRow(
                    key: const Key('about.sync'),
                    label: l10n.lastDataUpdate,
                    value: at == null ? l10n.notYet : since(l10n, at),
                    last: true,
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          _Card(
            padding: EdgeInsetsDirectional.zero,
            child: Column(
              children: [
                if (AppConfig.monitoringPhone.isNotEmpty)
                  ListTile(
                    key: const Key('about.monitoring'),
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(l10n.monitoringAllDay),
                    subtitle: const Text(
                      AppConfig.monitoringPhone,
                      textDirection: TextDirection.ltr,
                    ),
                    onTap: () => unawaited(showMonitoringSheet(context)),
                  ),
                if (AppConfig.supportEmail.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.mail_outline),
                    title: Text(l10n.supportLabel),
                    subtitle: const Text(AppConfig.supportEmail),
                    onTap: () => unawaited(
                      launchUrl(
                        Uri(scheme: 'mailto', path: AppConfig.supportEmail),
                      ),
                    ),
                  ),
                ListTile(
                  key: const Key('about.licences'),
                  leading: const Icon(Icons.article_outlined),
                  title: Text(l10n.licencesLabel),
                  trailing: const _Chevron(),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationVersion: AppConfig.appVersion,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    super.key,
    required this.child,
    this.padding = const EdgeInsetsDirectional.all(AppSpacing.s4),
  });

  final Widget child;
  final EdgeInsetsDirectional padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r3xl),
        side: BorderSide(color: AppColors.border),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.ltr = false,
    this.last = false,
  });

  const _InfoRow.version()
    : label = null,
      value = AppConfig.appVersion,
      ltr = true,
      last = false,
      super(key: const Key('about.version'));

  final String? label;
  final String value;
  final bool ltr;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s4,
        vertical: AppSpacing.s3,
      ),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          Text(
            label ?? l10n.appVersionLabel,
            style: TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(width: AppSpacing.s4),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                value,
                textDirection: ltr ? TextDirection.ltr : null,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.s1,
        bottom: AppSpacing.s2,
      ),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.s1,
        AppSpacing.s2,
        AppSpacing.s1,
        0,
      ),
      child: Text(
        text,
        style: TextStyle(color: AppColors.textMuted, fontSize: AppTextSize.tsm),
      ),
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) {
    return Icon(Icons.chevron_right, color: AppColors.textMuted);
  }
}
