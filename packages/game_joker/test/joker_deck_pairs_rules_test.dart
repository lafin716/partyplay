import 'package:game_core/game_core.dart';
import 'package:game_joker/game_joker.dart';
import 'package:test/test.dart';

import 'support/joker_fixtures.dart';

void main() {
  group('createJokerDeck', () {
    test('has 53 cards: 52 standard cards and one joker', () {
      final deck = createJokerDeck(SeededRandomSource(1));
      expect(deck, hasLength(jokerDeckSize));
      expect(deck.where((c) => c.isJoker), hasLength(1));
      expect(deck.where((c) => !c.isJoker), hasLength(52));
    });

    test('each non-joker rank appears once per suit', () {
      final deck = createJokerDeck(SeededRandomSource(7));
      for (final suit in JokerSuit.values) {
        final ranks = [for (final c in deck) if (c.suit == suit) c.rank];
        expect(ranks.toSet(), {for (var r = 1; r <= jokerRanksPerSuit; r++) r});
        expect(ranks, hasLength(jokerRanksPerSuit));
      }
    });

    test('card ids are unique and opaque tokens', () {
      final deck = createJokerDeck(SeededRandomSource(3));
      final ids = {for (final c in deck) c.cardId};
      expect(ids, hasLength(jokerDeckSize));
    });

    test('same seed gives the same order', () {
      final a = createJokerDeck(SeededRandomSource(99));
      final b = createJokerDeck(SeededRandomSource(99));
      expect([for (final c in a) c.cardId], [for (final c in b) c.cardId]);
    });
  });

  group('splitPairs', () {
    test('removes a single same-rank pair and keeps order of the rest', () {
      final hand = [card('a', 3), card('b', 7), card('c', 3, JokerSuit.hearts), card('d', 9)];
      final split = splitPairs('p0', hand);
      expect([for (final c in split.remaining) c.cardId], ['b', 'd']);
      expect(split.pairs, hasLength(1));
      expect(split.pairs.single.ownerId, 'p0');
      expect(split.pairs.single.toPublicJson(), {
        'playerId': 'p0',
        'rank': 3,
        'suits': ['spades', 'hearts'],
      });
    });

    test('three of a rank leaves one card, four of a rank removes two pairs', () {
      final three = splitPairs('p', [card('a', 4), card('b', 4, JokerSuit.hearts), card('c', 4, JokerSuit.clubs)]);
      expect([for (final c in three.remaining) c.cardId], ['c']);
      expect(three.pairs, hasLength(1));

      final four = splitPairs('p', [
        card('a', 4),
        card('b', 4, JokerSuit.hearts),
        card('c', 4, JokerSuit.clubs),
        card('d', 4, JokerSuit.diamonds),
      ]);
      expect(four.remaining, isEmpty);
      expect(four.pairs, hasLength(2));
    });

    test('the joker never pairs', () {
      final split = splitPairs('p', [joker('j'), card('a', 5)]);
      expect(split.pairs, isEmpty);
      expect([for (final c in split.remaining) c.cardId], ['j', 'a']);
    });
  });

  group('JokerRules', () {
    test('defaults to seat0 and reads the random setting', () {
      expect(const JokerRules().startingPlayer, JokerStartingPlayer.seat0);
      expect(
        JokerRules.fromSettings({'startingPlayer': 'random'}).startingPlayer,
        JokerStartingPlayer.random,
      );
      expect(
        JokerRules.fromSettings({'startingPlayer': 'seat0'}).startingPlayer,
        JokerStartingPlayer.seat0,
      );
    });

    test('normalizeSettings fills defaults and toJson exposes the value', () {
      final normalized = jokerDefinition.normalizeSettings({});
      expect(normalized['startingPlayer'], 'seat0');
      expect(const JokerRules(startingPlayer: JokerStartingPlayer.random).toJson(),
          {'startingPlayer': 'random'});
    });
  });

  test('definition matches the 2..8 player Joker spec', () {
    expect(jokerDefinition.gameId, 'joker');
    expect(jokerDefinition.minPlayers, 2);
    expect(jokerDefinition.maxPlayers, 8);
    expect(jokerDefinition.supportsReconnect, isTrue);
    expect(JokerGameModule().definition, same(jokerDefinition));
    expect(JokerGameModule().createEngine(), isA<JokerEngine>());
  });

  test('testContext is usable by the engine', () {
    expect(testContext(5).random, isA<RandomSource>());
  });
}
