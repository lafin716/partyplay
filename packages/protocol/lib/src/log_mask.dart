/// Masks secrets (tokens) and card data before anything is logged.
///
/// Rule: logs may contain message types, ids, sequence numbers and sizes but
/// never tokens, host secrets, hands or card identities.
class LogMask {
  const LogMask._();

  static const _secretKeys = {
    'joinToken',
    'reconnectToken',
    'hostSecret',
    't', // invite token
    'hand',
    'cards',
    'card',
    'handles',
    'cardHandle',
    'handle',
    'targetHandles',
    'removedCardId',
    'private', // per-player event data (drawn card)
    'view',
    'privateState',
  };

  /// Returns a deep copy with secret values replaced by '***'.
  static Object? mask(Object? value) {
    if (value is Map) {
      return {
        for (final e in value.entries)
          e.key: _secretKeys.contains(e.key) ? '***' : mask(e.value),
      };
    }
    if (value is List) return value.map(mask).toList();
    return value;
  }

  /// Masks a token keeping only the first 4 characters.
  static String token(String? t) =>
      t == null || t.length < 8 ? '***' : '${t.substring(0, 4)}***';
}
