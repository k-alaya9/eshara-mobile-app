import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';

void main() {
  late AppHarness harness;

  setUp(() {
    harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
    harness.register();
  });

  testWidgets('a stored session opens home', (tester) async {
    harness.authRepository.restored = managerSession();

    await tester.pumpWidget(harness.app(route: routes.splash));
    await tester.pumpAndSettle();

    expect(currentRoute(), routes.home);

    await AppHarness.dispose(tester);
  });

  testWidgets('offline with saved data: retry, or open the last saved data', (
    tester,
  ) async {
    harness.authRepository.restoreFailure = const AppFailure(
      kind: FailureKind.network,
      message: 'offline',
    );
    harness.preferences.lastHomeKey = 'home:u1:7';
    await harness.cache.write(
      'home:u1:7',
      designSnapshot().toJson(),
      DateTime.now(),
    );

    await tester.pumpWidget(harness.app(route: routes.splash));
    await tester.pumpAndSettle();

    expect(find.text('لا يوجد اتصال بالإنترنت'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(find.text('إشارة'), findsOneWidget, reason: 'the product name');

    harness.online = false;
    await tester.tap(find.text('فتح آخر بيانات محفوظة'));
    await tester.pumpAndSettle();

    expect(currentRoute(), routes.home);
    expect(find.text('نقليات الشام'), findsOneWidget);
    expect(find.textContaining('لا يوجد اتصال'), findsOneWidget);

    await AppHarness.dispose(tester);
  });

  testWidgets('maintenance (503 GATEWAY-007) shows the maintenance state', (
    tester,
  ) async {
    harness.authRepository.restoreFailure = const AppFailure(
      kind: FailureKind.maintenance,
      message: 'maintenance',
      statusCode: 503,
      code: 'GATEWAY-007',
    );

    await tester.pumpWidget(harness.app(route: routes.splash));
    await tester.pumpAndSettle();

    expect(find.text('النظام تحت الصيانة'), findsOneWidget);
    expect(currentRoute(), routes.splash);

    await AppHarness.dispose(tester);
  });
}
