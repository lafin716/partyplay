import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partyplay/app/room/room_controller.dart';
import 'package:ui_kit/ui_kit.dart';

/// Sizes every screen is captured at (logical pixels, dpr 1).
const kShotSizes = <Size>[
  Size(360, 640),
  Size(393, 852),
  Size(412, 915),
  Size(600, 960),
];

/// Output directory for screenshot PNGs.
const kShotDir = '/tmp/pp_shots';

/// True when screenshot tests should run (`PP_SHOTS=1`).
bool get shotsEnabled => Platform.environment['PP_SHOTS'] == '1';

/// Plain app shell for widget tests: PpTheme, ko locale, generated delegates.
Widget screenApp(Widget home, {ThemeData? theme}) => MaterialApp(
      theme: theme ?? PpTheme.light(),
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      home: home,
    );

var _shotFontsLoaded = false;

/// PpTheme uses the bundled Jua family (Korean + Latin). `flutter test` never
/// registers package fonts, so Hangul renders as boxes unless we load it here.
Future<void> _loadShotFonts(WidgetTester tester) async {
  if (_shotFontsLoaded) return;
  _shotFontsLoaded = true;
  await tester.runAsync(() async {
    // Tests run from apps/mobile, so the monorepo sibling is two levels up.
    final bytes = File('${Directory.current.path}/../../packages/ui_kit/'
            'assets/fonts/Jua-Regular.ttf')
        .readAsBytesSync();
    final loader = FontLoader(
        'packages/${PpTypography.fontPackage}/${PpTypography.fontFamily}')
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
    // Material icons: bundled with the Flutter SDK, not registered by tests.
    final root = Platform.environment['FLUTTER_ROOT'] ??
        File(Platform.resolvedExecutable).parent.parent.parent.parent.parent
            .parent.path;
    final icons = File(
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      final iconLoader = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
      await iconLoader.load();
    }
    // Devices fall back to system fonts for glyphs Jua lacks (Vietnamese, ♠♦♣,
    // arrows, avatar emoji). The test engine has no system fallback, so
    // register host symbol fonts under PpTypography.fallback names.
    for (final (name, path) in const [
      ('PpText', '/System/Library/Fonts/Supplemental/Arial.ttf'),
      ('PpSymbols', '/System/Library/Fonts/Apple Symbols.ttf'),
      ('PpEmoji', '/System/Library/Fonts/Apple Color Emoji.ttc'),
    ]) {
      final f = File(path);
      if (!f.existsSync()) continue;
      final fb = FontLoader('packages/${PpTypography.fontPackage}/$name')
        ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      await fb.load();
    }
  });
}

/// Renders [widget] at every size in [kShotSizes] and writes
/// `/tmp/pp_shots/<name>_<w>x<h>.png`. Not golden-based: nothing is compared.
///
/// [overrides] go into a ProviderScope around the app (for example
/// `roomControllerProvider.overrideWith(() => FakeRoomController(state))`).
Future<void> shootScreen(
  WidgetTester tester,
  String name,
  Widget widget, {
  List<Override> overrides = const [],
}) async {
  Directory(kShotDir).createSync(recursive: true);
  await _loadShotFonts(tester);
  final view = tester.view;
  addTearDown(view.resetPhysicalSize);
  addTearDown(view.resetDevicePixelRatio);

  for (final size in kShotSizes) {
    view.devicePixelRatio = 1.0;
    view.physicalSize = size;
    final key = GlobalKey();
    await tester.pumpWidget(ProviderScope(
      overrides: overrides,
      child: screenApp(RepaintBoundary(key: key, child: widget)),
    ));
    // Bounded pumps: PpLoading and pause timers never fully settle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final file = File(
        '$kShotDir/${name}_${size.width.toInt()}x${size.height.toInt()}.png');
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      file.writeAsBytesSync(data!.buffer.asUint8List());
      image.dispose();
    });
    expect(file.existsSync(), isTrue);
  }
}

/// Stand-in for RoomController that returns a fixed state, for screenshots.
class FakeRoomController extends RoomController {
  FakeRoomController(this._state);

  final RoomViewState _state;

  @override
  RoomViewState build() => _state;
}
