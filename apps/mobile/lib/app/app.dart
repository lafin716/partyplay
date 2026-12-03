import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui_kit/ui_kit.dart';

import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'brand.dart';
import 'providers.dart';
import 'room/room_lifecycle.dart';
import 'router/router.dart';

/// Root widget: theme, localization (Korean default), feedback scope, router.
class PartyPlayApp extends ConsumerWidget {
  const PartyPlayApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final feedback = ref.watch(feedbackServiceProvider)
      ..soundEnabled = settings.soundOn
      ..hapticsEnabled = settings.hapticsOn;
    return MaterialApp.router(
      title: Brand.appName,
      debugShowCheckedModeBanner: false,
      theme: PpTheme.light(),
      darkTheme: PpTheme.dark(),
      locale: settings.localeCode == null ? null : Locale(settings.localeCode!),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Unsupported system locales fall back to Korean.
      localeResolutionCallback: (locale, supported) {
        for (final s in supported) {
          if (s.languageCode == locale?.languageCode) return s;
        }
        return const Locale('ko');
      },
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => RoomLifecycleObserver(
        child: PpFeedbackScope(
            service: feedback, child: child ?? const SizedBox()),
      ),
    );
  }
}
