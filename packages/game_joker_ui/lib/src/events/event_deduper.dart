/// Remembers recently played eventIds so each event animates at most once.
///
/// Bounded: once [capacity] ids are stored, the oldest is forgotten. Events are
/// cosmetic, so forgetting an old id only risks replaying a very old animation
/// if the host re-sends it, which the bound makes practically impossible.
class JokerEventDeduper {
  JokerEventDeduper({this.capacity = 512})
      : assert(capacity > 0, 'capacity must be positive');

  final int capacity;
  final Set<String> _seen = <String>{};

  /// Returns true the first time [eventId] is seen, false afterwards.
  bool claim(String eventId) {
    if (_seen.contains(eventId)) return false;
    _seen.add(eventId);
    if (_seen.length > capacity) {
      _seen.remove(_seen.first);
    }
    return true;
  }

  bool contains(String eventId) => _seen.contains(eventId);
}
