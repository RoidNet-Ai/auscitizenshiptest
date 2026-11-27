import 'package:aus_citizenship_test/app.dart';
import 'package:aus_citizenship_test/core/store/app_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('first run goes splash to onboarding', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [prefsProvider.overrideWithValue(prefs)],
          child: const App(),
        ),
      );
      await tester.pump();
      expect(find.text('Australian Citizenship Test'), findsOneWidget);
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      await tester.pump();
    });
    await tester.pumpAndSettle();
    expect(find.text('Learn what the book says'), findsOneWidget);
  });
}
