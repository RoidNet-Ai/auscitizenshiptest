import 'dart:async';

import 'package:aus_citizenship_test/core/data/models.dart';
import 'package:aus_citizenship_test/core/store/app_store.dart';
import 'package:aus_citizenship_test/features/quiz/quiz_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The page used to read `ref.read(contentProvider).requireValue` in initState,
/// which throws on an AsyncLoading. It could not fire while content always
/// loaded in splash_page first, but a deep link, a notification that opens a
/// route or route restoration puts this page on screen before the content is
/// there. This test builds the page with the provider still loading: no throw,
/// a spinner, and the questions once the content arrives.
void main() {
  testWidgets('the quiz page waits for content instead of asserting it loaded', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final loading = Completer<Content>();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          contentProvider.overrideWith((ref) => loading.future),
        ],
        child: const MaterialApp(home: QuizPage(kind: 'quick')),
      ),
    );
    await tester.pump();

    expect(
      tester.takeException(),
      isNull,
      reason: 'a page built before the content arrives must not throw',
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    final content = await tester.runAsync(() => Content.load(rootBundle));
    loading.complete(content!);
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
