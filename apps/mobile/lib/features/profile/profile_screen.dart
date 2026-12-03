import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:protocol/protocol.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../app/providers.dart';
import '../../app/room/room_controller.dart';
import '../../app/router/routes.dart';
import '../common/screen_frame.dart';

/// Nickname + avatar (screen 5). [next] is where to continue after saving
/// (e.g. `/create` when the profile was missing).
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, this.next});

  final String? next;

  static const maxNickname = 12;

  static bool validNickname(String s) {
    final t = s.trim();
    return t.isNotEmpty && t.characters.length <= maxNickname;
  }

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final TextEditingController _name;
  late int _avatar;
  bool _touched = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    _name = TextEditingController(text: s.nickname);
    _avatar = s.avatarId.clamp(0, PpAvatar.animals.length - 1);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _valid => ProfileScreen.validNickname(_name.text);

  Future<void> _save() async {
    setState(() => _touched = true);
    if (!_valid || _saving) return;
    setState(() => _saving = true);
    final nickname = _name.text.trim();
    await ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(nickname: nickname, avatarId: _avatar));
    // Already in a room: tell the host too.
    final room = ref.read(roomControllerProvider);
    final client = ref.read(roomControllerProvider.notifier).client;
    if (room.stage == RoomStage.active && client != null) {
      try {
        await client.updateProfile(
            PlayerProfile(nickname: nickname, avatarId: '$_avatar'));
      } on Object {
        // Saved locally either way; the host picks it up on next join.
      }
    }
    if (!mounted) return;
    setState(() => _saving = false);
    final next = widget.next;
    if (next != null && next.startsWith('/')) {
      context.go(next);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = PpTokens.of(context).colors;
    final preview = _name.text.trim().isEmpty ? '?' : _name.text.trim();
    // Short phones: a row-style preview so the avatar grid starts above the
    // pinned save button.
    final compact = MediaQuery.sizeOf(context).height < 720;
    final gap = compact ? PpSpacing.md : PpSpacing.xl;
    return ScreenFrame(
      title: l10n.profileTitle,
      onBack: () => context.canPop() ? context.pop() : context.go(Routes.home),
      bottom: PpButton(
        label: l10n.commonSave,
        icon: Icons.check_rounded,
        large: true,
        fullWidth: true,
        loading: _saving,
        onPressed: _valid ? _save : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PpCard(
            highlighted: true,
            child: compact
                ? Row(
                    children: [
                      PpAvatar(
                          avatarId: _avatar, semanticLabel: preview, size: 56),
                      const SizedBox(width: PpSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(keepAll(l10n.profilePreview),
                                style: PpTypography.caption
                                    .copyWith(color: c.textMuted)),
                            Text(preview,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: PpTypography.title
                                    .copyWith(color: c.textPrimary)),
                          ],
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      Text(keepAll(l10n.profilePreview),
                          style: PpTypography.caption
                              .copyWith(color: c.textMuted)),
                      const SizedBox(height: PpSpacing.sm),
                      PpAvatar(
                          avatarId: _avatar, semanticLabel: preview, size: 88),
                      const SizedBox(height: PpSpacing.sm),
                      Text(preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PpTypography.title
                              .copyWith(color: c.textPrimary)),
                    ],
                  ),
          ),
          SizedBox(height: gap),
          PpTextField(
            label: l10n.nickname,
            controller: _name,
            hint: l10n.profileNicknameHint,
            maxLength: ProfileScreen.maxNickname,
            textInputAction: TextInputAction.done,
            errorText: _touched && !_valid ? l10n.profileNicknameInvalid : null,
            onChanged: (_) => setState(() => _touched = true),
            onSubmitted: (_) => _save(),
          ),
          SizedBox(height: gap),
          PpSectionHeader(title: l10n.profileAvatar),
          const SizedBox(height: PpSpacing.sm),
          LayoutBuilder(builder: (context, box) {
            final cols = box.maxWidth >= 420 ? 8 : 4;
            return GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: PpSpacing.sm,
              crossAxisSpacing: PpSpacing.sm,
              children: [
                for (var i = 0; i < PpAvatar.animals.length; i++)
                  _AvatarOption(
                    index: i,
                    selected: i == _avatar,
                    onTap: () => setState(() => _avatar = i),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _AvatarOption extends StatelessWidget {
  const _AvatarOption(
      {required this.index, required this.selected, required this.onTap});

  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = PpTokens.of(context).colors;
    return Semantics(
      button: true,
      selected: selected,
      label: '${PpAvatar.animals[index]} ${index + 1}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(PpSpacing.xs),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? c.brandPrimary : Colors.transparent,
              width: 3,
            ),
          ),
          child: FittedBox(
            child: PpAvatar(avatarId: index, semanticLabel: '', size: 64),
          ),
        ),
      ),
    );
  }
}
