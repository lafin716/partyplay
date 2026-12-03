/// All user-visible text of the table. The app owns l10n and passes its own
/// instance; the defaults are Korean (primary) and [JokerStrings.en] is provided
/// as a minimal English set.
class JokerStrings {
  const JokerStrings({
    this.myTurn = '내 차례',
    this.drawerHint = '상대 카드를 한 장 골라 뽑으세요',
    this.targetHint = '상대가 카드를 뽑고 있어요',
    this.waitingHint = '차례를 기다리는 중',
    this.selectHint = '카드를 고른 뒤 뽑기를 누르세요',
    this.inputLockedHint = '잠시만 기다려 주세요',
    this.loadingHint = '카드 정보를 불러오는 중',
    this.emptyHand = '손패가 없어요',
    this.finishedTitle = '게임 종료',
    this.finishedLabel = '완료',
    this.pairLabel = '페어',
    this.draw = '뽑기',
    this.shuffle = '섞기',
    this.acknowledge = '확인',
    this.me = '나',
    this.targetBackSemantics = _koTargetBack,
    this.turnArrow = _koArrow,
    this.cardCount = _koCardCount,
    this.pairCount = _koPairCount,
    this.handCount = _koHandCount,
    this.rankLabel = _koRank,
    this.loserLabel = _koLoser,
    this.seatSemantics = _koSeat,
  });

  const JokerStrings.en()
      : myTurn = 'Your turn',
        drawerHint = 'Pick one of their cards to draw',
        targetHint = 'The other player is drawing a card',
        waitingHint = 'Waiting for turn',
        selectHint = 'Select a card, then press Draw',
        inputLockedHint = 'Please wait',
        loadingHint = 'Loading your cards',
        emptyHand = 'No cards in hand',
        finishedTitle = 'Game over',
        finishedLabel = 'Done',
        pairLabel = 'Pair',
        draw = 'Draw',
        shuffle = 'Shuffle',
        acknowledge = 'OK',
        me = 'You',
        targetBackSemantics = _enTargetBack,
        turnArrow = _enArrow,
        cardCount = _enCardCount,
        pairCount = _enPairCount,
        handCount = _enHandCount,
        rankLabel = _enRank,
        loserLabel = _enLoser,
        seatSemantics = _enSeat;

  final String myTurn;
  final String drawerHint;
  final String targetHint;
  final String waitingHint;
  final String selectHint;
  final String inputLockedHint;
  final String loadingHint;
  final String emptyHand;
  final String finishedTitle;
  final String finishedLabel;
  final String pairLabel;
  final String draw;
  final String shuffle;
  final String acknowledge;
  final String me;

  /// (1-based index) -> label of a face-down card of the target.
  final String Function(int index) targetBackSemantics;

  /// (from nickname, to nickname) -> "A → B".
  final String Function(String from, String to) turnArrow;
  final String Function(int count) cardCount;
  final String Function(int count) pairCount;
  final String Function(int count) handCount;

  /// (place) -> "1위" / "1st".
  final String Function(int place) rankLabel;
  final String Function(String nickname) loserLabel;

  /// (nickname, cardCount) -> screen-reader label for a seat.
  final String Function(String nickname, int cards) seatSemantics;
}

String _koTargetBack(int i) => '상대 카드 뒷면 $i번';
String _koArrow(String a, String b) => '$a → $b';
String _koCardCount(int n) => '$n장';
String _koPairCount(int n) => '페어 $n';
String _koHandCount(int n) => '내 카드 $n장';
String _koRank(int n) => '$n위';
String _koLoser(String name) => '패자: $name';
String _koSeat(String name, int cards) => '$name, 카드 $cards장';

String _enTargetBack(int i) => 'Opponent card back $i';
String _enArrow(String a, String b) => '$a → $b';
String _enCardCount(int n) => '$n cards';
String _enPairCount(int n) => 'Pairs $n';
String _enHandCount(int n) => 'Your cards: $n';
String _enRank(int n) => '#$n';
String _enLoser(String name) => 'Loser: $name';
String _enSeat(String name, int cards) => '$name, $cards cards';
