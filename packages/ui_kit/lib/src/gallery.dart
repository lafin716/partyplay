import 'package:flutter/material.dart';

import 'components/avatar.dart';
import 'components/background.dart';
import 'components/big_tap_button.dart';
import 'components/button.dart';
import 'components/connection_badge.dart';
import 'components/empty_state.dart';
import 'components/icon_button.dart';
import 'components/loading.dart';
import 'components/modal.dart';
import 'components/playing_card.dart';
import 'components/surfaces.dart';
import 'components/text_field.dart';
import 'components/toast.dart';
import 'feedback/feedback_scope.dart';
import 'feedback/feedback_service.dart';
import 'theme/pp_theme.dart';
import 'tokens/spacing.dart';
import 'tokens/typography.dart';

/// Developer showcase of every ui_kit component. English strings only (dev tool).
/// Wraps itself in the requested theme and a silent feedback service.
class PpGallery extends StatefulWidget {
  const PpGallery({super.key, this.dark = false});

  final bool dark;

  @override
  State<PpGallery> createState() => _PpGalleryState();
}

class _PpGalleryState extends State<PpGallery> {
  late bool _dark = widget.dark;
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _dark ? PpTheme.dark() : PpTheme.light(),
      child: PpFeedbackScope(
        service: SilentFeedbackService(),
        child: Scaffold(
          body: PpBackground(
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(PpSpacing.lg),
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text('UI Kit Gallery',
                            style: PpTypography.title.copyWith(
                                color:
                                    PpTokens.of(context).colors.textPrimary)),
                      ),
                      PpChip(
                        label: _dark ? 'Dark' : 'Light',
                        selected: _dark,
                        onTap: () => setState(() => _dark = !_dark),
                      ),
                    ],
                  ),
                  _section('Buttons', <Widget>[
                    PpButton(label: 'Primary', onPressed: () {}),
                    PpButton(
                        label: 'Secondary',
                        variant: PpButtonVariant.secondary,
                        onPressed: () {}),
                    PpButton(
                        label: 'Ghost',
                        variant: PpButtonVariant.ghost,
                        onPressed: () {}),
                    PpButton(
                        label: 'Danger',
                        variant: PpButtonVariant.danger,
                        onPressed: () {}),
                    const PpButton(label: 'Disabled', onPressed: null),
                    PpButton(label: 'Loading', loading: true, onPressed: () {}),
                    PpButton(label: 'Large', large: true, onPressed: () {}),
                  ]),
                  _section('Icon buttons', <Widget>[
                    PpIconButton(
                        icon: Icons.settings_rounded,
                        semanticLabel: 'Settings',
                        onPressed: () {}),
                    PpIconButton(
                      icon: Icons.close_rounded,
                      semanticLabel: 'Close',
                      variant: PpIconButtonVariant.ghost,
                      onPressed: () {},
                    ),
                  ]),
                  _section('Surfaces and chips', <Widget>[
                    PpCard(
                      semanticLabel: 'Card',
                      child: Text('Card content',
                          style: PpTypography.bodySmall.copyWith(
                              color: PpTokens.of(context).colors.textPrimary)),
                    ),
                    PpCard(
                      highlighted: true,
                      child: Text('Highlighted card',
                          style: PpTypography.bodySmall.copyWith(
                              color: PpTokens.of(context).colors.textPrimary)),
                    ),
                    PpChip(
                        label: 'Chip', icon: Icons.star_rounded, onTap: () {}),
                    const PpChip(label: 'Static chip'),
                    const PpSectionHeader(title: 'Section header'),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        PpCountBadge(count: 3),
                        SizedBox(width: PpSpacing.sm),
                        PpCountBadge(count: 120),
                      ],
                    ),
                  ]),
                  _section('Playing cards', const <Widget>[
                    PpPlayingCard(
                        suit: PpSuit.spade,
                        rank: 'A',
                        semanticLabel: 'Ace of spades'),
                    PpPlayingCard(
                        suit: PpSuit.heart,
                        rank: '10',
                        highlighted: true,
                        semanticLabel: 'Ten of hearts'),
                    PpPlayingCard(isJoker: true, semanticLabel: 'Joker'),
                    PpPlayingCard(
                        suit: PpSuit.club,
                        rank: 'K',
                        selected: true,
                        semanticLabel: 'King of clubs'),
                    PpPlayingCard(
                        faceUp: false, semanticLabel: 'Face-down card'),
                  ]),
                  _section('Avatars and connection', <Widget>[
                    for (int i = 0; i < 8; i++)
                      PpAvatar(
                          avatarId: i,
                          semanticLabel: 'Player ${i + 1}',
                          isCurrentTurn: i == 2),
                    const PpAvatar(
                      avatarId: 1,
                      size: 64,
                      semanticLabel: 'Player with connection dot',
                      connection: PpConnectionStatus.reconnecting,
                    ),
                    PpConnectionBadge(
                        status: PpConnectionStatus.connected,
                        label: 'Connected'),
                    PpConnectionBadge(
                        status: PpConnectionStatus.reconnecting,
                        label: 'Reconnecting'),
                    PpConnectionBadge(
                        status: PpConnectionStatus.disconnected,
                        label: 'Disconnected'),
                  ]),
                  _section('Text field', <Widget>[
                    SizedBox(
                      width: 280,
                      child: PpTextField(
                          label: 'Nickname',
                          hint: 'Enter a name',
                          controller: _text),
                    ),
                  ]),
                  _section('Big tap button', <Widget>[
                    PpBigTapButton(
                        label: 'Draw', pulse: true, onPressed: () {}),
                    const PpBigTapButton(label: 'Off', onPressed: null),
                  ]),
                  _section('Loading and empty state', <Widget>[
                    const PpLoading(semanticLabel: 'Loading'),
                    SizedBox(
                      width: 300,
                      child: PpEmptyState(
                        title: 'Nothing here yet',
                        message: 'Items will show up here.',
                        action: PpButton(label: 'Add item', onPressed: () {}),
                      ),
                    ),
                  ]),
                  _section('Modals and toasts', <Widget>[
                    PpButton(
                      label: 'Confirm dialog',
                      variant: PpButtonVariant.secondary,
                      onPressed: () => showPpConfirmDialog(
                        context: context,
                        title: 'Confirm',
                        message: 'Do you want to continue?',
                        confirmLabel: 'Yes',
                        cancelLabel: 'No',
                      ),
                    ),
                    PpButton(
                      label: 'Bottom sheet',
                      variant: PpButtonVariant.secondary,
                      onPressed: () => showPpBottomSheet<void>(
                        context: context,
                        builder: (BuildContext _) =>
                            const Text('Sheet content'),
                      ),
                    ),
                    PpButton(
                      label: 'Toast',
                      variant: PpButtonVariant.secondary,
                      onPressed: () => showPpToast(context,
                          message: 'Saved', tone: PpToastTone.success),
                    ),
                  ]),
                  const SizedBox(height: PpSpacing.xxxl),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(bottom: PpSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          PpSectionHeader(title: title),
          Wrap(
            spacing: PpSpacing.md,
            runSpacing: PpSpacing.md,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: children,
          ),
        ],
      ),
    );
  }
}
