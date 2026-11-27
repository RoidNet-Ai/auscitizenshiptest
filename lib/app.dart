import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' hide GlobalMaterialLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/strings.dart';
import 'core/store/app_store.dart';
import 'core/theme/app_theme.dart';
import 'features/exam/exam_page.dart';
import 'features/glossary/glossary_page.dart';
import 'features/home/home_page.dart';
import 'features/learn/learn_pages.dart';
import 'features/onboarding/onboarding_page.dart';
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
      theme: AppTheme.build(Brightness.light, arabic: s.isArabic),
      darkTheme: AppTheme.build(Brightness.dark, arabic: s.isArabic),
      locale: Locale(s.langCode),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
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
class Shell extends StatefulWidget {
  const Shell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  DateTime? _lastBack;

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
        body: s,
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

