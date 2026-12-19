import 'dart:math' as math;

import '../../data/content_repository.dart';
import '../../l10n/strings.dart';
import '../../models/content.dart';

/// One screen inside a stage. A stage mixes these mini-games:
///  * multiple choice, shown as Puzzle (i–iv statements) or Fill in the
///    Blank when the question is of that kind,
///  * Scramble: spell a short answer from letter tiles,
///  * Matching: pair three or four questions with their answers,
///  * Bantu Maskot: the mascot asks in a chat and the player sends a reply
///    card,
///  * Peti Rahsia: drag the key with the right answer to a chest's lock.
/// Practice rounds (which restore a heart) use Yes/No steps only.
sealed class GameStep {
  const GameStep();

  /// Questions this step covers (scored one point each).
  List<Question> get questions;

  String label(AppLanguage l);
}

class McqStep extends GameStep {
  const McqStep(this.question);
  final Question question;

  @override
  List<Question> get questions => [question];

  bool get isPuzzle => question.type == 'Question Choices';
  bool get isFillBlank => question.type == 'Fill in the Blank';

  @override
  String label(AppLanguage l) => isPuzzle
      ? trIn(l, 'Puzzle', 'Teka-teki', 'لغز')
      : isFillBlank
          ? trIn(l, 'Fill in the Blank', 'Isi Tempat Kosong', 'املأ الفراغ')
          : Tx.questionType(l, question.type);
}

class ScrambleStep extends GameStep {
  const ScrambleStep(this.question);
  final Question question;

  @override
  List<Question> get questions => [question];

  @override
  String label(AppLanguage l) => trIn(l, 'Scramble', 'Susun Huruf', 'ترتيب الحروف');
}

class MatchStep extends GameStep {
  const MatchStep(this.pairs);
  final List<Question> pairs;

  @override
  List<Question> get questions => pairs;

  @override
  String label(AppLanguage l) => trIn(l, 'Matching', 'Padanan', 'مطابقة');
}

/// Bantu Maskot (chat simulation): the mascot asks the question in a chat
/// bubble and the player sends one of the answer cards as a reply.
class ChatStep extends GameStep {
  const ChatStep(this.question);
  final Question question;

  @override
  List<Question> get questions => [question];

  @override
  String label(AppLanguage l) => trIn(l, 'Help the Mascot', 'Bantu Maskot', 'ساعد التميمة');
}

/// Peti Rahsia (unlock the chest): drag the key carrying the right answer
/// to the chest's lock. [question] has three options (three keys).
class ChestStep extends GameStep {
  const ChestStep(this.question);
  final Question question;

  @override
  List<Question> get questions => [question];

  @override
  String label(AppLanguage l) => trIn(l, 'Secret Chest', 'Peti Rahsia', 'الصندوق السري');
}

/// Yes/No, used by practice rounds that restore a heart. Either the
/// question is itself a yes/no (or true/wrong) statement, or the player
/// judges whether [claim] is the right answer to it.
class YesNoStep extends GameStep {
  const YesNoStep({required this.question, required this.claim, required this.isTrue});
  final Question question;

  /// The answer offered for judging, or null when the question is itself a
  /// yes/no or true/wrong statement.
  final String? claim;

  /// Whether "Yes" is the right reply.
  final bool isTrue;

  @override
  List<Question> get questions => [question];

  @override
  String label(AppLanguage l) => trIn(l, 'Yes or No', 'Ya atau Tidak', 'نعم أم لا');
}

/// Questions that read well as a chat: three or four short options and no
/// picture or i–iv statements.
bool _chatFit(Question q) =>
    q.options.length >= 3 &&
    q.options.length <= 4 &&
    q.type != 'Question Choices' &&
    q.image == null &&
    q.picture == null &&
    q.options.every((o) => o.length <= 70);

/// Questions whose options are short enough to print on a key.
bool _chestFit(Question q) =>
    q.options.length >= 3 &&
    q.type != 'Question Choices' &&
    q.image == null &&
    q.picture == null &&
    q.options.every((o) => o.trim().isNotEmpty && o.length <= 40);

/// [q] cut down to three options (the answer and two wrong ones), in random
/// order: one per key of the chest.
Question _threeKeys(Question q, math.Random rnd) {
  final wrong = [
    for (var i = 0; i < q.options.length; i++)
      if (i != q.answer) i,
  ]..shuffle(rnd);
  final order = [q.answer, ...wrong.take(2)]..shuffle(rnd);
  return q.copyWith(
    options: [for (final i in order) q.options[i]],
    answer: order.indexOf(q.answer),
  );
}

/// Turns a stage's questions into a varied sequence of game steps.
List<GameStep> buildStageSteps(List<Question> questions, [math.Random? random]) {
  final rnd = random ?? math.Random();
  final pool = [...questions]..shuffle(rnd);
  // One Scramble first, then a Matching board (preferring questions that
  // can't be spelt), then a second Scramble if one is left.
  final scramble = <Question>[...pool.where((q) => q.spellable).take(1)];
  var rest = pool.where((q) => !scramble.contains(q)).toList();
  final candidates = [
    ...rest.where((q) => q.matchable && !q.spellable),
    ...rest.where((q) => q.matchable && q.spellable),
  ];
  final match = <Question>[];
  for (final q in candidates) {
    if (match.length == 4) break;
    if (!match.any((m) => m.correctText.toLowerCase() == q.correctText.toLowerCase())) match.add(q);
  }
  if (match.length < 3) match.clear();
  rest = rest.where((q) => !match.contains(q)).toList();
  scramble.addAll(rest.where((q) => q.spellable).take(1));
  final mcq = rest.where((q) => !scramble.contains(q)).toList();
  // Turn one or two random multiple-choice questions into Peti Rahsia and
  // one or two into Bantu Maskot, keeping at least one plain question.
  final maxSpecial = math.max(0, mcq.length - 1);
  final chestTarget = 1 + rnd.nextInt(2);
  final chatTarget = 1 + rnd.nextInt(2);
  final order = List.generate(mcq.length, (i) => i)..shuffle(rnd);
  final chest = <int>{};
  final chat = <int>{};
  for (final i in order) {
    if (chest.length >= chestTarget || chest.length >= maxSpecial) break;
    if (_chestFit(mcq[i])) chest.add(i);
  }
  for (final i in order) {
    if (chat.length >= chatTarget || chest.length + chat.length >= maxSpecial) break;
    if (!chest.contains(i) && _chatFit(mcq[i])) chat.add(i);
  }
  final steps = <GameStep>[
    for (var i = 0; i < mcq.length; i++)
      if (chest.contains(i))
        ChestStep(_threeKeys(mcq[i], rnd))
      else if (chat.contains(i))
        ChatStep(ContentRepository.shuffled(mcq[i], rnd))
      else
        McqStep(ContentRepository.shuffled(mcq[i], rnd)),
  ];
  // Spread the special games through the stage.
  if (scramble.isNotEmpty) {
    steps.insert(math.min(steps.length, (steps.length / 3).ceil()), ScrambleStep(scramble[0]));
  }
  if (match.isNotEmpty) {
    steps.insert(math.min(steps.length, (steps.length * 0.6).round()), MatchStep(match));
  }
  if (scramble.length > 1) {
    steps.insert(math.max(0, steps.length - 1), ScrambleStep(scramble[1]));
  }
  return steps;
}

/// A practice round of up to [count] Yes/No steps drawn from [pool].
List<GameStep> buildYesNoSteps(List<Question> pool, int count, [math.Random? random]) {
  final rnd = random ?? math.Random();
  final plain = pool
      .where((q) => q.image == null && q.picture == null && q.type != 'Question Choices')
      .toList();
  final source = [...(plain.length >= count ? plain : pool)]..shuffle(rnd);
  return [for (final q in source.take(count)) yesNoFor(q, rnd)];
}

/// [q] as a Yes/No step. A yes/no or true/wrong question keeps its own
/// statement; any other question offers its right answer or a wrong one
/// (half the time each) for the player to judge.
YesNoStep yesNoFor(Question q, [math.Random? random]) {
  final rnd = random ?? math.Random();
  final native = _nativeYesNo(q);
  if (native != null) return YesNoStep(question: q, claim: null, isTrue: native);
  final wrong = [
    for (var i = 0; i < q.options.length; i++)
      if (i != q.answer && q.options[i].trim().toLowerCase() != q.correctText.trim().toLowerCase())
        q.options[i],
  ];
  final truthful = wrong.isEmpty || rnd.nextBool();
  return YesNoStep(
    question: q,
    claim: truthful ? q.correctText : wrong[rnd.nextInt(wrong.length)],
    isTrue: truthful,
  );
}

const _yesWords = {'yes', 'true', 'right', 'correct', 'ya', 'betul', 'benar'};
const _noWords = {'no', 'wrong', 'false', 'incorrect', 'tidak', 'salah', 'bukan'};

String _firstWord(String s) =>
    s.trim().toLowerCase().split(RegExp(r'[\s,.;:!()]+')).firstWhere((w) => w.isNotEmpty, orElse: () => '');

/// Whether a two-option yes/no (or true/wrong) question's answer is "yes";
/// null for any other question.
bool? _nativeYesNo(Question q) {
  if (q.options.length != 2) return null;
  final words = [for (final o in q.options) _firstWord(o)];
  if (!words.every((w) => _yesWords.contains(w) || _noWords.contains(w))) return null;
  final a = words[q.answer];
  if (_yesWords.contains(a) && !_yesWords.contains(words[1 - q.answer])) return true;
  if (_noWords.contains(a) && !_noWords.contains(words[1 - q.answer])) return false;
  return null;
}
