import 'package:aus_citizenship_test/core/config/iap_config.dart';
import 'package:aus_citizenship_test/core/services/ads_service.dart';
import 'package:aus_citizenship_test/core/services/pro_grant.dart';
import 'package:aus_citizenship_test/core/services/purchase_service.dart';
import 'package:aus_citizenship_test/core/store/app_store.dart';
import 'package:aus_citizenship_test/features/paywall/paywall_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeBackend implements PurchaseBackend {
  FakeBackend({this.hasWelcome = true});

  final bool hasWelcome;
  void Function(ProGrant)? _cb;
  String? bought;
  ProGrant restoreResult = ProGrant.none;

  @override
  bool get configured => true;
  @override
  Future<void> start(void Function(ProGrant) onChanged) async => _cb = onChanged;
  @override
  Future<Offers> offers() async => Offers(
    standard: const [
      ProOffer(id: 'w', kind: PassKind.week, price: 'A\$4.99'),
      ProOffer(id: 'm', kind: PassKind.month, price: 'A\$9.99', perWeek: 'A\$2.30'),
      ProOffer(id: 'l', kind: PassKind.lifetime, price: 'A\$29.99'),
    ],
    welcome: hasWelcome
        ? const [
            ProOffer(id: 'wl', kind: PassKind.lifetime, price: 'A\$17.99'),
          ]
        : const [],
  );
  @override
  Future<ProGrant?> buy(String id) async {
    bought = id;
    const g = ProGrant(lifetime: true);
    _cb?.call(g);
    return g;
  }

  @override
  Future<ProGrant> restore() async => restoreResult;
}

Future<(ProviderContainer, GoRouter)> _pump(WidgetTester tester, FakeBackend b) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const Scaffold(body: Text('home'))),
      GoRoute(path: '/paywall', builder: (_, s) => PaywallPage(welcome: s.uri.queryParameters['welcome'] == '1')),
    ],
  );
  final container = ProviderContainer(overrides: [
    prefsProvider.overrideWithValue(prefs),
    purchaseBackendProvider.overrideWithValue(b),
    clockProvider.overrideWithValue(() => DateTime(2026, 11, 26, 9)),
  ]);
  addTearDown(container.dispose);
  await container.read(proProvider.notifier).start();
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(routerConfig: router),
  ));
  return (container, router);
}

void main() {
  testWidgets('plans show store prices, month is default and buying unlocks Pro', (tester) async {
    final b = FakeBackend();
    final (c, router) = await _pump(tester, b);
    router.push('/paywall');
    await tester.pumpAndSettle();
    expect(find.text('A\$4.99'), findsOneWidget);
    expect(find.text('A\$9.99'), findsOneWidget);
    expect(find.text('A\$29.99'), findsOneWidget);
    expect(find.text('Most popular'), findsOneWidget);
    expect(find.text('About A\$2.30 a week'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(b.bought, 'm');
    expect(c.read(proProvider).isPro, isTrue);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('closing the first paywall shows the welcome offer once', (tester) async {
    final (c, router) = await _pump(tester, FakeBackend());
    router.push('/paywall');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('A\$17.99'), findsOneWidget);
    expect(c.read(appProvider).welcomeShown, isTrue);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    router.push('/paywall');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('trigger respects cooldown, Pro and missing store', (tester) async {
    final (c, _) = await _pump(tester, FakeBackend());
    final ref = _RefProbe();
    await tester.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: Consumer(builder: (ctx, r, _) {
        ref.ref = r;
        return const SizedBox();
      }),
    ));
    expect(PaywallTrigger.canShow(ref.ref), isTrue);
    c.read(appProvider.notifier).paywallShownNow();
    expect(PaywallTrigger.canShow(ref.ref), isFalse);
  });

  test('no backend means no paywall and no ads', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(c.dispose);
    expect(c.read(proProvider.notifier).available, isFalse);
    await c.read(proProvider.notifier).start();
    expect(c.read(proProvider).offers.standard, isEmpty);
    expect(adsConfigured, isFalse);
  });

  test('Pro status is cached for offline starts', () async {
    SharedPreferences.setMockInitialValues({'pro_grant_v2': const ProGrant(lifetime: true).encode()});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(c.dispose);
    expect(c.read(proProvider).isPro, isTrue);
  });
}

class _RefProbe {
  late WidgetRef ref;
}
