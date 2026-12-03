import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

/// Pumps [child] at a fixed logical size and text scale, the way a phone would.
Future<void> _pumpAt(
  WidgetTester tester,
  Widget child, {
  required Size size,
  required double textScale,
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: size,
        devicePixelRatio: 2,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(home: child),
    ),
  );
}

void main() {
  const List<Size> phones = <Size>[Size(320, 568), Size(412, 915)];
  const List<double> scales = <double>[1.0, 1.5];

  for (final Size size in phones) {
    for (final double scale in scales) {
      testWidgets(
          'PpGallery lays out without overflow at ${size.width}x${size.height}, text x$scale',
          (WidgetTester tester) async {
        await _pumpAt(tester, const PpGallery(), size: size, textScale: scale);
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('PpGallery dark theme lays out at 320 wide, text x1.5',
      (WidgetTester tester) async {
    await _pumpAt(tester, const PpGallery(dark: true),
        size: const Size(320, 568), textScale: 1.5);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'components hold up at 320 wide with text x1.5 in a scrollable column',
      (WidgetTester tester) async {
    await _pumpAt(
      tester,
      Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            child: Center(
              child: SizedBox(
                width: 288,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    PpButton(
                        label: 'A fairly long button label that wraps',
                        fullWidth: true,
                        onPressed: () {}),
                    const PpPlayingCard(
                        suit: PpSuit.spade, rank: '10', width: 56),
                    const PpConnectionBadge(
                        status: PpConnectionStatus.reconnecting,
                        label: 'Reconnecting to host'),
                    const PpEmptyState(
                        title: 'Nothing yet',
                        message: 'Some helpful message text here.'),
                    const PpLoading(semanticLabel: 'Loading'),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      size: const Size(320, 568),
      textScale: 1.5,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('PpLoading fits in its box at every supported size',
      (WidgetTester tester) async {
    for (final double s in <double>[32, 48, 64]) {
      await _pumpAt(
        tester,
        Scaffold(
            body: Center(child: PpLoading(semanticLabel: 'Loading', size: s))),
        size: const Size(320, 568),
        textScale: 1.5,
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull, reason: 'size $s');
    }
  });

  testWidgets('touch targets are at least 48dp for buttons and icon buttons',
      (WidgetTester tester) async {
    await _pumpAt(
      tester,
      Scaffold(
        body: Column(
          children: <Widget>[
            PpButton(label: 'Go', onPressed: () {}),
            PpIconButton(
                icon: Icons.close, semanticLabel: 'Close', onPressed: () {}),
          ],
        ),
      ),
      size: const Size(320, 568),
      textScale: 1.0,
    );
    final Size button = tester.getSize(find.byType(PpButton));
    final Size icon = tester.getSize(find.byType(PpIconButton));
    expect(button.height, greaterThanOrEqualTo(48));
    expect(icon.width, greaterThanOrEqualTo(48));
    expect(icon.height, greaterThanOrEqualTo(48));
  });

  testWidgets('PpButton fires callback and records feedback through the scope',
      (WidgetTester tester) async {
    final SilentFeedbackService fb = SilentFeedbackService();
    int taps = 0;
    await _pumpAt(
      tester,
      PpFeedbackScope(
        service: fb,
        child: Scaffold(body: PpButton(label: 'Tap', onPressed: () => taps++)),
      ),
      size: const Size(320, 568),
      textScale: 1.0,
    );
    await tester.tap(find.text('Tap'));
    await tester.pump();
    expect(taps, 1);
    expect(fb.played, <Sfx>[Sfx.tap]);
    expect(fb.hapticsRequested, <Haptic>[Haptic.light]);
  });

  testWidgets('disabled PpButton does not respond',
      (WidgetTester tester) async {
    final SilentFeedbackService fb = SilentFeedbackService();
    await _pumpAt(
      tester,
      PpFeedbackScope(
        service: fb,
        child: const Scaffold(body: PpButton(label: 'Off', onPressed: null)),
      ),
      size: const Size(320, 568),
      textScale: 1.0,
    );
    await tester.tap(find.text('Off'));
    await tester.pump();
    expect(fb.played, isEmpty);
  });

  testWidgets('showPpConfirmDialog returns true on confirm and false on cancel',
      (WidgetTester tester) async {
    bool? result;
    await _pumpAt(
      tester,
      PpFeedbackScope(
        service: SilentFeedbackService(),
        child: Scaffold(
          body: Builder(
            builder: (BuildContext ctx) => Center(
              child: PpButton(
                label: 'Open',
                onPressed: () async {
                  result = await showPpConfirmDialog(
                    context: ctx,
                    title: 'Leave room',
                    message: 'Are you sure?',
                    confirmLabel: 'Leave',
                    cancelLabel: 'Stay',
                  );
                },
              ),
            ),
          ),
        ),
      ),
      size: const Size(412, 915),
      textScale: 1.0,
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(result, isTrue);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('PpBigTapButton and PpIconButton expose semantic labels',
      (WidgetTester tester) async {
    await _pumpAt(
      tester,
      Scaffold(
        body: Column(
          children: <Widget>[
            PpBigTapButton(
                label: 'Draw', semanticLabel: 'Draw a card', onPressed: () {}),
            PpIconButton(
                icon: Icons.settings,
                semanticLabel: 'Settings',
                onPressed: () {}),
          ],
        ),
      ),
      size: const Size(320, 568),
      textScale: 1.0,
    );
    expect(find.bySemanticsLabel('Draw a card'), findsOneWidget);
    expect(find.bySemanticsLabel('Settings'), findsOneWidget);
  });
}
