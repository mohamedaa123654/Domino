import 'package:flutter/widgets.dart';

import '../game/ai_player.dart';
import '../game/game_engine.dart';
import 'strategy_content.dart';

enum AppLanguage { en, ar }

extension AppLanguageInfo on AppLanguage {
  /// The name of the language in that language, which is how a language
  /// switcher should always label itself.
  String get endonym => this == AppLanguage.ar ? 'العربية' : 'English';

  Locale get locale => Locale(name);

  TextDirection get direction =>
      this == AppLanguage.ar ? TextDirection.rtl : TextDirection.ltr;
}

/// Every user-visible string, in both languages.
///
/// The two readings sit on one line each so a missing or drifting translation
/// is visible without diffing two files. Numbers stay Western-Arabic in both
/// languages, which is what players expect on a scoreboard.
class Strings {
  const Strings(this.language);

  final AppLanguage language;

  bool get ar => language == AppLanguage.ar;

  // ------------------------------------------------------------------- menu

  String get appTitle => ar ? 'دومينو' : 'DOMINO';
  String get tagline => ar ? 'طقم ستة · لعبة كاملة' : 'Double-six · full set';
  String get opponent => ar ? 'المستوى' : 'Opponent';
  String get matchTo => ar ? 'الماتش لحد' : 'Match to';
  String get tableLabel => ar ? 'الطاولة' : 'Table';
  String get play => ar ? 'العب' : 'PLAY';
  String get howToPlay => ar ? 'إزاي تلعب' : 'How to play';
  String get strategy => ar ? 'الاستراتيجية' : 'Strategy';

  String modeName(GameMode mode) => switch (mode) {
    GameMode.singles => ar ? 'فردي' : 'Singles',
    GameMode.partners => ar ? 'أربعة · فريقين' : 'Partners',
  };

  String modeBlurb(GameMode mode) => switch (mode) {
    GameMode.singles =>
      ar
          ? 'انت والكمبيوتر، ومعاكم بيت تسحب منه.'
          : 'You against the '
                'computer, with a boneyard to draw from.',
    GameMode.partners =>
      ar
          ? 'أربعة لاعبين، انت وشريكك قدام الخصمين. البلاطات كلها بتتوزع '
                'فمفيش بيت.'
          : 'Four seats, you and your partner against two opponents. '
                'All tiles are dealt, so there is no boneyard.',
  };

  String difficultyName(AiDifficulty level) => switch (level) {
    AiDifficulty.easy => ar ? 'سهل' : 'Easy',
    AiDifficulty.medium => ar ? 'متوسط' : 'Medium',
    AiDifficulty.hard => ar ? 'صعب' : 'Hard',
  };

  String difficultyBlurb(AiDifficulty level) => switch (level) {
    AiDifficulty.easy =>
      ar ? 'بيلعب أي بلاطة صح من غير تفكير.' : 'Plays a random legal tile.',
    AiDifficulty.medium =>
      ar
          ? 'بيرمي التقيل الأول وبيحافظ على بلاطة يقدر يلعبها.'
          : 'Sheds heavy tiles and keeps its options open.',
    AiDifficulty.hard =>
      ar
          ? 'بيحسب اللي عجزت عنه، وفي الفردي بيحل آخر اللعبة بالظبط.'
          : 'Tracks what you cannot play, and solves the singles endgame '
                'exactly.',
  };

  // ------------------------------------------------------------------- seats

  String seatName(int seat, GameMode mode) {
    if (seat == kHuman) return ar ? 'انت' : 'You';
    if (mode == GameMode.singles) return ar ? 'الكمبيوتر' : 'Computer';
    return switch (seat) {
      kSeatRight => ar ? 'اليمين' : 'Right',
      kPartner => ar ? 'شريكك' : 'Partner',
      kSeatLeft => ar ? 'الشمال' : 'Left',
      _ => ar ? 'لاعب' : 'Player',
    };
  }

  String teamName(int team, GameMode mode) {
    if (mode == GameMode.singles) {
      return team == 0 ? (ar ? 'انت' : 'You') : (ar ? 'الكمبيوتر' : 'Computer');
    }
    return team == 0
        ? (ar ? 'فريقك' : 'Your team')
        : (ar ? 'الخصوم' : 'Opponents');
  }

  // ------------------------------------------------------------------ table

  String toTarget(int target) => ar ? 'لحد $target' : 'to $target';

  String roundLine(int round, String level) =>
      ar ? 'الجولة $round · $level' : 'Round $round · $level';

  String get yourTurn => ar ? 'دورك' : 'Your turn';
  String get thinking => ar ? 'بيفكر…' : 'Thinking…';
  String get chooseEnd =>
      ar ? 'دوس على طرف من اللي منورين' : 'Tap an end of the line';
  String get openTheLine =>
      ar ? 'إلعب أي بلاطة عشان تفتح' : 'Play any tile to open the line';
  String get noMatchDraw => ar
      ? 'مفيش بلاطة توافق — اسحب من البيت'
      : 'No matching tile — draw from the boneyard';
  String get noMovesPass =>
      ar ? 'مفيش لعب — لازم تعدّي' : 'No moves left — you must pass';
  String get cancel => ar ? 'إلغاء' : 'Cancel';
  String get pass => ar ? 'عدّي' : 'Pass';
  String get boneyard => ar ? 'البيت' : 'Boneyard';
  String get boneyardEmpty => ar ? 'خلص' : 'Empty';
  String get tapToDraw => ar ? 'دوس تسحب' : 'Tap to draw';

  String youDrew(String tile) => ar ? 'سحبت $tile' : 'You drew $tile';
  String seatDrew(String seat) => ar ? '$seat سحب بلاطة' : '$seat drew a tile';
  String seatPassed(String seat) => ar ? '$seat عدّى' : '$seat passed';

  // -------------------------------------------------------------- round end

  String get roundBlocked => ar ? 'الطاولة اتقفلت' : 'Board blocked';
  String get roundDrawn => ar ? 'الجولة تعادل' : 'Round drawn';
  String get equalPips =>
      ar ? 'النقط متساوية — مفيش نقط لحد' : 'Equal pips — no points awarded';
  String get nextRound => ar ? 'الجولة اللي بعدها' : 'Next round';
  String get playAgain => ar ? 'إلعب تاني' : 'Play again';
  String get backToMenu => ar ? 'الرجوع للقائمة' : 'Back to menu';

  String wentOut(String seat) => ar ? '$seat خلّص بلاطاته' : '$seat went out';
  String get youWentOut => ar ? 'دومينو! خلّصت' : 'Domino! You went out';

  /// English needs verb agreement here ("You score" but "Your team scores"),
  /// so the caller says which it is rather than the string guessing.
  String scored(String who, int points, {required bool secondPerson}) => ar
      ? '$who كسب $points ${_pointWord(points)}'
      : '$who ${secondPerson ? 'score' : 'scores'} $points '
            '${_pointWord(points)}';

  String matchWon(String who, bool byYou) => byYou
      ? (ar ? 'كسبت الماتش!' : 'You win the match!')
      : (ar ? '$who كسب الماتش' : '$who wins the match');

  String pipsLeft(int pips) => ar
      ? '$pips ${_pipWord(pips)} فاضلة'
      : '$pips pip${pips == 1 ? '' : 's'} left';

  String handOf(String seat) => ar ? 'إيد $seat' : "$seat's hand";
  String get yourHand => ar ? 'إيدك' : 'Your hand';

  String _pointWord(int n) {
    if (!ar) return n == 1 ? 'point' : 'points';
    if (n == 1) return 'نقطة';
    if (n == 2) return 'نقطتين';
    return n <= 10 ? 'نقط' : 'نقطة';
  }

  String _pipWord(int n) {
    if (!ar) return n == 1 ? 'pip' : 'pips';
    if (n == 1) return 'نقطة';
    if (n == 2) return 'نقطتين';
    return n <= 10 ? 'نقط' : 'نقطة';
  }

  // ----------------------------------------------------------------- dialog

  String get leaveTitle => ar ? 'تسيب الماتش؟' : 'Leave the match?';
  String get leaveBody =>
      ar ? 'النتيجة الحالية هتضيع.' : 'The current score will be lost.';
  String get keepPlaying => ar ? 'كمّل لعب' : 'Keep playing';
  String get leave => ar ? 'اخرج' : 'Leave';

  // ------------------------------------------------------------------ rules

  List<(String, List<String>)> get rules => ar ? _rulesAr : _rulesEn;

  List<StrategyTip> get strategyTips => ar ? strategyTipsAr : strategyTipsEn;

  String get strategyIntro => ar
      ? 'الدومينة مش حظ. دي معلومات — واللي بيكسب هو اللي بياخد باله من اللي الطاولة بتقوله.'
      : 'Dominoes is not luck. It is information, and the player who wins is '
            'the one who notices what the table is telling them.';

  static const _rulesEn = <(String, List<String>)>[
    (
      'The set',
      [
        'A double-six set: 28 tiles, every pairing of 0 to 6.',
        'Singles deals 7 each and leaves 14 in the boneyard. Partners deals 7 '
            'to all four seats, which uses every tile — so there is no '
            'boneyard.',
      ],
    ),
    (
      'Teams',
      [
        'In partners you sit opposite your partner: you and the seat at the '
            'top are one team, the left and right seats are the other.',
        'Both partners share one score.',
      ],
    ),
    (
      'Opening',
      [
        'The first round of a match opens automatically with the highest '
            'double in play, or the heaviest tile if nobody holds a double.',
        'After that, whoever won the last round opens with any tile.',
      ],
    ),
    (
      'Your turn',
      [
        'Tap a lit tile to play it. Tiles that cannot match either open end '
            'are dimmed.',
        'If a tile fits both ends, tap the end of the line you want it on.',
        'In singles, if nothing matches you draw until something does, and may '
            'only pass once the boneyard is empty.',
        'In partners there is nothing to draw, so a stuck seat passes at once.',
      ],
    ),
    (
      'Ending a round',
      [
        'Play every tile in your hand and the round is yours — a domino.',
        'If nobody can move, the board is blocked and the round ends there.',
      ],
    ),
    (
      'Scoring',
      [
        'Go out and your team scores the pips left with the other team.',
        'On a blocked board the lighter team wins and scores the difference '
            'between the two teams.',
        'Equal totals is a draw: nobody scores.',
        'First team to the match target wins.',
      ],
    ),
    (
      'The opponent',
      [
        'Easy plays a random legal tile.',
        'Medium sheds heavy tiles and tries to keep a playable tile in hand.',
        'Hard also remembers which suits each seat has passed on. In singles, '
            'once the boneyard is empty, it solves the rest of the round '
            'exactly. It never looks at your hand.',
      ],
    ),
  ];

  static const _rulesAr = <(String, List<String>)>[
    (
      'الطقم',
      [
        'طقم ستة: ٢٨ بلاطة، كل جوز أرقام من ٠ لـ ٦.',
        'في الفردي كل واحد بياخد ٧ ويفضل ١٤ في البيت. في اللعب أربعة كل واحد '
            'بياخد ٧ وده بيستهلك الطقم كله — يعني مفيش بيت.',
      ],
    ),
    (
      'الفرق',
      [
        'في اللعب أربعة شريكك بيقعد قدامك: انت واللي فوق فريق، واليمين '
            'والشمال فريق.',
        'الشريكين نتيجتهم واحدة.',
      ],
    ),
    (
      'الفتح',
      [
        'أول جولة في الماتش بتفتح لوحدها بأكبر دبل، أو أتقل بلاطة لو محدش '
            'معاه دبل.',
        'بعد كده اللي كسب الجولة اللي فاتت هو اللي بيفتح، وبأي بلاطة يختارها.',
      ],
    ),
    (
      'دورك',
      [
        'دوس على بلاطة منورة عشان تلعبها. البلاطات اللي مش موافقة بتبقى غامقة.',
        'لو البلاطة توافق الطرفين، دوس على الطرف اللي عايز تحطها عنده.',
        'في الفردي لو مفيش حاجة توافق بتسحب لحد ما تلاقي، ومتقدرش تعدّي غير '
            'لما البيت يخلص.',
        'في اللعب أربعة مفيش بيت تسحب منه، فاللي مش لاقي بيعدّي على طول.',
      ],
    ),
    (
      'نهاية الجولة',
      [
        'تخلّص بلاطاتك كلها تبقى الجولة ليك — دي الدومينو.',
        'لو محدش قادر يلعب، الطاولة بتتقفل والجولة بتنتهي.',
      ],
    ),
    (
      'الحساب',
      [
        'لما تخلّص، فريقك بياخد مجموع نقط الفريق التاني.',
        'لو الطاولة اتقفلت، الفريق الأخف بيكسب وبياخد الفرق بين المجموعين.',
        'لو المجموعين متساويين الجولة تعادل ومحدش بياخد نقط.',
        'أول فريق يوصل لهدف الماتش بيكسب.',
      ],
    ),
    (
      'الخصم',
      [
        'سهل: بيلعب أي بلاطة صح من غير تفكير.',
        'متوسط: بيرمي التقيل الأول وبيحاول يفضل معاه بلاطة يقدر يلعبها.',
        'صعب: كمان بيفتكر كل مقعد عجز عن أنهي رقم. وفي الفردي، لما البيت '
            'يخلص، بيحل باقي الجولة بالظبط. وعمره ما بيبص في إيدك.',
      ],
    ),
  ];
}

/// Makes the current language, and the means to change it, available to the
/// whole tree.
class LanguageScope extends InheritedWidget {
  const LanguageScope({
    super.key,
    required this.language,
    required this.setLanguage,
    required super.child,
  });

  final AppLanguage language;
  final ValueChanged<AppLanguage> setLanguage;

  static LanguageScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LanguageScope>();
    assert(scope != null, 'No LanguageScope above this widget');
    return scope!;
  }

  /// Shorthand for the strings themselves, which is what widgets actually want.
  static Strings stringsOf(BuildContext context) =>
      Strings(of(context).language);

  @override
  bool updateShouldNotify(LanguageScope old) => old.language != language;
}
