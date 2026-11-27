import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/services/app_update_service.dart';
import 'core/l10n/strings.dart';
import 'core/store/app_store.dart';
import 'core/theme/app_theme.dart';
import 'features/exam/exam_page.dart';
import 'features/glossary/glossary_page.dart';
import 'features/home/home_page.dart';
import 'features/learn/learn_pages.dart';
import 'features/onboarding/onboarding_page.dart';
import 'features/paywall/paywall_page.dart';
import 'core/services/ads_service.dart';
import 'core/services/purchase_service.dart';
import 'features/practice/practice_page.dart';
import 'features/progress/progress_page.dart';
import 'features/quiz/quiz_page.dart';
import 'features/settings/about_page.dart';
import 'features/settings/settings_page.dart';
import 'features/splash/splash_page.dart';
import 'features/testday/test_day_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final p = state.uri.path;
      final locked = p == '/quiz/weak' || p == '/quiz/challenge';
      if (locked && !ref.read(unlockedProvider)) return '/paywall';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => Shell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, _) => const HomePage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/practice', builder: (_, _) => const PracticePage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/words', builder: (_, _) => const GlossaryPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/progress', builder: (_, _) => const ProgressPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/settings', builder: (_, _) => const SettingsPage())]),
        ],
      ),
      GoRoute(path: '/part/:id', builder: (_, s) => PartPage(part: int.parse(s.pathParameters['id']!))),
      GoRoute(path: '/topic/:id', builder: (_, s) => TopicPage(topicId: s.pathParameters['id']!)),
      GoRoute(path: '/quiz/:kind', builder: (_, s) => QuizPage(kind: s.pathParameters['kind']!, arg: s.uri.queryParameters['id'])),
      GoRoute(path: '/gate', builder: (_, _) => const QuizPage(kind: 'gate')),
      GoRoute(path: '/exam', builder: (_, _) => const ExamPage()),
      GoRoute(path: '/testday', builder: (_, _) => const TestDayPage()),
      GoRoute(path: '/paywall', builder: (_, s) => PaywallPage(welcome: s.uri.queryParameters['welcome'] == '1')),
      GoRoute(path: '/about', builder: (_, _) => const AboutPage()),
    ],
  );
});

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appProvider);
    final mode = switch (s.themeCode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    return MaterialApp.router(
      onGenerateTitle: (c) => L.of(c)('app_name'),
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(routerProvider),
      themeMode: mode,
      theme: AppTheme.build(Brightness.light, lang: s.langCode),
      darkTheme: AppTheme.build(Brightness.dark, lang: s.langCode),
      locale: Locale(s.langCode),
      supportedLocales: [for (final (code, _) in L.languages) Locale(code)],
      localizationsDelegates: [
        ...GlobalMaterialLocalizations.delegates,
      ],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(s.textScale),
        ),
        child: child!,
      ),
    );
  }
}

/// Five-tab shell. Pressing back twice on the first tab exits the app.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> with WidgetsBindingObserver {
  DateTime? _lastBack;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) ref.read(proProvider.notifier).recheck();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Consent first, then ads. No-op without ad ids or for Pro users.
    Future.microtask(() => ref.read(adsGateProvider.notifier).start());
    WidgetsBinding.instance.addPostFrameCallback((_) => AppUpdateService.check(context));
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = widget.shell;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (s.currentIndex != 0) {
          s.goBranch(0);
          return;
        }
        final now = DateTime.now();
        if (_lastBack != null && now.difference(_lastBack!) < const Duration(seconds: 2)) {
          SystemNavigator.pop();
          return;
        }
        _lastBack = now;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(l('press_back'))));
      },
      child: Scaffold(
        body: Column(children: [Expanded(child: s), const AdBanner()]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: s.currentIndex,
          onDestinationSelected: (i) => s.goBranch(i, initialLocation: i == s.currentIndex),
          destinations: [
            NavigationDestination(icon: const Icon(Icons.route_outlined), selectedIcon: const Icon(Icons.route), label: l('nav_journey')),
            NavigationDestination(icon: const Icon(Icons.edit_note_outlined), selectedIcon: const Icon(Icons.edit_note), label: l('nav_practice')),
            NavigationDestination(icon: const Icon(Icons.translate_outlined), selectedIcon: const Icon(Icons.translate), label: l('nav_words')),
            NavigationDestination(icon: const Icon(Icons.insights_outlined), selectedIcon: const Icon(Icons.insights), label: l('nav_progress')),
            NavigationDestination(icon: const Icon(Icons.settings_outlined), selectedIcon: const Icon(Icons.settings), label: l('nav_settings')),
          ],
        ),
      ),
    );
  }
}

