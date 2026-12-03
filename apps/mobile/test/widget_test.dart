import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partyplay/app/app.dart';
import 'package:partyplay/app/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ui_kit/ui_kit.dart';

Future<void> pumpApp(WidgetTester tester,
    {Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(p),
      feedbackServiceProvider.overrideWithValue(SilentFeedbackService()),
    ],
    child: const PartyPlayApp(),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('unsupported system locale falls back to Korean', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('fr')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await pumpApp(tester);
    expect(find.text('PartyPlay'), findsOneWidget);
    expect(find.text(keepAll('모두 함께, 한 자리에서')), findsOneWidget);
  });

  testWidgets('saved locale is applied', (tester) async {
    await pumpApp(tester, prefs: {'settings.locale': 'en'});
    final ctx = tester.element(find.text('PartyPlay'));
    expect(Localizations.localeOf(ctx).languageCode, 'en');
  });
}
