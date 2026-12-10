// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Eshara';

  @override
  String get appTagline => 'Safety · Tracking · Operations';

  @override
  String get loading => 'Loading…';

  @override
  String get restoringSession => 'Restoring your session…';

  @override
  String get retry => 'Try again';

  @override
  String get cancel => 'Cancel';

  @override
  String get back => 'Back';

  @override
  String get otherLanguage => 'العربية';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String errorReference(String reference) {
    return 'Reference: $reference';
  }

  @override
  String get splashOfflineTitle => 'No internet connection';

  @override
  String get splashOfflineBody =>
      'Check your network and try again. If you have a saved session, we will open your last saved data.';

  @override
  String get splashOpenSaved => 'Open last saved data';

  @override
  String get splashMaintenanceTitle => 'The system is under maintenance';

  @override
  String get splashMaintenanceBody =>
      'Try again shortly. Critical alerts still reach the monitoring centre.';

  @override
  String get splashErrorTitle => 'We could not open the app';

  @override
  String get splashConfigError => 'This build is missing its server settings.';

  @override
  String get welcomeSkip => 'Skip';

  @override
  String get welcomeNext => 'Next';

  @override
  String get welcomeStart => 'Get started';

  @override
  String get welcomeSlide1Title => 'See your fleet, live';

  @override
  String get welcomeSlide1Body =>
      'Every vehicle\'s position, status and speed on the map, with trips and routes.';

  @override
  String get welcomeSlide2Title => 'Instant alerts when it matters';

  @override
  String get welcomeSlide2Body =>
      'Theft, device tampering, leaving a zone, speeding — you get an alert and the monitoring centre acts.';

  @override
  String get welcomeSlide3Title => '24/7 monitoring centre';

  @override
  String get welcomeSlide3Body =>
      'A team follows incidents with you and can stop a vehicle remotely once you approve.';

  @override
  String get loginTitle => 'Sign in';

  @override
  String get loginSubtitle => 'Follow your vehicles and alerts from anywhere.';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get rememberMe => 'Remember me';

  @override
  String get forgotPasswordLink => 'Forgot password?';

  @override
  String get signInButton => 'Sign in';

  @override
  String get monitoringCenter => 'Monitoring centre 24/7';

  @override
  String get emailRequired => 'Enter your email';

  @override
  String get emailInvalid => 'This email address is not valid';

  @override
  String get passwordRequired => 'Enter your password';

  @override
  String get loginErrorInvalid => 'The email or password is incorrect.';

  @override
  String get loginErrorDisabled =>
      'This account is disabled. Contact your company manager.';

  @override
  String get loginErrorLocked =>
      'The account is locked for a while after failed attempts. Try again later.';

  @override
  String get loginErrorOffline =>
      'No internet connection. Check your network and try again.';

  @override
  String get loginErrorRoleNotAllowed =>
      'The mobile app is for company managers and fleet managers. Please use the web platform.';

  @override
  String get loginErrorNoCompany =>
      'Your account is not linked to a company yet. Contact your company manager.';

  @override
  String get loginErrorActivation =>
      'Your account needs activation. Activate it on the web platform first.';

  @override
  String get loginErrorRateLimited => 'Too many attempts. Try again later.';

  @override
  String get loginErrorMaintenance =>
      'The system is under maintenance. Try again later.';

  @override
  String get loginErrorGeneric => 'Something went wrong. Try again.';

  @override
  String get forgotTitle => 'Forgot password';

  @override
  String get forgotBody =>
      'Enter your email and we will send you a 6-digit code to set a new password. The code is valid for 15 minutes.';

  @override
  String get forgotSend => 'Send code';

  @override
  String get forgotSending => 'Sending…';

  @override
  String get forgotSentTitle => 'Check your email';

  @override
  String get forgotSentBody =>
      'If this email is registered, a code will arrive within minutes. Check your spam folder too.';

  @override
  String forgotResendIn(String time) {
    return 'Resend in $time';
  }

  @override
  String get forgotResend => 'Resend';

  @override
  String get forgotBackToLogin => 'Back to sign in';

  @override
  String get forgotRateLimited =>
      'You requested too many codes. Try again later.';

  @override
  String get resetCodeLabel => 'Code';

  @override
  String get resetCodeInvalid => 'The code has 6 digits';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get confirmPasswordLabel => 'Confirm password';

  @override
  String get passwordLength => 'The password must be 8 to 64 characters';

  @override
  String get passwordMismatch => 'The passwords do not match';

  @override
  String get resetSubmit => 'Set password';

  @override
  String get resetDone =>
      'Your password was changed. Sign in with the new password.';

  @override
  String get resetCodeWrong =>
      'The code is wrong or expired. Request a new one.';

  @override
  String get sessionEndedTitle => 'You were signed out';

  @override
  String get sessionEndedBody =>
      'Your session ended to protect your account. Sign in again to continue.';

  @override
  String get sessionRevokedTitle => 'You were signed out from another device';

  @override
  String get sessionRevokedBody =>
      'Someone (you or an administrator) ended this session. If it was not you, change your password.';

  @override
  String get sessionDisabledTitle => 'Account disabled';

  @override
  String get sessionDisabledBody =>
      'Contact your company manager to enable it again.';

  @override
  String get sessionCompanyTitle => 'Company subscription suspended';

  @override
  String get sessionCompanyBody =>
      'Contact your company manager or support to restore access.';

  @override
  String get sessionPasswordTitle => 'Your password changed';

  @override
  String get sessionPasswordBody =>
      'Sessions ended after the password change. Sign in with the new password.';

  @override
  String get signInAgain => 'Sign in';

  @override
  String get logoutTitle => 'Sign out?';

  @override
  String get logoutBody =>
      'Your session will end on this device and on any other device signed in to the same account.';

  @override
  String get logoutConfirm => 'Sign out';

  @override
  String get navHome => 'Home';

  @override
  String get navMap => 'Map';

  @override
  String get navVehicles => 'Vehicles';

  @override
  String get navAlerts => 'Alerts';

  @override
  String get navMore => 'More';

  @override
  String homeGreeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get homeGreetingNoName => 'Hello';

  @override
  String notificationsLabel(int count) {
    return 'Notifications, $count new';
  }

  @override
  String get theftActive => 'Theft mode active';

  @override
  String get incidentOpen => 'Open incident';

  @override
  String incidentStatusLine(String status) {
    return 'Incident: $status';
  }

  @override
  String get incidentStatusNew => 'New';

  @override
  String get incidentStatusAcknowledged => 'In progress';

  @override
  String get incidentStatusInProgress => 'In progress';

  @override
  String get incidentStatusActionPending => 'In progress';

  @override
  String get incidentStatusEscalated => 'Escalated';

  @override
  String get incidentStatusResolved => 'Resolved';

  @override
  String get incidentStatusClosed => 'Closed';

  @override
  String get incidentStatusFalsePositive => 'False alarm';

  @override
  String get incidentStatusUnknown => 'Unknown';

  @override
  String agoMinutes(int count) {
    return '$count min ago';
  }

  @override
  String agoHours(int count) {
    return '$count h ago';
  }

  @override
  String agoDays(int count) {
    return '$count d ago';
  }

  @override
  String get agoNow => 'now';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get statusAll => 'All';

  @override
  String get statusMoving => 'Moving';

  @override
  String get statusStopped => 'Stopped';

  @override
  String get statusIdle => 'Idle';

  @override
  String get statusOffline => 'Offline';

  @override
  String get statusAlert => 'Alarm';

  @override
  String get latestAlerts => 'Latest important alerts';

  @override
  String get seeAll => 'All';

  @override
  String get needsAttention => 'Needs attention';

  @override
  String get contactMonitoring => 'Contact the monitoring centre';

  @override
  String get severityLow => 'Low';

  @override
  String get severityMedium => 'Medium';

  @override
  String get severityHigh => 'High';

  @override
  String get severityCritical => 'Critical';

  @override
  String maintenanceOverdueKm(String km) {
    return 'Overdue by $km km';
  }

  @override
  String maintenanceOverdueDays(int days) {
    return 'Overdue by $days days';
  }

  @override
  String maintenanceDueKm(String km) {
    return '$km km left';
  }

  @override
  String maintenanceDueDays(int days) {
    return '$days days left';
  }

  @override
  String get badgeOverdue => 'Overdue';

  @override
  String get badgeDueSoon => 'Due soon';

  @override
  String documentExpires(String date) {
    return 'Expires $date';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
      zero: 'Today',
    );
    return '$_temp0';
  }

  @override
  String get documentInsurance => 'Insurance';

  @override
  String get documentRegistration => 'Registration';

  @override
  String get documentLicense => 'Licence';

  @override
  String get documentGeneric => 'Document';

  @override
  String get maintenancePreventive => 'Preventive maintenance';

  @override
  String get maintenanceCorrective => 'Corrective maintenance';

  @override
  String get maintenanceInspection => 'Inspection';

  @override
  String get maintenanceTires => 'Tyres';

  @override
  String get maintenanceOilChange => 'Engine oil change';

  @override
  String get maintenanceBodywork => 'Body and paint';

  @override
  String get maintenanceOther => 'Maintenance';

  @override
  String get allClearTitle => 'All clear';

  @override
  String get allClearBody =>
      'No important alerts and nothing that needs attention right now.';

  @override
  String offlineBanner(String time) {
    return 'No connection — last updated $time';
  }

  @override
  String get offlineBannerNoTime => 'No connection';

  @override
  String staleBanner(String time) {
    return 'Data is old — last updated $time';
  }

  @override
  String get homeLoadError =>
      'We could not refresh the data. Showing the last saved data.';

  @override
  String get homeLoadErrorNoCache => 'We could not load the data.';

  @override
  String get callMonitoring => 'Call';

  @override
  String get noMonitoringPhone =>
      'The monitoring number is not available in this build.';

  @override
  String get moreTitle => 'More';

  @override
  String get moreIncidents => 'Incidents';

  @override
  String moreIncidentsOpen(int count) {
    return '$count open';
  }

  @override
  String get moreMaintenance => 'Maintenance and reminders';

  @override
  String moreMaintenanceOverdue(int count) {
    return '$count overdue';
  }

  @override
  String get moreNotifications => 'Notifications';

  @override
  String get moreProfile => 'Profile';

  @override
  String get moreSettings => 'Settings';

  @override
  String get moreSettingsSubtitle =>
      'Language, appearance, notifications, security';

  @override
  String get moreContact => 'Contact monitoring';

  @override
  String get moreAbout => 'About and support';

  @override
  String get moreLogout => 'Sign out';

  @override
  String get moreLanguage => 'Language';

  @override
  String get comingSoonTitle => 'Coming soon';

  @override
  String get comingSoonBody => 'This section arrives in the next phase.';

  @override
  String get verifyTitle => 'Verification code';

  @override
  String verifyBody(String email) {
    return 'We sent a 6-digit code to the e-mail of the account, $email.';
  }

  @override
  String get verifyCodeLabel => '6-digit verification code';

  @override
  String get verifySubmit => 'Verify';

  @override
  String get verifyVerifying => 'Verifying…';

  @override
  String verifyExpiresIn(String time) {
    return 'The code expires in $time';
  }

  @override
  String get verifyExpired => 'The code has expired. Request a new one.';

  @override
  String get verifyResend => 'Send a new code';

  @override
  String get verifyBack => 'Back to the sign-in details';

  @override
  String get codeErrorFormat => 'Enter the 6-digit code.';

  @override
  String get codeErrorInvalid =>
      'The code is wrong, expired or already used. Try again or request a new code.';

  @override
  String get codeErrorRateLimited =>
      'You requested too many codes in an hour. Try again later.';

  @override
  String get loginErrorNoEmail =>
      'This account has no e-mail address for the verification code. Contact your administrator.';

  @override
  String agoSeconds(int count) {
    return '$count s ago';
  }

  @override
  String agoMinutesShort(int count) {
    return '$count min ago';
  }

  @override
  String agoHoursShort(int count) {
    return '$count h ago';
  }

  @override
  String agoDaysShort(int count) {
    return '$count d ago';
  }

  @override
  String lastSeenAgo(String ago) {
    return 'Last seen $ago';
  }

  @override
  String get statusStolen => 'Stolen';

  @override
  String get unassignedDriver => 'Unassigned';

  @override
  String speedValue(String speed) {
    return '$speed km/h';
  }

  @override
  String get noValue => '—';

  @override
  String get vehiclesTitle => 'Vehicles';

  @override
  String vehiclesCount(int count) {
    return '$count vehicles';
  }

  @override
  String get vehiclesSearchHint => 'Search by plate or name';

  @override
  String get vehiclesEmptyTitle => 'No vehicles yet';

  @override
  String get vehiclesEmptyBody =>
      'Vehicles are added and edited on the web platform.';

  @override
  String get vehiclesNoResults => 'No vehicles';

  @override
  String get clearSearch => 'Clear search';

  @override
  String vehiclesTruncated(int count) {
    return 'Showing the first $count vehicles.';
  }

  @override
  String get vehiclesLoadError => 'We could not load the vehicles.';

  @override
  String get mapSearchHint => 'Search by plate or name';

  @override
  String get mapFilterEmpty => 'No vehicles in this state';

  @override
  String get mapNoPositions => 'No vehicle positions yet.';

  @override
  String get mapReconnecting => 'Reconnecting…';

  @override
  String get speedLabel => 'Speed';

  @override
  String get ignitionLabel => 'Ignition';

  @override
  String get ignitionOn => 'On';

  @override
  String get ignitionOff => 'Off';

  @override
  String get lastUpdateLabel => 'Last update';

  @override
  String get detailsButton => 'Details';

  @override
  String get followButton => 'Follow';

  @override
  String get closeCard => 'Close';

  @override
  String get lastSeenLabel => 'Last seen';

  @override
  String get gpsLabel => 'GPS';

  @override
  String get gpsStrong => 'Strong';

  @override
  String get gpsWeak => 'Weak';

  @override
  String get gpsNone => 'None';

  @override
  String gpsSatellites(String quality, int count) {
    return '$quality · $count satellites';
  }

  @override
  String get odometerLabel => 'Odometer';

  @override
  String odometerValue(String km) {
    return '$km km';
  }

  @override
  String get driverLabel => 'Driver';

  @override
  String get callDriver => 'Call the driver';

  @override
  String get deviceLabel => 'Device';

  @override
  String get deviceOnline => 'Online';

  @override
  String get deviceOffline => 'Offline';

  @override
  String get noDevice => 'No device installed';

  @override
  String get noOpenIncident => 'No open incident on this vehicle';

  @override
  String get linkTrips => 'Trips';

  @override
  String get linkAlerts => 'Alerts';

  @override
  String get linkGeofences => 'Zones';

  @override
  String get linkMonitoring => 'Monitoring';

  @override
  String vehicleOfflineNotice(String ago) {
    return 'Vehicle offline — last seen $ago';
  }

  @override
  String get detailsLoadError => 'We could not load the vehicle.';

  @override
  String get mapShowAll => 'Show all vehicles';

  @override
  String get alertsTitle => 'Alerts';

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String get tabAll => 'All';

  @override
  String get tabCritical => 'Critical';

  @override
  String get tabUnread => 'Unread';

  @override
  String get today => 'Today';

  @override
  String get alertsEmpty => 'No alerts';

  @override
  String get alertsAllRead => 'All read';

  @override
  String get alertsLoadError => 'We could not load the alerts.';

  @override
  String get alertStatusNew => 'New';

  @override
  String get alertStatusAcknowledged => 'Acknowledged';

  @override
  String get alertStatusIncident => 'In an incident';

  @override
  String get alertStatusResolved => 'Resolved';

  @override
  String get alertStatusCleared => 'Cleared · needs review';

  @override
  String get unreadLabel => 'Unread';

  @override
  String get alertNotAvailable => 'This alert is not available';

  @override
  String get alertNotAvailableBody =>
      'It may belong to another company or have been deleted.';

  @override
  String get locationUnavailable => 'Location not available';

  @override
  String get factVehicle => 'Vehicle';

  @override
  String get factDriver => 'Driver';

  @override
  String get factSpeedAtTime => 'Speed at the time';

  @override
  String get factRepeat => 'Repeats';

  @override
  String get factStatus => 'Status';

  @override
  String repeatValue(int count) {
    return '×$count';
  }

  @override
  String incidentNumber(String number) {
    return 'Incident $number';
  }

  @override
  String get openVehicle => 'Open the vehicle';

  @override
  String get callMonitoringButton => 'Call monitoring';

  @override
  String alertsShowingCache(String time) {
    return 'Showing last data · $time';
  }

  @override
  String get tripsTitle => 'Trips';

  @override
  String get periodToday => 'Today';

  @override
  String get periodYesterday => 'Yesterday';

  @override
  String get periodWeek => '7 days';

  @override
  String get periodCustom => 'Custom';

  @override
  String get summaryTrips => 'Trips';

  @override
  String get summaryDistance => 'Distance';

  @override
  String get summaryDriving => 'Driving time';

  @override
  String get tripsEmpty => 'No trips in this period';

  @override
  String get changePeriod => 'Change the period';

  @override
  String get tripsLoadError => 'We could not load the trips.';

  @override
  String get tripStart => 'Start';

  @override
  String get tripEnd => 'End';

  @override
  String distanceValue(String km) {
    return '$km km';
  }

  @override
  String minutesValue(int minutes) {
    return '$minutes min';
  }

  @override
  String get routeDistance => 'Distance';

  @override
  String get routeDuration => 'Duration';

  @override
  String get routeMaxSpeed => 'Max speed';

  @override
  String get routeStops => 'Stops';

  @override
  String get routeNeedsConnection => 'The route needs a connection';

  @override
  String get routeLoadError => 'We could not load the route.';

  @override
  String get routeNoPoints => 'No points were recorded for this trip.';

  @override
  String get routeSimplified => 'The route is long and is shown simplified.';

  @override
  String get playLabel => 'Play';

  @override
  String get pauseLabel => 'Pause';

  @override
  String playbackSpeed(int speed) {
    return 'Playback speed ×$speed';
  }

  @override
  String routeTitle(String number) {
    return 'Trip $number';
  }

  @override
  String get drivingEventSpeeding => 'Speeding';

  @override
  String get drivingEventBraking => 'Harsh braking';

  @override
  String get drivingEventAcceleration => 'Harsh acceleration';

  @override
  String get drivingEventCornering => 'Harsh cornering';

  @override
  String get incidentsTitle => 'Incidents';

  @override
  String get incidentsTabAll => 'All';

  @override
  String get incidentsTabOpen => 'Open';

  @override
  String get incidentsTabClosed => 'Closed';

  @override
  String get incidentsSectionOpen => 'Open';

  @override
  String get incidentsSectionRecent => 'Recent';

  @override
  String get incidentsEmpty => 'No incidents';

  @override
  String get incidentsEmptyBody =>
      'Any incident opened on your vehicles will show here.';

  @override
  String get incidentsLoadError => 'Could not load';

  @override
  String get incidentTypeTheft => 'Theft';

  @override
  String get incidentResponsible => 'Handled by';

  @override
  String get awaitingClaim => 'Waiting to be picked up';

  @override
  String get monitoringCentre => 'Monitoring centre';

  @override
  String get progressTitle => 'Progress';

  @override
  String get eventsTitle => 'Key events';

  @override
  String get incidentClosedNotice =>
      'The incident is closed. Contact monitoring if you need anything.';

  @override
  String get messagesUnavailable =>
      'Messages with monitoring are not available in the app yet. Call monitoring.';

  @override
  String get incidentNotAvailable => 'This incident is not available';

  @override
  String get eventCreated => 'Incident opened';

  @override
  String get eventClaimed => 'Picked up by monitoring';

  @override
  String get eventVerified => 'Verified';

  @override
  String get eventWorkStarted => 'Work started';

  @override
  String get eventEscalated => 'Escalated';

  @override
  String get eventActionRequested => 'Action requested';

  @override
  String get eventActionApproved => 'Action approved';

  @override
  String get eventActionRejected => 'Action rejected';

  @override
  String get eventActionExecuted => 'Action carried out';

  @override
  String get eventResolved => 'Resolved';

  @override
  String get eventClosed => 'Closed';

  @override
  String get eventFalsePositive => 'False alarm';

  @override
  String get eventReopened => 'Reopened';

  @override
  String get eventStatusChanged => 'Status changed';

  @override
  String get sensitiveActions => 'Sensitive actions (as your role allows)';

  @override
  String get sensitiveNote =>
      'Sensitive actions need your password again and are followed by monitoring.';

  @override
  String get theftReportButton => 'Report a theft (theft mode)';

  @override
  String get theftActiveButton => 'Theft mode active';

  @override
  String theftSinceMinutes(int count) {
    return 'Reported stolen $count min ago';
  }

  @override
  String theftSinceHours(int count) {
    return 'Reported stolen $count h ago';
  }

  @override
  String get theftSinceUnknown => 'Reported stolen';

  @override
  String get liveBadge => 'Live';

  @override
  String get monitoringFollowing => 'Monitoring is following';

  @override
  String get placeLabel => 'Place';

  @override
  String get placeUnknown => 'Unknown';

  @override
  String get openIncidentButton => 'Open the incident';

  @override
  String get cancelTheft => 'End theft mode';

  @override
  String get theftEnded => 'Theft mode ended.';

  @override
  String theftStep(int step, String plate) {
    return 'Step $step of 3 · $plate';
  }

  @override
  String get theftIntro =>
      'Monitoring follows the vehicle live and its position updates faster.';

  @override
  String get theftReasonTitle => 'What happened?';

  @override
  String get reasonNotInPlace => 'The vehicle is not where it should be';

  @override
  String get reasonDriverReported => 'The driver reported it';

  @override
  String get reasonSuspicious => 'Suspicious movement';

  @override
  String get reasonOther => 'Another reason';

  @override
  String get theftDetails => 'Details';

  @override
  String get theftDetailsRequired => 'Write at least 10 characters';

  @override
  String get theftIncidentTitle => 'Link the incident';

  @override
  String get theftNewIncident => 'Open a new theft incident';

  @override
  String get theftLinkIncident => 'Link to an open incident';

  @override
  String get confirmIdentity => 'Confirm it is you';

  @override
  String get theftActivate => 'Turn on theft mode';

  @override
  String get nextButton => 'Next';

  @override
  String get pleaseWait => 'One moment…';

  @override
  String get wrongPassword => 'The password is incorrect.';

  @override
  String wrongPasswordLeft(int count) {
    return 'The password is incorrect. $count attempts left.';
  }

  @override
  String get reauthLocked =>
      'Too many attempts. Call monitoring or try again later.';

  @override
  String get reauthFailed => 'We could not check it. Try again.';

  @override
  String get theftOffline =>
      'Turning it on needs a connection. Call monitoring directly.';

  @override
  String get theftNotAllowed => 'You are not allowed to do this.';

  @override
  String get theftActivated =>
      'Theft mode is on. The monitoring centre has started following.';

  @override
  String get theftUncertain =>
      'No clear answer arrived. We are checking the vehicle before any new attempt.';

  @override
  String get theftCancelTitle => 'End theft mode';

  @override
  String get endRecovered => 'We recovered the vehicle';

  @override
  String get endFalseReport => 'False report';

  @override
  String get endOther => 'Another reason';

  @override
  String get theftCancelled =>
      'Theft mode ended. The incident stays with monitoring.';

  @override
  String get cancelNeedsConnection => 'Ending the mode needs a connection';

  @override
  String get commandsTitle => 'Vehicle commands';

  @override
  String get requestCommand => 'Request a command';

  @override
  String get currentRequest => 'Current request';

  @override
  String get previousRequests => 'Previous';

  @override
  String get commandsEmpty => 'No commands';

  @override
  String get commandsFooter =>
      'Sensitive commands wait for the monitoring centre to approve and run once the vehicle stops.';

  @override
  String get cmdPendingApproval => 'Waiting for approval';

  @override
  String get cmdApproved => 'Approved';

  @override
  String get cmdQueued => 'Queued';

  @override
  String get cmdSent => 'Sent';

  @override
  String get cmdAcknowledged => 'Received';

  @override
  String get cmdCompleted => 'Done';

  @override
  String get cmdRejected => 'Rejected';

  @override
  String get cmdFailed => 'Failed';

  @override
  String get cmdTimeout => 'Timed out';

  @override
  String get cmdCancelled => 'Cancelled';

  @override
  String get cmdUnknown => 'Unknown';

  @override
  String waitingStop(String speed) {
    return 'Waiting for the vehicle to stop ($speed km/h)';
  }

  @override
  String commandStep(int step, int total, String plate) {
    return 'Step $step of $total · $plate';
  }

  @override
  String get chooseCommand => 'Choose the command';

  @override
  String get tagImmediate => 'Immediate';

  @override
  String get tagNoApproval => 'No approval';

  @override
  String get tagSensitive => 'Sensitive';

  @override
  String get tagApproval => 'Monitoring approves';

  @override
  String get tagWhenStopped => 'When stopped';

  @override
  String get openRequestExists => 'A request is in progress';

  @override
  String get reasonAndWarnings => 'Reason and warnings';

  @override
  String get movingWarning =>
      'The vehicle is moving. The command runs only once it stops.';

  @override
  String get approvalWarning =>
      'The command needs the monitoring centre to approve it.';

  @override
  String get speedNow => 'Speed now';

  @override
  String get executionLabel => 'Runs';

  @override
  String get whenSpeedBelow => 'When speed < 5 km/h';

  @override
  String get immediately => 'Immediately';

  @override
  String get reasonLabel => 'Reason';

  @override
  String get reasonHint => 'Why do you need this command?';

  @override
  String get reasonLength => 'The reason must be 10 to 500 characters';

  @override
  String get sendRequest => 'Send the request';

  @override
  String get commandSent =>
      'The request was sent. Follow its status on the vehicle commands screen.';

  @override
  String get commandNeedsConnection => 'Sending a command needs a connection';

  @override
  String get commandNotSupported =>
      'The vehicle device does not support this command.';

  @override
  String get commandNotAllowed =>
      'The company policy or your permissions do not allow this command.';

  @override
  String get commandRecentSignIn =>
      'This command needs a recent sign-in. Sign out and sign in again.';

  @override
  String get commandUncertain =>
      'No clear answer arrived. The request may have been sent. Check the list before sending again.';

  @override
  String get resendSame => 'Resend the same request';

  @override
  String get discardRequest => 'Discard';

  @override
  String get noCommandsAvailable =>
      'No commands are available for this vehicle.';

  @override
  String get commandRequestedAt => 'Requested';

  @override
  String get commandQueuedAt => 'Queued';

  @override
  String get commandSentAt => 'Sent to the device';

  @override
  String get commandAckAt => 'Received by the device';

  @override
  String get commandFinishedAt => 'Finished';

  @override
  String get commandResult => 'Result';

  @override
  String get linkCommands => 'Commands';

  @override
  String commandFor(String plate) {
    return 'For $plate';
  }

  @override
  String get loadMore => 'Show more';

  @override
  String get commandDetails => 'Request details';

  @override
  String commandReasonShown(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get commandsNoAccess => 'You may not see this vehicle\'s commands.';

  @override
  String get stageOverdue => 'Overdue';

  @override
  String get stageDue => 'Due';

  @override
  String get stageUpcoming => 'Upcoming';

  @override
  String wasDueAtKm(String km) {
    return 'Was due at $km km';
  }

  @override
  String wasDueOn(String date) {
    return 'Was due $date';
  }

  @override
  String dueAtKm(String km) {
    return 'Due at $km km';
  }

  @override
  String dueOn(String date) {
    return 'Due $date';
  }

  @override
  String get emptyOverdue => 'No overdue maintenance';

  @override
  String get emptyDue => 'No maintenance due';

  @override
  String get emptyUpcoming => 'No upcoming maintenance';

  @override
  String get expiringDocuments => 'Documents expiring soon';

  @override
  String get driverLicence => 'Driver licence';

  @override
  String get maintenancePartial =>
      'Not every vehicle\'s maintenance could be read. Pull to refresh.';

  @override
  String get maintenanceLoadError => 'The maintenance could not be loaded.';

  @override
  String zonesHeader(String name) {
    return '$name · Zones';
  }

  @override
  String get linkedZones => 'Linked zones';

  @override
  String zonesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zones',
      one: '1 zone',
      zero: 'No zones',
    );
    return '$_temp0';
  }

  @override
  String get zonesEmpty => 'This vehicle has no zones';

  @override
  String get zonesEmptyBody =>
      'Zones are created and linked on the web dashboard by the company admin.';

  @override
  String get zonesError => 'The zones could not be loaded.';

  @override
  String get zoneInside => 'Inside';

  @override
  String get zoneOutside => 'Outside';

  @override
  String get zoneUnknown => 'Unknown';

  @override
  String zoneCircle(String size) {
    return 'Circle $size';
  }

  @override
  String get zonePolygon => 'Polygon';

  @override
  String metres(String value) {
    return '$value m';
  }

  @override
  String kilometres(String value) {
    return '$value km';
  }

  @override
  String get triggerEntry => 'Alert on entry';

  @override
  String get triggerExit => 'Alert on exit';

  @override
  String get triggerBoth => 'Entry and exit';

  @override
  String get triggerStay => 'Dwell';

  @override
  String get zoneNoRules => 'No rules';

  @override
  String get zoneScheduled => 'Set hours';

  @override
  String get zoneCritical => 'Critical';

  @override
  String get recentCrossings => 'Recent entries and exits';

  @override
  String enteredZone(String name) {
    return 'Entered $name';
  }

  @override
  String exitedZone(String name) {
    return 'Left $name';
  }

  @override
  String stayedZone(String name) {
    return 'Stayed in $name';
  }

  @override
  String get noCrossings => 'No entries or exits in the last 7 days';

  @override
  String get unknownZoneName => 'Zone';

  @override
  String get editButton => 'Edit';

  @override
  String get saveButton => 'Save';

  @override
  String get fullNameLabel => 'Name';

  @override
  String get phoneLabel => 'Phone';

  @override
  String get companyLabel => 'Company';

  @override
  String get roleLabel => 'Role';

  @override
  String get nameLength => 'The name must be 2 to 60 characters';

  @override
  String get phoneInvalid =>
      'This phone number is not valid. Example: 0933 507 112';

  @override
  String get profileAdminNote =>
      'Only an administrator can change the e-mail, company and role.';

  @override
  String get profileSaved => 'Profile saved';

  @override
  String get profileLoadError => 'The profile could not be loaded.';

  @override
  String get profileOffline => 'Editing needs a connection.';

  @override
  String get profileNotEditable =>
      'The profile cannot be edited yet. Activate your account first.';

  @override
  String get roleCompanyAdmin => 'Company admin';

  @override
  String get roleFleetManager => 'Fleet manager';

  @override
  String get appearanceLabel => 'Appearance';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSystem => 'System';

  @override
  String get languageDeviceNote =>
      'The direction changes at once. The language is kept on this device.';

  @override
  String get notifySettingsSubtitle => 'Theft, incidents, commands and alerts';

  @override
  String get notifyTheft => 'Theft';

  @override
  String get notifyTheftHint => 'When theft mode starts on a vehicle';

  @override
  String get notifyIncidents => 'Incidents';

  @override
  String get notifyIncidentsHint =>
      'New, assigned, escalated or reopened incidents';

  @override
  String get notifyCommands => 'Commands';

  @override
  String get notifyCommandsHint => 'When a vehicle command changes status';

  @override
  String get notifyAlerts => 'Alerts';

  @override
  String get notifyAlertsHint => 'Alerts detected on your vehicles';

  @override
  String get notifyMinSeverity => 'Lowest severity';

  @override
  String get notifySeverityLow => 'Low';

  @override
  String get notifySeverityMedium => 'Medium';

  @override
  String get notifySeverityHigh => 'High';

  @override
  String get notifySeverityCritical => 'Critical';

  @override
  String get notifyBlockedByPhone =>
      'Notifications are turned off for Eshara in your phone\'s settings.';

  @override
  String get notifySaveFailed => 'Your change wasn\'t saved. Try again.';

  @override
  String get notifyTestButton => 'Send a test notification';

  @override
  String get notifyTestSent => 'Sent. It should reach your phone in a moment.';

  @override
  String get notifyTestDryRun =>
      'The server is in test mode, so no notification will reach your phone.';

  @override
  String get notifyTestNoDevice =>
      'This phone isn\'t registered yet. Try again in a moment.';

  @override
  String get notifyTestFailed =>
      'The test notification wasn\'t sent. Try again.';

  @override
  String get securityTitle => 'Security';

  @override
  String get securitySubtitle => 'Password, authenticator app, sessions';

  @override
  String get changePasswordTitle => 'Change password';

  @override
  String get currentPasswordLabel => 'Current password';

  @override
  String get ruleLength => 'At least 12 characters';

  @override
  String get ruleCase => 'Upper and lower case';

  @override
  String get ruleDigit => 'A digit';

  @override
  String get ruleSymbol => 'A symbol';

  @override
  String get currentPasswordRequired => 'Type your current password';

  @override
  String get currentPasswordInvalid => 'The current password is not correct';

  @override
  String get passwordRateLimited => 'Too many tries. Try again later.';

  @override
  String get passwordWeak => 'The password does not meet the rules';

  @override
  String get passwordSame =>
      'The new password must differ from the current one';

  @override
  String get passwordHistory =>
      'You used this password before. Choose a new one.';

  @override
  String get passwordChanged =>
      'Password changed. Your other devices were signed out.';

  @override
  String get passwordOffline => 'Changing the password needs a connection.';

  @override
  String get changePasswordButton => 'Change password';

  @override
  String get appVersionLabel => 'App version';

  @override
  String get lastDataUpdate => 'Last data update';

  @override
  String get notYet => 'Not yet';

  @override
  String get monitoringAllDay => 'Monitoring centre 24/7';

  @override
  String get supportLabel => 'Support';

  @override
  String get licencesLabel => 'Open-source licences';

  @override
  String get sessionsTitle => 'Active sessions';

  @override
  String get thisDevice => 'This device';

  @override
  String get otherSession => 'Session on another device';

  @override
  String sessionStarted(String time) {
    return 'Started $time';
  }

  @override
  String sessionLastActive(String time) {
    return 'Last active $time';
  }

  @override
  String get sessionCurrent => 'Current';

  @override
  String get sessionConnected => 'Connected now';

  @override
  String get endSession => 'End';

  @override
  String get endSessionTitle => 'End this session?';

  @override
  String get endSessionBody => 'The other device is signed out at once.';

  @override
  String get sessionsError => 'The sessions could not be loaded.';

  @override
  String get sessionEndFailed => 'The session could not be ended. Try again.';

  @override
  String get sessionEndNotAllowed => 'You may not end this session.';

  @override
  String get sessionsOneAtATime =>
      'The account has one session at a time: signing in on another device signs the first one out.';

  @override
  String get signOutEverywhere => 'Sign out of all devices';

  @override
  String get signOutEverywhereTitle => 'Sign out of all devices?';

  @override
  String get signOutEverywhereBody =>
      'Every session of your account ends, this device included, and you return to the sign-in screen.';

  @override
  String get signOutEverywhereConfirm => 'Sign out everywhere';

  @override
  String get signOutEverywhereFailed =>
      'The server did not confirm, so the sessions did not end. Try again.';

  @override
  String get actionNeedsConnection => 'This needs a connection.';

  @override
  String get homeVehiclesUnit => 'vehicles';

  @override
  String homeMovingNow(int count) {
    return '$count moving now';
  }

  @override
  String get homeNoneMoving => 'No vehicle is moving now';

  @override
  String get pulseAlerts => 'Open alerts';

  @override
  String get pulseIncidents => 'Open incidents';

  @override
  String get pulseMaintenance => 'Overdue service';

  @override
  String get homeLiveMap => 'Live map';

  @override
  String get openMap => 'Open map';

  @override
  String get onTheRoad => 'On the road now';

  @override
  String mapUpdated(String time) {
    return 'Updated $time';
  }

  @override
  String get homeMonitoringBody => 'The monitoring team is on call';

  @override
  String get callShort => 'Call';

  @override
  String get homeNoPositions => 'No positions yet';

  @override
  String get speedUnit => 'km/h';

  @override
  String get themeDeviceNote =>
      'Applied at once and kept on this device. «System» follows the phone.';

  @override
  String get vehicleAlertsTitle => 'Vehicle alerts';

  @override
  String get vehicleAlertsEmpty =>
      'No alerts for this vehicle in the last 30 days';

  @override
  String get filtersTitle => 'Filters';

  @override
  String get filtersStatus => 'State';

  @override
  String get filtersGroup => 'Group';

  @override
  String get filtersBranch => 'Branch';

  @override
  String filtersShow(int count) {
    return 'Show $count vehicles';
  }

  @override
  String get filtersClear => 'Clear all';

  @override
  String get filtersClearAction => 'Clear filters';

  @override
  String get mapMyLocation => 'My location';

  @override
  String get mapYouAreHere => 'Your location';

  @override
  String get locationDenied =>
      'We can\'t find your location because location permission is denied. Turn it on in the phone\'s settings.';

  @override
  String get locationServiceOff =>
      'Location is turned off on this phone. Turn it on and try again.';

  @override
  String get locationOpenSettings => 'Open settings';

  @override
  String get locationFixFailed =>
      'We couldn\'t get your location right now. Try again.';

  @override
  String get offlineMapsTitle => 'Offline maps';

  @override
  String get offlineMapsIntro =>
      'Download a country\'s map once and the map works with no internet.';

  @override
  String get offlineMapsNone => 'No map downloaded';

  @override
  String get offlineMapsWifiOnly => 'Download on Wi-Fi only';

  @override
  String get offlineMapsWifiOnlyNote =>
      'Maps are hundreds of MB. Updates also download on their own on Wi-Fi.';

  @override
  String offlineMapsInstalled(Object version) {
    return 'Installed · $version';
  }

  @override
  String offlineMapsDataDate(Object date) {
    return 'Map data from $date';
  }

  @override
  String get offlineMapsUpdateAvailable => 'A new version is available';

  @override
  String get offlineMapsDownload => 'Download';

  @override
  String get offlineMapsUpdate => 'Update';

  @override
  String get offlineMapsResume => 'Resume';

  @override
  String get offlineMapsStop => 'Stop';

  @override
  String get offlineMapsDelete => 'Delete';

  @override
  String offlineMapsDeleteTitle(Object name) {
    return 'Delete the $name map?';
  }

  @override
  String get offlineMapsDeleteBody =>
      'The streets disappear from the maps until you download it again.';

  @override
  String offlineMapsSizeMb(Object value) {
    return '$value MB';
  }

  @override
  String offlineMapsSizeGb(Object value) {
    return '$value GB';
  }

  @override
  String offlineMapsProgress(Object received, Object total) {
    return '$received of $total';
  }

  @override
  String offlineMapsPaused(Object received, Object total) {
    return 'Paused at $received of $total';
  }

  @override
  String get offlineMapsStageStyle => 'Preparing the map style…';

  @override
  String get offlineMapsStageTiles => 'Downloading the map…';

  @override
  String get offlineMapsStageVerifying => 'Checking the file…';

  @override
  String get offlineMapsStageInstalling => 'Installing the map…';

  @override
  String offlineMapsConfirmTitle(Object name) {
    return 'Download the $name map';
  }

  @override
  String offlineMapsConfirmBody(Object size) {
    return 'The file is $size. While it updates, keep about twice that free on the phone.';
  }

  @override
  String get offlineMapsNeedsWifi =>
      'You\'re not on Wi-Fi. Download over mobile data?';

  @override
  String get offlineMapsUseData => 'Use mobile data';

  @override
  String get offlineMapsOffline =>
      'No connection. Installed maps still work; downloading needs the internet.';

  @override
  String get offlineMapsBusy =>
      'Another map is downloading. Wait for it to finish.';

  @override
  String get offlineMapsEmpty => 'No maps are published yet.';

  @override
  String get offlineMapsForbidden => 'Your account can\'t use the maps.';

  @override
  String get offlineMapsLoadFailed => 'We couldn\'t load the list of maps.';

  @override
  String get offlineMapsErrorInterrupted =>
      'The download was cut. Tap Resume to continue where it stopped.';

  @override
  String get offlineMapsErrorChecksum =>
      'The file arrived damaged and was deleted. Download it again.';

  @override
  String get offlineMapsErrorNoSpace =>
      'There isn\'t enough free space on the phone.';

  @override
  String get offlineMapsErrorFormat =>
      'This version of the app can\'t read the published map. Update the app.';

  @override
  String get offlineMapsErrorNoStyle =>
      'The map style isn\'t published on the server yet. Try later.';

  @override
  String get offlineMapsErrorNotPublished => 'This map is no longer published.';

  @override
  String get offlineMapsNoMapPrompt =>
      'The street map isn\'t on this phone yet';

  @override
  String get totpTitle => 'Authenticator code';

  @override
  String get totpBody =>
      'Open the authenticator app on your phone and enter the 6-digit code shown for your Eshara account.';

  @override
  String get totpCodeLabel => '6-digit authenticator code';

  @override
  String get totpLostPhone => 'Lost your phone? Use a recovery code';

  @override
  String get totpUseApp => 'Use the authenticator code';

  @override
  String get recoveryCodeLabel => 'Recovery code';

  @override
  String get recoveryCodeBody =>
      'Enter one of the recovery codes you saved when you linked the app. Each code works once.';

  @override
  String get codeErrorWrongTotp =>
      'The code is wrong or was already used. Wait for the next code in the app and try again.';

  @override
  String get codeErrorWrongRecovery =>
      'The recovery code is wrong or was already used.';

  @override
  String codeAttemptsLeft(int count) {
    return 'Attempts left: $count';
  }

  @override
  String codeErrorTotpLocked(String time) {
    return 'Too many wrong codes. Entry is blocked until $time.';
  }

  @override
  String get codeErrorRecoveryFormat =>
      'Enter the recovery code as you saved it (20 characters at most).';

  @override
  String get codeErrorTotpUnreadable =>
      'The authenticator settings of this account cannot be read. Ask your system administrator to reset the app.';

  @override
  String get totpSetupTitle => 'Link an authenticator app';

  @override
  String get totpSetupRequiredBody =>
      'Your account needs an authenticator app. Scan the code with an app such as Google Authenticator or Microsoft Authenticator; the account shows as Eshara.';

  @override
  String get totpSetupBody =>
      'Scan the code with an authenticator app such as Google Authenticator or Microsoft Authenticator; the account shows as Eshara.';

  @override
  String get totpQrLabel => 'QR code to link the authenticator app';

  @override
  String get totpOpenApp => 'Open in authenticator app';

  @override
  String get totpOpenAppHint =>
      'You can\'t scan the code with this same phone, so open the app directly from here.';

  @override
  String get totpNoApp =>
      'No authenticator app was found on this phone. Install one or type the key by hand.';

  @override
  String get totpManualKey => 'Or type this key into the app by hand';

  @override
  String get copyAction => 'Copy';

  @override
  String get copiedMessage => 'Copied';

  @override
  String totpSetupExpiresIn(String time) {
    return 'The link expires in $time';
  }

  @override
  String get totpSetupExpired =>
      'The 10 minutes to link the app have passed. Start again.';

  @override
  String get totpRestart => 'Start again';

  @override
  String get totpSetupCodeLabel => 'Enter the first code the app shows';

  @override
  String get totpConfirm => 'Confirm';

  @override
  String get recoveryCodesTitle => 'Recovery codes';

  @override
  String get recoveryCodesWarning =>
      'These codes are shown only once. Keep them somewhere safe: if you lose your phone you sign in with one of them, and each code works once.';

  @override
  String get recoveryCodesCopy => 'Copy codes';

  @override
  String get recoveryCodesSave => 'Save as a text file';

  @override
  String get recoveryCodesSaved => 'I saved them somewhere safe';

  @override
  String get recoveryCodesContinue => 'Continue';

  @override
  String get recoveryCodesFileTitle =>
      'Eshara recovery codes. Each code works once.';

  @override
  String get recoveryUsedTitle => 'You signed in with a recovery code';

  @override
  String get recoveryUsedBody =>
      'If you have a new phone, link it to the authenticator from the security settings. If you run out of codes, a super admin can reset the app for you.';

  @override
  String get recoveryUsedLink => 'Link the phone now';

  @override
  String get later => 'Later';

  @override
  String get mfaTitle => 'Authenticator app';

  @override
  String get mfaOn => 'On';

  @override
  String get mfaOff => 'Off';

  @override
  String mfaEnabledSince(String date) {
    return 'On since $date';
  }

  @override
  String get mfaOffBody =>
      'When it is on, signing in asks for a code from the authenticator app on your phone.';

  @override
  String get mfaRequiredNote =>
      'Your role needs the authenticator app, so it cannot be turned off.';

  @override
  String mfaCodesLeft(int count) {
    return 'Recovery codes left: $count';
  }

  @override
  String get mfaCodesLow =>
      'Only a few recovery codes are left. Create new ones.';

  @override
  String get mfaSetupPending => 'A link was started and not confirmed yet.';

  @override
  String get mfaEnable => 'Turn on the authenticator app';

  @override
  String get mfaChangePhone => 'Link a new phone';

  @override
  String get mfaNewCodes => 'New recovery codes';

  @override
  String get mfaDisable => 'Turn off the authenticator app';

  @override
  String get mfaLoadError => 'The authenticator status could not be loaded.';

  @override
  String get mfaEnableBody => 'Enter your password to continue.';

  @override
  String get mfaChangePhoneBody =>
      'The current app keeps working until you confirm the new phone.';

  @override
  String get mfaNewCodesBody => 'The old codes stop working at once.';

  @override
  String get mfaDisableBody => 'Signing in goes back to the password alone.';

  @override
  String get mfaContinue => 'Continue';

  @override
  String get mfaEnabledDone => 'The authenticator app is on.';

  @override
  String get mfaDisabledDone => 'The authenticator app is off.';

  @override
  String get mfaCodesDone => 'New recovery codes were created.';

  @override
  String mfaPasswordLocked(String time) {
    return 'Too many wrong passwords. Try again after $time.';
  }

  @override
  String get mfaStateChanged =>
      'The authenticator status changed, so the page was refreshed.';

  @override
  String get sessionUnknownDevice => 'Unknown device';

  @override
  String sessionAppVersion(String version) {
    return 'App $version';
  }

  @override
  String get inboxMarkAllRead => 'Mark all read';

  @override
  String get inboxAll => 'All';

  @override
  String inboxUnread(int count) {
    return 'Unread ($count)';
  }

  @override
  String get inboxEmpty => 'No notifications yet';

  @override
  String get inboxNoUnread => 'No unread notifications';

  @override
  String get deviceBatteryLabel => 'Device battery';

  @override
  String get gsmLabel => 'GSM signal';

  @override
  String get supplyVoltageLabel => 'Vehicle voltage';

  @override
  String percentValue(int value) {
    return '$value%';
  }

  @override
  String voltValue(String value) {
    return '$value V';
  }
}
