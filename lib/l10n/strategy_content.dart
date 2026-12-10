/// One piece of the strategy guide: a heading, the reason it works, and the
/// concrete things to do about it.
class StrategyTip {
  const StrategyTip({
    required this.title,
    required this.lead,
    required this.points,
  });

  final String title;

  /// One sentence on *why* it works. The rest of the tip is what to do.
  final String lead;

  final List<String> points;
}

/// The guide in English.
///
/// Ordered the way it should be learned, not by importance: counting comes
/// first because every later tip is built out of it.
const List<StrategyTip> strategyTipsEn = [
  StrategyTip(
    title: 'Count suits, not tiles',
    lead:
        'Every number sits in seven tiles, and its double shows that number '
        'twice — eight ends in all.',
    points: [
      'Following seven counters is far easier than following 28 tiles.',
      'Once you have seen all eight ends of a number, that number is finished '
          'and anyone still holding it is stuck with it.',
      'You only ever need the two numbers currently open. Ignore the rest of '
          'the board.',
    ],
  ),
  StrategyTip(
    title: 'A pass is proof, not a guess',
    lead:
        'When someone cannot play, they have told the whole table exactly '
        'what they do not hold.',
    points: [
      'A pass means that seat holds neither open number. That is certain, not '
          'likely.',
      'With the boneyard empty nobody can gain tiles, so a pass stays true for '
          'the rest of the round.',
      'Keep it in your head. It is the single most valuable fact you will get '
          'all game.',
    ],
  ),
  StrategyTip(
    title: 'Then close the door',
    lead:
        'Knowing what someone lacks is only worth something if you make them '
        'face it.',
    points: [
      'If a seat passed on fives, work toward a five at both ends. They pass '
          'again and you play on alone.',
      'Both ends showing the same number is the strongest position in the '
          'game — every tile played changes only one of them.',
      'Blocking wins more rounds than playing quickly does.',
    ],
  ),
  StrategyTip(
    title: 'Read your partner the same way',
    lead:
        'In the four-handed game your partner\'s passes are information too, '
        'and shutting them out costs you the round.',
    points: [
      'If your partner passed on threes, never leave threes at both ends.',
      'If an opponent passed on threes, leave a three open at every chance.',
      'Your first tile tells your partner where your strength is, and they '
          'should keep that suit alive for you.',
    ],
  ),
  StrategyTip(
    title: 'Shed weight early',
    lead:
        'Whatever is still in your hand when the round ends is what the '
        'other side scores.',
    points: [
      'Given two plays of equal merit, make the heavier one.',
      'A blocked board is settled on pips, so heavy tiles lose rounds you '
          'would otherwise have drawn.',
      'Late in a round, count what you are holding before you decide to block '
          'rather than race.',
    ],
  ),
  StrategyTip(
    title: 'Play doubles before their suit closes',
    lead:
        'A double fits one number only, so it is always the first tile to '
        'become unplayable.',
    points: [
      'Play a double while its suit is still open, not when it happens to be '
          'convenient.',
      'Holding the 6|6 to the end is how you hand over twelve points.',
      'The exception: hold a double when you have several tiles of that suit '
          'and you control the ends anyway.',
    ],
  ),
  StrategyTip(
    title: 'Play from strength',
    lead: 'Whoever holds the most of a suit controls the end that shows it.',
    points: [
      'Open with the number you hold the most of.',
      'Steer the ends toward your long suit and away from your short one.',
      'Keep one tile that matches an open end — an exit — into the last few '
          'turns, so you are never the one who has to pass.',
    ],
  ),
  StrategyTip(
    title: 'The endgame is open cards',
    lead: 'Head-to-head with an empty boneyard, nothing is hidden any more.',
    points: [
      'Every tile you cannot see is in your opponent\'s hand. There is nowhere '
          'else for it to be.',
      'Work out their exact hand, then count whether racing them out or '
          'blocking them scores more.',
      'If you cannot go out first, aim to block while holding fewer pips than '
          'they do — on a block, lighter wins.',
    ],
  ),
  StrategyTip(
    title: 'Tricks worth stealing',
    lead: 'Small habits that cost nothing and win rounds.',
    points: [
      'Watch how many tiles each opponent has left, not just your own. A seat '
          'down to one or two is about to go out — switch to blocking.',
      'If your hand is heavy, play for the block; if it is light, race to go '
          'out.',
      'Before playing a double, check how much of that suit is already gone. '
          'If most of it has, it is now or never.',
      'On a blocked board you do not need to go out, only to be lighter. '
          'Sometimes passing is winning.',
      'A number you have not seen at all is a number someone is sitting on. '
          'Opening it is how you find out who.',
    ],
  ),
];

/// The same guide in Egyptian Arabic.
const List<StrategyTip> strategyTipsAr = [
  StrategyTip(
    title: 'عدّ الأرقام، مش البلاطات',
    lead: 'كل رقم موجود في ٧ بلاطات، والدبل بيوريه مرتين — يعني ٨ أطراف.',
    points: [
      'إنك تتابع ٧ عدّادات أسهل بكتير من إنك تتابع ٢٨ بلاطة.',
      'لما تكون شفت الـ ٨ أطراف بتاعة رقم، الرقم ده خلص، واللي لسه ماسكه '
          'هيفضل مقفول عليه.',
      'انت محتاج الرقمين المفتوحين بس. سيبك من باقي الطاولة.',
    ],
  ),
  StrategyTip(
    title: 'الـ«عدّي» إثبات مش تخمين',
    lead: 'لما حد يعدّي، هو كده قال للطاولة كلها بالظبط هو مش معاه إيه.',
    points: [
      'التعدية معناها إن اللاعب ده مش معاه أي رقم من الطرفين. دي حاجة مؤكدة، '
          'مش ترجيح.',
      'ولما البيت يخلص محدش بياخد بلاطات جديدة، فالمعلومة دي بتفضل صح لآخر '
          'الجولة.',
      'خليها في دماغك. دي أهم معلومة هتاخدها في اللعبة كلها.',
    ],
  ),
  StrategyTip(
    title: 'وبعدين اقفل عليه',
    lead: 'إنك تعرف هو ناقصه إيه مالوش لازمة غير لما تحطه قدامه.',
    points: [
      'لو حد عدّى على الخمسة، إشتغل على إن الطرفين يبقوا خمسة. هيعدّي تاني '
          'وانت تلعب لوحدك.',
      'إن الطرفين يكونوا نفس الرقم دي أقوى وضعية في اللعبة — أي بلاطة بتتلعب '
          'بتغيّر طرف واحد بس.',
      'القفل بيكسب جولات أكتر من اللعب السريع.',
    ],
  ),
  StrategyTip(
    title: 'إقرا شريكك بنفس الطريقة',
    lead:
        'في اللعب أربعة، تعدية شريكك كمان معلومة، وقفلك عليه بيضيّع الجولة '
        'منكم.',
    points: [
      'لو شريكك عدّى على التلاتة، عمرك ما تسيب تلاتة على الطرفين.',
      'ولو الخصم عدّى على التلاتة، سيب تلاتة مفتوحة كل ما تقدر.',
      'أول بلاطة بتلعبها بتقول لشريكك قوتك فين، والمفروض يفضل فاتح لك الرقم '
          'ده.',
    ],
  ),
  StrategyTip(
    title: 'إرمي التقيل بدري',
    lead: 'اللي هيفضل في إيدك آخر الجولة هو اللي الطرف التاني هيتحسبله.',
    points: [
      'لو قدامك لعبتين على نفس المستوى، إلعب الأتقل.',
      'الطاولة لما تتقفل بتتحسب بالنقط، فالبلاطات التقيلة بتخسّرك جولات كنت '
          'هتتعادل فيها.',
      'في آخر الجولة، عدّ اللي في إيدك الأول قبل ما تقرر تقفل بدل ما تسابق.',
    ],
  ),
  StrategyTip(
    title: 'إلعب الدبل قبل ما رقمه يتقفل',
    lead: 'الدبل ليه رقم واحد بس، فهو دايماً أول بلاطة بتبقى مش قابلة للعب.',
    points: [
      'إلعب الدبل والرقم بتاعه لسه مفتوح، مش لما تلاقيها جت في وقتها.',
      'إنك تمسك الـ ٦|٦ لآخر اللعبة ده معناه إنك بتدي ١٢ نقطة هدية.',
      'الاستثناء: امسك الدبل لو معاك كذا بلاطة من نفس الرقم وانت متحكم في '
          'الطرفين أصلاً.',
    ],
  ),
  StrategyTip(
    title: 'إلعب من قوتك',
    lead:
        'اللي معاه أكتر بلاطات من رقم، هو اللي متحكم في الطرف اللي عليه '
        'الرقم ده.',
    points: [
      'إفتح بالرقم اللي معاك منه أكتر حاجة.',
      'وجّه الطرفين ناحية الرقم اللي انت قوي فيه، وبعّدهم عن اللي انت ضعيف '
          'فيه.',
      'خلّي معاك بلاطة توافق طرف مفتوح — «مخرج» — لحد آخر دورين، عشان ما '
          'تبقاش انت اللي مضطر يعدّي.',
    ],
  ),
  StrategyTip(
    title: 'آخر اللعبة بورق مكشوف',
    lead: 'في الفردي لما البيت يخلص، ما بقاش فيه حاجة مخفية.',
    points: [
      'أي بلاطة انت مش شايفها هي في إيد خصمك. مفيش مكان تاني تكون فيه.',
      'إطلع إيده بالظبط، وبعدين احسب: تسابقه وتخلّص، ولا تقفل عليه؟ مين '
          'بيجيب نقط أكتر.',
      'لو مش هتقدر تخلّص الأول، اقفل وانت ماسك نقط أقل منه — في القفل، الأخف '
          'هو اللي بيكسب.',
    ],
  ),
  StrategyTip(
    title: 'تركات تستاهل',
    lead: 'عادات صغيرة مش بتكلّفك حاجة وبتكسب جولات.',
    points: [
      'راقب كل خصم فاضل معاه كام بلاطة، مش بس اللي معاك. اللي فاضل معاه واحدة '
          'أو اتنين هيخلّص حالاً — حوّل على القفل.',
      'لو إيدك تقيلة إلعب للقفل، ولو خفيفة اسابق وخلّص.',
      'قبل ما تلعب دبل، بص نزل كام من رقمه. لو أغلبه نزل، يبقى دلوقتي أو أبداً.',
      'في الطاولة المقفولة مش مطلوب منك تخلّص، مطلوب تبقى أخف بس. ساعات '
          'التعدية نفسها هي الكسب.',
      'الرقم اللي ما شفتوش خالص ده رقم حد قاعد عليه. إنك تفتحه هو اللي '
          'هيعرّفك مين.',
    ],
  ),
];
