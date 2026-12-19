import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/confetti.dart';
import 'game_steps.dart';
import 'level_complete_screen.dart';
import 'mini_games.dart';

/// One stage of a level (QUESTION PAGE), with instant answer feedback
/// (ANSWER PAGE). The stage mixes multiple choice, Puzzle, Fill in the
/// Blank, Scramble, Matching, Bantu Maskot and Peti Rahsia steps;
/// multiple-choice steps have a timer and Kad Kuasa power cards, and Peti
/// Rahsia is timed too. Practice rounds are Yes/No questions.
class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.steps,
    this.level,
    this.stage,
    this.practice = false,
  });

  /// A practice round (Yes/No steps) that restores a heart.
  const QuizScreen.practice({super.key, required this.steps})
      : level = null,
        stage = null,
        practice = true;

  final List<GameStep> steps;

  /// Level and stage being played, or null for practice.
  final int? level;
  final int? stage;

  /// Practice rounds cost no hearts and restore one at the end.
  final bool practice;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with TickerProviderStateMixin {
  int _index = 0;
  int? _picked;
  bool _answered = false;
  bool _right = false;
  bool _timedOut = false;
  int _correct = 0;
  int _done = 0; // questions finished so far
  Set<String> _missedPairs = {};
  final Set<int> _removed = {};
  String? _hint;
  bool _usedTime = false;
  Timer? _timer;
  int _tenths = 0;
  int _limitTenths = 300;
  String? _support;
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  GameStep get _step => widget.steps[_index];
  McqStep? get _mcq => _step is McqStep ? _step as McqStep : null;

  /// The question of a single-question step (null for Matching).
  static Question? _questionOf(GameStep step) => switch (step) {
    McqStep(:final question) ||
    ChatStep(:final question) ||
    ChestStep(:final question) ||
    YesNoStep(:final question) ||
    ScrambleStep(:final question) => question,
    MatchStep() => null,
  };

  /// The question of a timed step: multiple choice, Peti Rahsia, Yes/No.
  Question? get _timedQuestion => switch (_step) {
    McqStep(:final question) || ChestStep(:final question) || YesNoStep(:final question) => question,
    _ => null,
  };
  AppState get _state => AppScope.read(context);
  int get _totalQuestions => widget.steps.fold(0, (a, s) => a + s.questions.length);

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _confetti.dispose();
    _shake.dispose();
    super.dispose();
  }

  int _limitFor(Question q) => switch (q.type) {
    'KBAT' || 'Question Choices' || 'Picture' => 450,
    _ => 300,
  };

  void _startTimer() {
    _timer?.cancel();
    final q = _timedQuestion;
    if (q == null) return; // Scramble, Matching and Bantu Maskot are untimed.
    _limitTenths = _step is YesNoStep ? 200 : _limitFor(q);
    _tenths = _limitTenths;
    _timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (!mounted) return;
      setState(() => _tenths--);
      if (_tenths <= 0) {
        t.cancel();
        _timedOut = true;
        _submit(null);
      }
    });
  }

  /// Answers a choice step (multiple choice, Bantu Maskot, Peti Rahsia or
  /// Yes/No, where option 0 is Yes and 1 is No). Null means time ran out.
  void _submit(int? option) {
    if (_answered) return;
    final step = _step;
    final q = _questionOf(step);
    if (q == null) return;
    final correct = step is YesNoStep
        ? option != null && (option == 0) == step.isTrue
        : option == q.answer;
    setState(() {
      _picked = option;
      _support = AppScope.contentOf(context).supportingSentence(q);
    });
    _resolve(correct);
  }

  /// Common end of a single-question step (multiple choice or Scramble).
  void _resolve(bool correct) {
    _timer?.cancel();
    final s = _state;
    setState(() {
      _answered = true;
      _right = correct;
      _done += 1;
      if (correct) _correct++;
    });
    s.recordAnswer(correct: correct);
    if (s.soundOn) SystemSound.play(SystemSoundType.click);
    if (correct) {
      HapticFeedback.mediumImpact();
      _confetti.forward(from: 0);
    } else {
      HapticFeedback.heavyImpact();
      _shake.forward(from: 0);
      if (!widget.practice) s.loseHeart();
    }
  }

  /// End of a Matching step: pairs found on the first try score a point.
  void _matchDone(Set<String> missed) {
    final s = _state;
    final pairs = _step.questions;
    for (final q in pairs) {
      s.recordAnswer(correct: !missed.contains(q.id));
    }
    setState(() {
      _missedPairs = missed;
      _answered = true;
      _right = missed.isEmpty;
      _done += pairs.length;
      _correct += pairs.length - missed.length;
    });
    HapticFeedback.mediumImpact();
    if (missed.isEmpty) _confetti.forward(from: 0);
  }

  void _continue() {
    final s = _state;
    final outOfHearts = !widget.practice && s.hearts == 0;
    if (outOfHearts || _index == widget.steps.length - 1) {
      _finish(outOfHearts: outOfHearts);
      return;
    }
    setState(() {
      _index++;
      _answered = false;
      _right = false;
      _picked = null;
      _timedOut = false;
      _removed.clear();
      _hint = null;
      _usedTime = false;
      _support = null;
      _missedPairs = {};
    });
    _startTimer();
  }

  void _finish({required bool outOfHearts}) {
    _timer?.cancel();
    final s = _state;
    final total = outOfHearts ? _done : _totalQuestions;
    final result = s.finishSession(
      level: widget.level,
      stage: widget.stage,
      correct: _correct,
      total: total,
      outOfHearts: outOfHearts,
      practice: widget.practice,
    );
    // A strong stage earns a bonus Power Card.
    PowerCard? bonus;
    if (!widget.practice && result.accuracy >= 0.8 && !outOfHearts) {
      bonus = PowerCard.values[math.Random().nextInt(PowerCard.values.length)];
      s.addCard(bonus);
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LevelCompleteScreen(
          result: result,
          outOfHearts: outOfHearts,
          practice: widget.practice,
          bonusCard: bonus,
        ),
      ),
    );
  }

  Future<bool> _confirmQuit() async {
    if (_index == 0 && !_answered) return true;
    final quit = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: AppColors.creamLight,
        title: Text(d.tr('Leave this stage?', 'Tinggalkan peringkat ini?', 'مغادرة هذه المرحلة؟')),
        content: Text(d.tr(
          'Your answers in this session won’t be saved.',
          'Jawapan anda dalam sesi ini tidak akan disimpan.',
          'لن تُحفظ إجاباتك في هذه الجلسة.',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(d).pop(false),
            child: Text(d.tr('Keep playing', 'Teruskan bermain', 'متابعة اللعب')),
          ),
          TextButton(
            onPressed: () => Navigator.of(d).pop(true),
            child: Text(d.tr('Leave', 'Keluar', 'مغادرة'), style: const TextStyle(color: AppColors.wrong)),
          ),
        ],
      ),
    );
    return quit ?? false;
  }

  // ------------------------------------------------------- power cards ---
  void _useCard(PowerCard c) {
    final q = _mcq?.question;
    if (_answered || q == null) return;
    final s = _state;
    final allowed = switch (c) {
      PowerCard.fiftyFifty => _removed.isEmpty,
      PowerCard.extraTime => !_usedTime,
      PowerCard.hint => _hint == null,
    };
    if (!allowed) return;
    if (!s.useCard(c)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.trNow(
            'No cards left. Earn more from missions and strong stages!',
            'Tiada kad lagi. Dapatkan lagi melalui misi dan peringkat yang cemerlang!',
            'لا توجد بطاقات متبقية. اكسب المزيد من المهام والمراحل المتميزة!',
          )),
        ),
      );
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      switch (c) {
        case PowerCard.fiftyFifty:
          final wrong = [
            for (var i = 0; i < q.options.length; i++)
              if (i != q.answer) i,
          ]..shuffle();
          _removed.addAll(wrong.take(2));
        case PowerCard.extraTime:
          _usedTime = true;
          _tenths += 100;
          _limitTenths += 100;
        case PowerCard.hint:
          _hint = AppScope.contentOf(context).supportingSentence(q) ??
              context.trNow(
                'Look for the key ${q.type == 'Name' ? 'name' : 'term'} from this level’s notes; one option matches them exactly.',
                'Cari ${q.type == 'Name' ? 'nama' : 'istilah'} utama dalam nota tahap ini; satu pilihan sepadan dengannya.',
                'ابحث عن ${q.type == 'Name' ? 'الاسم' : 'المصطلح'} الأساسي في ملاحظات هذا المستوى؛ أحد الخيارات يطابقه تمامًا.',
              );
      }
    });
  }

  // ------------------------------------------------------------- build ---
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final total = _totalQuestions;
    final step = _step;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmQuit() && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        body: PatternBackground(
          child: Stack(
            children: [
              SafeArea(
                child: Column(
                  children: [
                    _header(context),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: GoldProgressBar(
                              value: _done / total,
                              height: 14,
                              track: AppColors.line,
                            ),
                          ),
                          const SizedBox(width: 12),
                          if (widget.practice)
                            Text(
                              context.tr('Practice', 'Latihan', 'تدريب'),
                              style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.correct),
                            )
                          else ...[
                            const Icon(Icons.favorite_rounded, color: AppColors.heart),
                            const SizedBox(width: 3),
                            Text(
                              '${s.hearts}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                                color: AppColors.heart,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          transitionBuilder: (child, a) => FadeTransition(
                            opacity: a,
                            child: SlideTransition(
                              position: Tween(
                                begin: const Offset(0.08, 0),
                                end: Offset.zero,
                              ).animate(a),
                              child: child,
                            ),
                          ),
                          child: KeyedSubtree(
                            key: ValueKey(_index),
                            child: switch (step) {
                              final McqStep m => _mcqBody(s, m),
                              final ScrambleStep sc => Column(
                                children: [
                                  _mascotRow(null),
                                  ScrambleBoard(question: sc.question, onDone: _resolve),
                                ],
                              ),
                              final MatchStep mt => Column(
                                children: [
                                  _mascotRow(null),
                                  MatchingBoard(pairs: mt.pairs, onDone: _matchDone),
                                ],
                              ),
                              final ChatStep c => ChatBoard(
                                question: c.question,
                                locked: _answered,
                                onSend: _submit,
                              ),
                              final ChestStep k => ChestBoard(
                                question: k.question,
                                number: _done + (_answered ? 0 : 1),
                                total: total,
                                locked: _answered,
                                onDrop: _submit,
                              ),
                              final YesNoStep y => _yesNoBody(y),
                            },
                          ),
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      child: _answered ? _feedback() : const SizedBox(width: double.infinity),
                    ),
                  ],
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(child: ConfettiOverlay(animation: _confetti)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mcqBody(AppState s, McqStep step) {
    final q = step.question;
    return Column(
      children: [
        _mascotRow(s),
        _questionCard(step),
        if (_hint != null && !_answered) _hintCard(),
        const SizedBox(height: 14),
        // Course content is in English, so options always read left-to-right.
        Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              for (var i = 0; i < q.options.length; i++)
                _OptionTile(
                  letter: String.fromCharCode(65 + i),
                  text: q.options[i],
                  state: _optionState(q, i),
                  shake: _shake,
                  onTap: () => _submit(i),
                ),
            ],
          ),
        ),
      ],
    );
  }

  String get _title {
    final l = context.lang;
    if (widget.level == null) return trIn(l, 'Practice Round', 'Pusingan Latihan', 'جولة تدريبية');
    return '${Tx.level(l, widget.level!)} · ${Tx.stage(l, widget.stage!)}';
  }

  Widget _header(BuildContext context) {
    final timed = _timedQuestion != null;
    final l = context.lang;
    final mission = (_done + (_answered ? 0 : 1)).clamp(1, _totalQuestions);
    final secs = (_tenths / 10).ceil().clamp(0, 999);
    final low = timed && secs <= 5 && !_answered;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 0),
      child: Row(
        children: [
          Material(
            color: AppColors.creamLight,
            shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
            elevation: 2,
            shadowColor: const Color(0x33000000),
            child: IconButton(
              tooltip: Tx.back(context.lang),
              icon: const BackButtonIcon(),
              onPressed: () async {
                if (await _confirmQuit() && context.mounted) Navigator.of(context).pop();
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _step.label(context.lang),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                Text(
                  _title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.inkSoft, fontSize: 14),
                ),
              ],
            ),
          ),
          if (timed)
            Semantics(
              label: context.tr('$secs seconds left', '$secs saat lagi', 'بقي $secs ثانية'),
              child: Container(
                width: 116,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                decoration: BoxDecoration(
                  color: AppColors.creamLight,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: low ? AppColors.wrong : AppColors.gold, width: 1.4),
                  boxShadow: [
                    BoxShadow(
                      color: (low ? AppColors.wrong : AppColors.gold).withValues(alpha: 0.25),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            low ? Icons.alarm_rounded : Icons.timer_outlined,
                            color: low ? AppColors.wrong : AppColors.goldDeep,
                            size: 22,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '00:${secs.toString().padLeft(2, '0')}',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: low ? AppColors.wrong : AppColors.ink,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    GoldProgressBar(
                      value: _tenths / _limitTenths,
                      height: 6,
                      track: AppColors.line,
                      color: low ? AppColors.wrong : null,
                    ),
                  ],
                ),
              ),
            )
          else if (_step is ChatStep)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.goldLight,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.gold, width: 1.4),
                boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: 0.25), blurRadius: 10)],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.stars_rounded, color: AppColors.goldDeep, size: 24),
                  const SizedBox(width: 4),
                  Text(
                    trIn(l, 'Mission $mission/$_totalQuestions', 'Misi $mission/$_totalQuestions',
                        'المهمة $mission/$_totalQuestions'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.goldLight,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.gold),
              ),
              child: Icon(
                _step is MatchStep ? Icons.compare_arrows_rounded : Icons.spellcheck_rounded,
                color: AppColors.goldDeep,
                size: 28,
              ),
            ),
        ],
      ),
    );
  }

  /// Mascot, plus the Kad Kuasa cards on multiple-choice steps.
  Widget _mascotRow(AppState? s) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const SizedBox(width: 12),
        Image.asset('assets/images/mascot_pencil.png', height: s == null ? 64 : 86),
        const Spacer(),
        if (s != null)
          Container(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
            decoration: BoxDecoration(
              color: AppColors.creamLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.line),
              boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 8)],
            ),
            child: Column(
              children: [
                const Text(
                  '✧ Kad Kuasa ✧',
                  style: TextStyle(color: AppColors.inkSoft, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _PowerCardButton(
                      icon: Icons.balance_rounded,
                      label: '50:50',
                      count: s.powerCards[PowerCard.fiftyFifty] ?? 0,
                      enabled: !_answered && _removed.isEmpty,
                      onTap: () => _useCard(PowerCard.fiftyFifty),
                    ),
                    _PowerCardButton(
                      icon: Icons.more_time_rounded,
                      label: '+10s',
                      count: s.powerCards[PowerCard.extraTime] ?? 0,
                      enabled: !_answered && !_usedTime,
                      onTap: () => _useCard(PowerCard.extraTime),
                    ),
                    _PowerCardButton(
                      icon: Icons.lightbulb_rounded,
                      label: Tx.powerCard(context.lang, 'hint'),
                      count: s.powerCards[PowerCard.hint] ?? 0,
                      enabled: !_answered && _hint == null,
                      onTap: () => _useCard(PowerCard.hint),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _questionCard(McqStep step) {
    final q = step.question;
    final narrator = AppScope.narratorOf(context);
    final l = context.lang;
    // Puzzle: the i–iv statements become separate puzzle pieces.
    final lines = q.text.split('\n');
    final stem = step.isPuzzle ? lines.first : q.text;
    final pieces = step.isPuzzle ? lines.skip(1).toList() : const <String>[];
    // Fill in the Blank: once answered, the blank shows the right word.
    final filled = step.isFillBlank && _answered ? q.correctText : null;
    final done = _done + (_answered ? 0 : 1);
    return CreamCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      borderColor: AppColors.gold.withValues(alpha: 0.6),
      child: Column(
        children: [
          OrnamentLabel(trIn(l, 'Question $done/$_totalQuestions', 'Soalan $done/$_totalQuestions',
              'السؤال $done/$_totalQuestions')),
          const SizedBox(height: 14),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: [
                _BlankText(stem, filled: filled, filledRight: _right),
                if (pieces.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final p in pieces) _PuzzlePiece(p),
                ],
              ],
            ),
          ),
          if (q.picture != null || q.image != null) ...[
            const SizedBox(height: 12),
            _PictureBox(image: q.image, caption: q.picture),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.goldLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${levelOf(q.level).unitsLabel(l)} · ${Tx.questionType(l, q.type)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: trIn(l, 'Read question aloud', 'Baca soalan dengan kuat', 'قراءة السؤال بصوت عالٍ'),
                icon: const Icon(Icons.volume_up_rounded, color: AppColors.goldDeep),
                onPressed: () {
                  final opts = [
                    for (var i = 0; i < q.options.length; i++)
                      if (!_removed.contains(i)) '${String.fromCharCode(65 + i)}. ${q.options[i]}',
                  ].join('. ');
                  narrator.speakOnce('${q.text.replaceAll(RegExp(r'_{3,}'), 'blank')}. $opts');
                  if (!narrator.available) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(context.trNow(
                          'Read-aloud isn’t available on this device.',
                          'Bacaan suara tidak tersedia pada peranti ini.',
                          'القراءة الصوتية غير متاحة على هذا الجهاز.',
                        )),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// A Yes/No practice question: the statement (or the question with a
  /// suggested answer) and two big Yes / No buttons.
  Widget _yesNoBody(YesNoStep step) {
    final q = step.question;
    final l = context.lang;
    final done = _done + (_answered ? 0 : 1);
    final claim = step.claim;
    return Column(
      children: [
        _mascotRow(null),
        CreamCard(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          borderColor: AppColors.gold.withValues(alpha: 0.6),
          child: Column(
            children: [
              OrnamentLabel(trIn(l, 'Question $done/$_totalQuestions', 'Soalan $done/$_totalQuestions',
                  'السؤال $done/$_totalQuestions')),
              const SizedBox(height: 14),
              Directionality(
                textDirection: TextDirection.ltr,
                child: _BlankText(q.text),
              ),
              if (q.picture != null || q.image != null) ...[
                const SizedBox(height: 12),
                _PictureBox(image: q.image, caption: q.picture),
              ],
              if (claim != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  decoration: BoxDecoration(
                    color: AppColors.parchment,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.goldDeep.withValues(alpha: 0.5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trIn(l, 'Suggested answer', 'Jawapan dicadangkan', 'الإجابة المقترحة'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.inkSoft,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          claim,
                          style: const TextStyle(fontSize: 17, height: 1.3, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                claim == null
                    ? trIn(l, 'Yes or no?', 'Ya atau tidak?', 'نعم أم لا؟')
                    : trIn(l, 'Is this the correct answer?', 'Adakah ini jawapan yang betul?',
                        'هل هذه هي الإجابة الصحيحة؟'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.goldDeep),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _YesNoButton(
                yes: true,
                label: trIn(l, 'Yes', 'Ya', 'نعم'),
                state: _yesNoState(step, 0),
                shake: _shake,
                onTap: () => _submit(0),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _YesNoButton(
                yes: false,
                label: trIn(l, 'No', 'Tidak', 'لا'),
                state: _yesNoState(step, 1),
                shake: _shake,
                onTap: () => _submit(1),
              ),
            ),
          ],
        ),
      ],
    );
  }

  _OptionState _yesNoState(YesNoStep step, int i) {
    if (!_answered) return _OptionState.idle;
    final right = step.isTrue ? 0 : 1;
    if (i == right) return i == _picked ? _OptionState.correct : _OptionState.reveal;
    if (i == _picked) return _OptionState.wrong;
    return _OptionState.dim;
  }

  Widget _hintCard() => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6D8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gold),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_rounded, color: AppColors.goldDeep),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _hint!,
              style: const TextStyle(fontSize: 14, height: 1.35, fontStyle: FontStyle.italic),
            ),
          ),
        ],
      ),
    ),
  );

  _OptionState _optionState(Question q, int i) {
    if (!_answered) {
      return _removed.contains(i) ? _OptionState.removed : _OptionState.idle;
    }
    if (i == q.answer) {
      return i == _picked ? _OptionState.correct : _OptionState.reveal;
    }
    if (i == _picked) return _OptionState.wrong;
    return _removed.contains(i) ? _OptionState.removed : _OptionState.dim;
  }

  Widget _feedback() {
    final l = context.lang;
    final right = _right;
    final color = right ? AppColors.correct : AppColors.wrong;
    final bg = right ? AppColors.correctLight : AppColors.wrongLight;
    final praise = [
      trIn(l, 'Excellent!', 'Cemerlang!', 'ممتاز!'),
      trIn(l, 'Well done!', 'Syabas!', 'أحسنت!'),
      trIn(l, 'Brilliant!', 'Hebat!', 'رائع!'),
      trIn(l, 'Spot on!', 'Tepat sekali!', 'إجابة دقيقة!'),
    ];
    final step = _step;
    final pairs = step is MatchStep ? step.pairs.length : 0;
    final headline = switch (step) {
      MatchStep() when right => trIn(l, 'All pairs matched!', 'Semua pasangan dipadankan!', 'تمت مطابقة جميع الأزواج!'),
      MatchStep() => trIn(l, 'Matched ${pairs - _missedPairs.length}/$pairs on the first try',
          '${pairs - _missedPairs.length}/$pairs dipadankan pada cubaan pertama',
          'طابقت ${pairs - _missedPairs.length}/$pairs من المحاولة الأولى'),
      _ when right => praise[_index % praise.length],
      _ when _timedOut => trIn(l, 'Time’s up!', 'Masa tamat!', 'انتهى الوقت!'),
      _ => trIn(l, 'Not quite', 'Belum tepat', 'ليست الإجابة الصحيحة'),
    };
    final gainedXp = step is MatchStep ? (pairs - _missedPairs.length) * 10 : (right ? 10 : 0);
    final q = _questionOf(step);
    final letter = step is McqStep ? '${String.fromCharCode(65 + step.question.answer)}. ' : '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: bg,
        border: Border(top: BorderSide(color: color.withValues(alpha: 0.5), width: 2)),
        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 12, offset: Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  right ? Icons.check_circle_rounded : (_timedOut ? Icons.timer_off_rounded : Icons.cancel_rounded),
                  color: color,
                  size: 30,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    headline,
                    style: TextStyle(color: color, fontSize: 21, fontWeight: FontWeight.w800),
                  ),
                ),
                if (gainedXp > 0)
                  Text(
                    '+$gainedXp XP',
                    style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 16),
                  )
                else if (!widget.practice && step is! MatchStep)
                  const Row(
                    children: [
                      Icon(Icons.heart_broken_rounded, color: AppColors.heart, size: 20),
                      Text(' −1', style: TextStyle(color: AppColors.heart, fontWeight: FontWeight.w800)),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.26),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (q != null)
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: right
                                  ? trIn(l, 'Answer: ', 'Jawapan: ', 'الإجابة: ')
                                  : trIn(l, 'Correct answer: ', 'Jawapan betul: ', 'الإجابة الصحيحة: '),
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            TextSpan(text: '$letter${q.correctText}'),
                          ],
                        ),
                        style: const TextStyle(fontSize: 15, height: 1.35, color: AppColors.ink),
                      ),
                    if (step is MatchStep)
                      for (final p in step.pairs.where((p) => _missedPairs.contains(p.id)))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• ${p.correctText}',
                            style: const TextStyle(fontSize: 14, color: AppColors.ink),
                          ),
                        ),
                    if (q != null &&
                        q.note != null &&
                        !q.correctText.toLowerCase().startsWith(q.note!.toLowerCase())) ...[
                      const SizedBox(height: 4),
                      Text(q.note!, style: const TextStyle(fontSize: 14, color: AppColors.inkSoft)),
                    ],
                    if (_support != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        trIn(l, 'From the notes', 'Daripada nota', 'من الملاحظات'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.inkSoft,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '“$_support”',
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(fontSize: 14, height: 1.35, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TactileButton(
              key: const ValueKey('continue'),
              label: _index == widget.steps.length - 1 ||
                      (!widget.practice && AppScope.of(context).hearts == 0)
                  ? trIn(l, 'See Results', 'Lihat Keputusan', 'عرض النتائج')
                  : trIn(l, 'Next', 'Seterusnya', 'التالي'),
              icon: Icons.arrow_forward_rounded,
              style: right ? TactileStyle.green : TactileStyle.red,
              onPressed: _continue,
            ),
          ],
        ),
      ),
    );
  }
}

/// One i–iv statement of a Puzzle question, drawn as a puzzle piece.
class _PuzzlePiece extends StatelessWidget {
  const _PuzzlePiece(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final m = RegExp(r'^(i{1,3}|iv|v)\.\s*(.*)$', dotAll: true).firstMatch(text);
    final numeral = m?.group(1) ?? '•';
    final body = m?.group(2) ?? text;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
      decoration: BoxDecoration(
        color: AppColors.parchment,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.goldDeep.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.cocoaLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              numeral,
              style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(body, style: const TextStyle(fontSize: 15, height: 1.3, fontWeight: FontWeight.w600)),
          ),
          const Icon(Icons.extension_rounded, color: AppColors.goldDeep, size: 18),
        ],
      ),
    );
  }
}

/// The picture of a Picture question, with its caption.
class _PictureBox extends StatelessWidget {
  const _PictureBox({required this.image, required this.caption});
  final String? image;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final captionBox = Row(
      children: [
        const Icon(Icons.image_outlined, color: AppColors.goldDeep, size: 22),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            caption ?? '',
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.inkSoft),
          ),
        ),
      ],
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.parchment,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          if (image != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: Image.asset(
                  image!,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          if (caption != null) ...[
            const SizedBox(height: 8),
            captionBox,
          ],
        ],
      ),
    );
  }
}

/// Renders question text with "______" blanks drawn as gold underlines.
/// When [filled] is given (Fill in the Blank, after answering) the blank
/// shows that word.
class _BlankText extends StatelessWidget {
  const _BlankText(this.text, {this.filled, this.filledRight = true});
  final String text;
  final String? filled;
  final bool filledRight;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 19.5, height: 1.4, fontWeight: FontWeight.w600, color: AppColors.ink);
    final parts = text.split(RegExp(r'_{3,}'));
    if (parts.length == 1) {
      return Text(text, textAlign: TextAlign.center, style: style);
    }
    return Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < parts.length; i++) ...[
            TextSpan(text: parts[i]),
            if (i < parts.length - 1)
              filled == null
                  ? const TextSpan(
                      text: '\u00A0\u00A0\u00A0\u00A0\u00A0\u00A0\u00A0\u00A0',
                      style: TextStyle(
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.goldDeep,
                        decorationThickness: 2.5,
                      ),
                    )
                  : TextSpan(
                      text: ' $filled ',
                      style: TextStyle(
                        color: AppColors.correct,
                        fontWeight: FontWeight.w800,
                        backgroundColor: AppColors.correctLight,
                        decoration: TextDecoration.underline,
                        decorationColor: filledRight ? AppColors.correct : AppColors.wrong,
                        decorationThickness: 2.5,
                      ),
                    ),
          ],
        ],
      ),
      textAlign: TextAlign.center,
      style: style,
    );
  }
}

enum _OptionState { idle, removed, correct, wrong, reveal, dim }

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.letter,
    required this.text,
    required this.state,
    required this.shake,
    required this.onTap,
  });

  final String letter;
  final String text;
  final _OptionState state;
  final Animation<double> shake;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, border, fg) = switch (state) {
      _OptionState.correct => (AppColors.correct, AppColors.correct, Colors.white),
      _OptionState.wrong => (AppColors.wrong, AppColors.wrong, Colors.white),
      _OptionState.reveal => (AppColors.correctLight, AppColors.correct, AppColors.ink),
      _ => (AppColors.creamLight, AppColors.line, AppColors.ink),
    };
    final faded = state == _OptionState.removed || state == _OptionState.dim;
    Widget tile = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: state == _OptionState.idle ? 1 : 2),
        boxShadow: [
          BoxShadow(
            color: state == _OptionState.correct
                ? AppColors.correct.withValues(alpha: 0.45)
                : AppColors.cocoa.withValues(alpha: 0.10),
            blurRadius: state == _OptionState.correct ? 16 : 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: state == _OptionState.idle ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
            child: Row(
              children: [
                Text(
                  '$letter.',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: fg),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 16.5,
                      height: 1.3,
                      color: fg,
                      fontWeight: FontWeight.w600,
                      decoration: state == _OptionState.removed ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                if (state == _OptionState.correct || state == _OptionState.reveal || state == _OptionState.wrong)
                  Container(
                    margin: const EdgeInsets.only(left: 8),
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: state == _OptionState.wrong ? Colors.white : (state == _OptionState.correct ? Colors.white : AppColors.correct),
                    ),
                    child: Icon(
                      state == _OptionState.wrong ? Icons.close_rounded : Icons.check_rounded,
                      size: 20,
                      color: state == _OptionState.wrong
                          ? AppColors.wrong
                          : (state == _OptionState.correct ? AppColors.correct : Colors.white),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (state == _OptionState.wrong) {
      tile = AnimatedBuilder(
        animation: shake,
        builder: (_, child) => Transform.translate(
          offset: Offset(math.sin(shake.value * math.pi * 6) * 8 * (1 - shake.value), 0),
          child: child,
        ),
        child: tile,
      );
    }
    return Semantics(
      button: state == _OptionState.idle,
      label: '${context.tr('Option', 'Pilihan', 'الخيار')} $letter: $text',
      child: AnimatedOpacity(
        opacity: faded ? 0.45 : 1,
        duration: const Duration(milliseconds: 200),
        child: tile,
      ),
    );
  }
}

/// One of the two big buttons of a Yes/No question.
class _YesNoButton extends StatelessWidget {
  const _YesNoButton({
    required this.yes,
    required this.label,
    required this.state,
    required this.shake,
    required this.onTap,
  });

  final bool yes;
  final String label;
  final _OptionState state;
  final Animation<double> shake;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = yes ? AppColors.correct : AppColors.wrong;
    final (bg, border, fg) = switch (state) {
      _OptionState.correct => (AppColors.correct, AppColors.correct, Colors.white),
      _OptionState.wrong => (AppColors.wrong, AppColors.wrong, Colors.white),
      _OptionState.reveal => (AppColors.correctLight, AppColors.correct, AppColors.ink),
      _ => (AppColors.creamLight, accent.withValues(alpha: 0.55), AppColors.ink),
    };
    final filled = state == _OptionState.correct || state == _OptionState.wrong;
    Widget tile = Bouncy(
      onTap: state == _OptionState.idle ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 132,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: border, width: 2),
          boxShadow: [
            BoxShadow(
              color: (filled ? border : accent).withValues(alpha: filled ? 0.4 : 0.16),
              blurRadius: filled ? 16 : 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled ? Colors.white : accent.withValues(alpha: 0.12),
              ),
              child: Icon(yes ? Icons.check_rounded : Icons.close_rounded, color: accent, size: 36),
            ),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: fg)),
          ],
        ),
      ),
    );
    if (state == _OptionState.wrong) {
      tile = AnimatedBuilder(
        animation: shake,
        builder: (_, child) => Transform.translate(
          offset: Offset(math.sin(shake.value * math.pi * 6) * 8 * (1 - shake.value), 0),
          child: child,
        ),
        child: tile,
      );
    }
    return Semantics(
      button: state == _OptionState.idle,
      label: label,
      child: AnimatedOpacity(
        opacity: state == _OptionState.dim ? 0.45 : 1,
        duration: const Duration(milliseconds: 200),
        child: tile,
      ),
    );
  }
}

class _PowerCardButton extends StatelessWidget {
  const _PowerCardButton({
    required this.icon,
    required this.label,
    required this.count,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = enabled && count > 0;
    return Tooltip(
      message: context.tr('$label power card ($count left)', 'Kad kuasa $label (tinggal $count)',
          'بطاقة $label (متبقٍ $count)'),
      child: Bouncy(
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: active ? 1 : 0.45,
          child: Container(
            width: 50,
            height: 62,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFBEFD3), Color(0xFFEBD3A0)],
              ),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.goldDeep, width: 1.4),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, color: AppColors.cocoaLight, size: 22),
                      Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                Positioned(
                  right: -5,
                  bottom: -5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.cocoaLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'x$count',
                      style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
