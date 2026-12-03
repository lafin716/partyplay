import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'room_controller.dart';

/// Forwards app lifecycle changes to the [RoomController].
///
/// On resume it drives the room timers immediately and asks the host for a
/// fresh snapshot, so a phone that was locked or switched apps renders the
/// authoritative state right away (STATE_SYNC.md). Background behaviour of the
/// host itself (pause broadcast) is Planned/Unverified on real devices.
class RoomLifecycleObserver extends ConsumerStatefulWidget {
  const RoomLifecycleObserver({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<RoomLifecycleObserver> createState() =>
      _RoomLifecycleObserverState();
}

class _RoomLifecycleObserverState extends ConsumerState<RoomLifecycleObserver>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(roomControllerProvider.notifier).onResumed();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
