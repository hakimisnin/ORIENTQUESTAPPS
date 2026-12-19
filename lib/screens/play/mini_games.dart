import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/content.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

final _letter = RegExp(r'\p{L}', unicode: true);

/// Scramble: spell the answer to [question] from shuffled letter tiles.
/// Calls [onDone] once with whether the spelling was right.
class ScrambleBoard extends StatefulWidget {
  const ScrambleBoard({super.key, required this.question, required this.onDone});

  final Question question;
  final ValueChanged<bool> onDone;

  @override
  State<ScrambleBoard> createState() => _ScrambleBoardState();
}

class _ScrambleBoardState extends State<ScrambleBoard> {
  final _rnd = math.Random();
  late final List<String> _chars; // answer characters, upper-cased
  late final List<int> _slots; // index in _chars of each letter slot
  late final List<String> _tiles;
  final List<int> _placed = [];
  bool? _result;

  @override
  void initState() {
    super.initState();
    _chars = widget.question.correctText.toUpperCase().split('');
    _slots = [
      for (var i = 0; i < _chars.length; i++)
        if (_letter.hasMatch(_chars[i])) i,
    ];
    const extras = 'AEIOUNRSTLMH';
    _tiles = [
      for (final i in _slots) _chars[i],
      for (var i = 0; i < 2; i++) extras[_rnd.nextInt(extras.length)],
    ]..shuffle(_rnd);
  }

  String get _answerLetters => [for (final i in _slots) _chars[i]].join();

  void _place(int tile) {
    if (_result != null || _placed.contains(tile) || _placed.length >= _slots.length) return;
    HapticFeedback.selectionClick();
    setState(() => _placed.add(tile));
  }

  void _unplace(int slot) {
    if (_result != null || slot >= _placed.length) return;
    setState(() => _placed.removeAt(slot));
  }

  void _check() {
    final ok = _placed.map((i) => _tiles[i]).join() == _answerLetters;
    setState(() => _result = ok);
    widget.onDone(ok);
  }

  @override
  Widget build(BuildContext context) {
    final full = _placed.length == _slots.length;
    final slotColor = _result == null ? null : (_result! ? AppColors.correct : AppColors.wrong);
    // Lay the slots out word by word; spaces, hyphens and apostrophes are
    // printed between them.
    final words = <List<Widget>>[[]];
    var slot = 0;
    for (var i = 0; i < _chars.length; i++) {
      final c = _chars[i];
      if (_letter.hasMatch(c)) {
        final s = slot++;
        words.last.add(GestureDetector(
          onTap: () => _unplace(s),
          child: LetterTile(
            letter: s < _placed.length ? _tiles[_placed[s]] : '',
            slot: true,
            color: slotColor,
          ),
        ));
      } else if (c == ' ') {
        words.add([]);
      } else {
        words.last.add(Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(c, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        ));
      }
    }
    return Column(
      children: [
        CreamCard(
          borderColor: AppColors.gold.withValues(alpha: 0.6),
          child: Column(
            children: [
              OrnamentLabel(context.tr('Spell the answer', 'Eja jawapannya', 'تهجَّ الإجابة')),
              const SizedBox(height: 12),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  widget.question.text.replaceAll(RegExp(r'_{3,}'), '_____'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 17.5, height: 1.4, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                context.tr('${_slots.length} letters', '${_slots.length} huruf', '${_slots.length} حرفًا'),
                style: const TextStyle(color: AppColors.inkSoft, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 16,
            runSpacing: 8,
            children: [
              for (final w in words)
                if (w.isNotEmpty) Wrap(spacing: 4, runSpacing: 4, children: w),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _tiles.length; i++)
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: _placed.contains(i) ? 0.25 : 1,
                  child: Bouncy(onTap: () => _place(i), child: LetterTile(letter: _tiles[i])),
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        if (_result == null)
          Row(
            children: [
              Expanded(
                child: TactileButton(
                  label: context.tr('Clear', 'Padam', 'مسح'),
                  style: TactileStyle.cream,
                  onPressed: _placed.isEmpty ? null : () => setState(_placed.clear),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TactileButton(
                  label: context.tr('Check', 'Semak', 'تحقق'),
                  style: TactileStyle.green,
                  onPressed: full ? _check : null,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class LetterTile extends StatelessWidget {
  const LetterTile({super.key, required this.letter, this.slot = false, this.color});
  final String letter;
  final bool slot;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final empty = letter.isEmpty;
    return Container(
      width: 34,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: slot && empty ? AppColors.parchment : const Color(0xFFF3DDB0),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color ?? AppColors.goldDeep, width: color != null ? 2.4 : 1.2),
        boxShadow: empty ? null : const [BoxShadow(color: Color(0xFF9C7034), offset: Offset(0, 3))],
      ),
      child: Text(
        letter,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          fontFamily: AppText.serif,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

/// Matching: tap a question, then its answer, until every pair is found.
/// Calls [onDone] with the ids of questions that needed more than one try.
class MatchingBoard extends StatefulWidget {
  const MatchingBoard({super.key, required this.pairs, required this.onDone});

  final List<Question> pairs;
  final ValueChanged<Set<String>> onDone;

  @override
  State<MatchingBoard> createState() => _MatchingBoardState();
}

class _MatchingBoardState extends State<MatchingBoard> {
  late final List<Question> _right = [...widget.pairs]..shuffle();
  final Set<String> _matched = {};
  final Set<String> _missed = {};
  String? _selected;
  String? _wrongFlash;

  void _tapRight(Question q) {
    if (_selected == null || _matched.contains(q.id)) return;
    if (q.id == _selected) {
      HapticFeedback.mediumImpact();
      setState(() {
        _matched.add(q.id);
        _selected = null;
      });
      if (_matched.length == widget.pairs.length) widget.onDone(_missed);
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _missed.add(_selected!);
        _wrongFlash = q.id;
      });
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) setState(() => _wrongFlash = null);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CreamCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              const Icon(Icons.compare_arrows_rounded, color: AppColors.goldDeep),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr(
                    'Tap a question, then its answer.',
                    'Ketik satu soalan, kemudian jawapannya.',
                    'اضغط على سؤال ثم على إجابته.',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                '${_matched.length}/${widget.pairs.length}',
                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.goldDeep),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Column(
                  children: [
                    for (final q in widget.pairs)
                      _MatchTile(
                        text: q.text.replaceAll(RegExp(r'_{3,}'), '____'),
                        small: true,
                        state: _matched.contains(q.id)
                            ? _TileState.done
                            : (_selected == q.id ? _TileState.selected : _TileState.idle),
                        onTap: () => setState(() => _selected = q.id),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 4,
                child: Column(
                  children: [
                    for (final q in _right)
                      _MatchTile(
                        text: q.correctText,
                        state: _matched.contains(q.id)
                            ? _TileState.done
                            : (_wrongFlash == q.id ? _TileState.wrong : _TileState.idle),
                        onTap: () => _tapRight(q),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _TileState { idle, selected, done, wrong }

class _MatchTile extends StatelessWidget {
  const _MatchTile({
    required this.text,
    required this.state,
    required this.onTap,
    this.small = false,
  });

  final String text;
  final _TileState state;
  final VoidCallback onTap;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final (bg, border) = switch (state) {
      _TileState.selected => (AppColors.goldLight, AppColors.goldDeep),
      _TileState.done => (AppColors.correctLight, AppColors.correct),
      _TileState.wrong => (AppColors.wrongLight, AppColors.wrong),
      _TileState.idle => (AppColors.creamLight, AppColors.line),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedOpacity(
        opacity: state == _TileState.done ? 0.55 : 1,
        duration: const Duration(milliseconds: 250),
        child: Bouncy(
          onTap: state == _TileState.done ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 84),
            padding: const EdgeInsets.all(10),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border, width: state == _TileState.idle ? 1 : 2),
              boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 3))],
            ),
            child: Text(
              text,
              style: TextStyle(
                fontSize: small ? 12.5 : 14.5,
                height: 1.25,
                fontWeight: small ? FontWeight.w500 : FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------- Bantu Maskot ---

const _replyIcons = <IconData>[
  Icons.menu_book_rounded,
  Icons.explore_rounded,
  Icons.history_edu_rounded,
  Icons.sailing_rounded,
  Icons.auto_stories_rounded,
  Icons.lightbulb_rounded,
  Icons.public_rounded,
  Icons.star_rounded,
];

/// Bantu Maskot: the mascot asks the question in a chat bubble and the
/// player picks a reply card, then sends it. Calls [onSend] once with the
/// index of the chosen option.
class ChatBoard extends StatefulWidget {
  const ChatBoard({
    super.key,
    required this.question,
    required this.locked,
    required this.onSend,
  });

  final Question question;

  /// True once the step is answered: the cards lock and show the result.
  final bool locked;
  final ValueChanged<int> onSend;

  @override
  State<ChatBoard> createState() => _ChatBoardState();
}

enum _ReplyState { idle, selected, correct, wrong, dim }

class _ChatBoardState extends State<ChatBoard> {
  late final List<IconData> _icons = [..._replyIcons]..shuffle();
  int? _selected;
  bool _sent = false;

  void _pick(int i) {
    if (_sent || widget.locked) return;
    HapticFeedback.selectionClick();
    setState(() => _selected = i);
  }

  void _send() {
    final i = _selected;
    if (i == null || _sent || widget.locked) return;
    HapticFeedback.mediumImpact();
    setState(() => _sent = true);
    widget.onSend(i);
  }

  _ReplyState _stateOf(int i) {
    if (!widget.locked) return i == _selected ? _ReplyState.selected : _ReplyState.idle;
    if (i == widget.question.answer) return _ReplyState.correct;
    if (i == _selected) return _ReplyState.wrong;
    return _ReplyState.dim;
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    final n = q.options.length;
    final picked = _selected;
    final right = picked == q.answer;
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Image.asset(
              'assets/images/mascot_wave.png',
              height: 118,
              errorBuilder: (_, _, _) => const SizedBox(width: 80, height: 118),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ChatBubble(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(
                        'Friend! Help me answer this so I can carry on the mission:',
                        'Kawan! Bantu saya jawab soalan ini untuk teruskan misi:',
                        'يا صديقي! ساعدني في الإجابة عن هذا لأواصل المهمة:',
                      ),
                      style: const TextStyle(fontSize: 13, color: AppColors.inkSoft, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        q.text.replaceAll(RegExp(r'_{3,}'), '_____'),
                        style: const TextStyle(
                          fontSize: 17,
                          height: 1.35,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (_sent && picked != null) ...[
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.72),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFBEFD3), Color(0xFFE9C987)],
                  ),
                  borderRadius: const BorderRadiusDirectional.only(
                    topStart: Radius.circular(18),
                    topEnd: Radius.circular(18),
                    bottomStart: Radius.circular(18),
                    bottomEnd: Radius.circular(4),
                  ),
                  border: Border.all(color: AppColors.goldDeep),
                ),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    q.options[picked],
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.ink),
                  ),
                ),
              ),
            ),
          ),
          if (widget.locked) ...[
            const SizedBox(height: 10),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _ChatBubble(
                color: right ? AppColors.correctLight : AppColors.wrongLight,
                borderColor: right ? AppColors.correct : AppColors.wrong,
                child: Text(
                  right
                      ? context.tr(
                          'Thank you, friend! The mission goes on!',
                          'Terima kasih, kawan! Misi diteruskan!',
                          'شكرًا يا صديقي! تستمر المهمة!',
                        )
                      : context.tr(
                          'Oh no, that’s not it! Let’s check the right answer below.',
                          'Alamak, bukan itu! Mari lihat jawapan yang betul di bawah.',
                          'أوه، ليست هذه! لنرَ الإجابة الصحيحة في الأسفل.',
                        ),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: right ? AppColors.correct : AppColors.wrong,
                  ),
                ),
              ),
            ),
          ],
        ],
        const SizedBox(height: 16),
        if (!_sent)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.creamLight,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.line),
              ),
              child: Text(
                context.tr('Pick an answer to reply:', 'Pilih jawapan untuk membalas:', 'اختر إجابة للرد:'),
                style: const TextStyle(fontSize: 13.5, color: AppColors.inkSoft, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        const SizedBox(height: 12),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              for (var r = 0; r < n; r += 2)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _ReplyCard(
                            icon: _icons[r % _icons.length],
                            text: q.options[r],
                            state: _stateOf(r),
                            onTap: () => _pick(r),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: r + 1 < n
                              ? _ReplyCard(
                                  icon: _icons[(r + 1) % _icons.length],
                                  text: q.options[r + 1],
                                  state: _stateOf(r + 1),
                                  onTap: () => _pick(r + 1),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (!_sent && !widget.locked) ...[
          const SizedBox(height: 6),
          TactileButton(
            label: context.tr('Send Reply', 'Hantar Balasan', 'إرسال الرد'),
            icon: Icons.send_rounded,
            style: TactileStyle.gold,
            onPressed: picked == null ? null : _send,
          ),
        ],
      ],
    );
  }
}

/// A chat bubble with a small tail pointing at the mascot (start side).
class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.child,
    this.color = AppColors.creamLight,
    this.borderColor = AppColors.line,
  });

  final Widget child;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final side = BorderSide(color: borderColor, width: 1.2);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: 1.2),
            boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 10, offset: Offset(0, 4))],
          ),
          child: child,
        ),
        PositionedDirectional(
          start: -7,
          bottom: 20,
          child: Transform.rotate(
            angle: math.pi / 4,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: color,
                border: rtl ? Border(top: side, right: side) : Border(left: side, bottom: side),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReplyCard extends StatelessWidget {
  const _ReplyCard({
    required this.icon,
    required this.text,
    required this.state,
    required this.onTap,
  });

  final IconData icon;
  final String text;
  final _ReplyState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selected = state == _ReplyState.selected;
    final border = switch (state) {
      _ReplyState.selected => AppColors.goldDeep,
      _ReplyState.correct => AppColors.correct,
      _ReplyState.wrong => AppColors.wrong,
      _ => AppColors.line,
    };
    final bg = switch (state) {
      _ReplyState.correct => AppColors.correctLight,
      _ReplyState.wrong => AppColors.wrongLight,
      _ => AppColors.creamLight,
    };
    final badge = switch (state) {
      _ReplyState.selected => (Icons.check_circle_rounded, AppColors.correct),
      _ReplyState.correct => (Icons.check_circle_rounded, AppColors.correct),
      _ReplyState.wrong => (Icons.cancel_rounded, AppColors.wrong),
      _ => null,
    };
    final tappable = state == _ReplyState.idle || selected;
    return Semantics(
      button: tappable,
      selected: selected,
      label: text,
      child: AnimatedOpacity(
        opacity: state == _ReplyState.dim ? 0.5 : 1,
        duration: const Duration(milliseconds: 200),
        child: Bouncy(
          onTap: tappable ? onTap : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            constraints: const BoxConstraints(minHeight: 132),
            decoration: BoxDecoration(
              color: selected ? null : bg,
              gradient: selected
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFFF6DC), Color(0xFFF2DCA6)],
                    )
                  : null,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border, width: state == _ReplyState.idle || state == _ReplyState.dim ? 1 : 2.4),
              boxShadow: [
                BoxShadow(
                  color: selected ? AppColors.gold.withValues(alpha: 0.55) : const Color(0x14000000),
                  blurRadius: selected ? 16 : 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 16, 10, 14),
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.parchment,
                            border: Border.all(color: AppColors.goldDeep.withValues(alpha: 0.5)),
                          ),
                          child: Icon(icon, size: 32, color: AppColors.cocoaLight),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          text,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.25,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (badge != null)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Icon(badge.$1, color: badge.$2, size: 24),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------ Peti Rahsia ---

enum _KeyState { idle, correct, wrong, dim }

/// Peti Rahsia: drag the key with the right answer onto the chest's lock.
/// Calls [onDrop] once with the index of the key that was dropped.
class ChestBoard extends StatefulWidget {
  const ChestBoard({
    super.key,
    required this.question,
    required this.number,
    required this.total,
    required this.locked,
    required this.onDrop,
  });

  final Question question;

  /// Question number shown on the card ("Question 1/5").
  final int number;
  final int total;

  /// True once the step is answered (or timed out): keys lock and the right
  /// one is shown.
  final bool locked;
  final ValueChanged<int> onDrop;

  @override
  State<ChestBoard> createState() => _ChestBoardState();
}

class _ChestBoardState extends State<ChestBoard> with TickerProviderStateMixin {
  late final AnimationController _pulse;
  late final AnimationController _shake;
  int? _dropped;

  bool get _opened => _dropped != null && _dropped == widget.question.answer;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
  }

  @override
  void dispose() {
    _pulse.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _accept(int i) {
    if (widget.locked || _dropped != null) return;
    setState(() => _dropped = i);
    if (i == widget.question.answer) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
      _shake.forward(from: 0);
    }
    widget.onDrop(i);
  }

  _KeyState _keyState(int i) {
    if (!widget.locked) return _KeyState.idle;
    if (i == widget.question.answer) return _KeyState.correct;
    if (i == _dropped) return _KeyState.wrong;
    return _KeyState.dim;
  }

  Widget _key(int i) {
    final label = widget.question.options[i];
    final state = _keyState(i);
    final glyph = _KeyGlyph(label: label, state: state);
    if (widget.locked || _dropped != null) return glyph;
    return Draggable<int>(
      data: i,
      feedback: Material(
        type: MaterialType.transparency,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 116,
            child: _KeyGlyph(label: label, state: _KeyState.correct, lifted: true),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.25, child: glyph),
      onDragStarted: HapticFeedback.selectionClick,
      child: glyph,
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    return Column(
      children: [
        const SizedBox(height: 22),
        Stack(
          clipBehavior: Clip.none,
          children: [
            CreamCard(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              borderColor: AppColors.gold.withValues(alpha: 0.6),
              child: Column(
                children: [
                  OrnamentLabel(context.tr(
                    'Question ${widget.number}/${widget.total}',
                    'Soalan ${widget.number}/${widget.total}',
                    'السؤال ${widget.number}/${widget.total}',
                  )),
                  const SizedBox(height: 14),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      q.text.replaceAll(RegExp(r'_{3,}'), '_____'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 19,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            PositionedDirectional(
              top: -30,
              end: 6,
              child: IgnorePointer(
                child: Image.asset(
                  'assets/images/mascot_wave.png',
                  height: 60,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        DragTarget<int>(
          onWillAcceptWithDetails: (_) => !widget.locked && _dropped == null,
          onAcceptWithDetails: (d) => _accept(d.data),
          builder: (context, candidates, rejected) {
            final hover = candidates.isNotEmpty;
            return AnimatedBuilder(
              animation: Listenable.merge([_pulse, _shake]),
              builder: (context, _) {
                final dx = math.sin(_shake.value * math.pi * 6) * 10 * (1 - _shake.value);
                final glow = _opened ? 1.0 : (hover ? 0.95 : 0.35 + 0.3 * _pulse.value);
                return Transform.translate(
                  offset: Offset(dx, 0),
                  child: _chestArea(hover: hover, glow: glow),
                );
              },
            );
          },
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.7), width: 1.4),
            boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 4))],
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < q.options.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _key(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (!widget.locked)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.creamLight,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.line),
            ),
            child: Text(
              context.tr(
                'Drag the right key to the chest’s lock!',
                'Seret kunci yang betul ke mangga peti!',
                'اسحب المفتاح الصحيح إلى قفل الصندوق!',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, color: AppColors.inkSoft, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }

  Widget _chestArea({required bool hover, required double glow}) {
    final opened = _opened;
    final wrong = _dropped != null && !opened;
    final glowColor = opened ? const Color(0xFFFFD86B) : (wrong ? AppColors.wrong : AppColors.gold);
    const sparkles = <(double, double, double)>[
      (-0.62, -0.55, 22.0),
      (0.6, -0.62, 18.0),
      (-0.78, 0.1, 14.0),
      (0.8, 0.0, 20.0),
      (-0.3, -0.85, 14.0),
      (0.32, -0.9, 16.0),
    ];
    return SizedBox(
      width: double.infinity,
      height: 236,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Glass platform under the chest.
          Positioned(
            bottom: 6,
            child: Container(
              width: 270,
              height: 62,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radius.elliptical(135, 31)),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white.withValues(alpha: 0.9), AppColors.parchment],
                ),
                border: Border.all(color: hover ? AppColors.goldDeep : AppColors.line, width: hover ? 2 : 1),
                boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 12, offset: Offset(0, 6))],
              ),
            ),
          ),
          // Glow behind the chest.
          IgnorePointer(
            child: Container(
              width: 280,
              height: 220,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radius.elliptical(140, 110)),
                gradient: RadialGradient(
                  colors: [
                    glowColor.withValues(alpha: 0.5 * glow),
                    glowColor.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          for (final (x, y, size) in sparkles)
            Positioned.fill(
              child: IgnorePointer(
                child: Align(
                  alignment: Alignment(x, y),
                  child: Opacity(
                    opacity: (wrong ? 0.2 : glow).clamp(0.0, 1.0),
                    child: Icon(Icons.auto_awesome, size: size, color: AppColors.gold),
                  ),
                ),
              ),
            ),
          Positioned(
            bottom: 28,
            child: SizedBox(
              width: 220,
              height: 168,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      child: SizedBox.expand(
                        key: ValueKey(opened),
                        child: CustomPaint(painter: _ChestPainter(open: opened)),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment(0, opened ? 0.2 : 0.0),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: 46,
                      height: 54,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFF6DC9A), Color(0xFFC89A45)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: hover ? Colors.white : const Color(0xFF8A6024),
                          width: hover ? 2.6 : 1.6,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: hover ? Colors.white.withValues(alpha: 0.9) : const Color(0x55000000),
                            blurRadius: hover ? 14 : 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        opened ? Icons.lock_open_rounded : Icons.lock_rounded,
                        color: opened ? AppColors.correct : (wrong ? AppColors.wrong : AppColors.cocoa),
                        size: 30,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One draggable key with its answer printed on a tag.
class _KeyGlyph extends StatelessWidget {
  const _KeyGlyph({required this.label, required this.state, this.lifted = false});

  final String label;
  final _KeyState state;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final keyColor = switch (state) {
      _KeyState.correct => const Color(0xFFE2B33C),
      _KeyState.wrong => const Color(0xFFB0675E),
      _KeyState.dim => const Color(0xFFBFA98A),
      _KeyState.idle => const Color(0xFFC49A52),
    };
    final (tagBg, tagBorder, tagText) = switch (state) {
      _KeyState.correct => (AppColors.correctLight, AppColors.correct, AppColors.correct),
      _KeyState.wrong => (AppColors.wrongLight, AppColors.wrong, AppColors.wrong),
      _ => (AppColors.creamLight, AppColors.line, AppColors.ink),
    };
    return Opacity(
      opacity: state == _KeyState.dim ? 0.55 : 1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 78,
            child: Center(
              child: Transform.rotate(
                angle: -math.pi / 4,
                child: Icon(
                  Icons.vpn_key_rounded,
                  size: lifted ? 72 : 62,
                  color: keyColor,
                  shadows: [
                    Shadow(
                      color: state == _KeyState.correct || lifted
                          ? const Color(0xAAFFD86B)
                          : const Color(0x55000000),
                      blurRadius: state == _KeyState.correct || lifted ? 14 : 3,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 40),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
            decoration: BoxDecoration(
              color: tagBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tagBorder, width: state == _KeyState.idle || state == _KeyState.dim ? 1 : 2),
              boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 2))],
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, height: 1.2, fontWeight: FontWeight.w800, color: tagText),
            ),
          ),
        ],
      ),
    );
  }
}

/// A wooden treasure chest with gold bands, closed or open.
class _ChestPainter extends CustomPainter {
  const _ChestPainter({required this.open});
  final bool open;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const woodDark = Color(0xFF6A3F1C);
    const wood = Color(0xFF8E5A2C);
    const woodLight = Color(0xFFAD7440);
    const rivet = Color(0xFF8A6024);
    final edge = Paint()
      ..color = const Color(0xFF4A2A12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    Paint gold(Rect r) => Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF3D48E), Color(0xFFB98835)],
      ).createShader(r);
    final plank = Paint()
      ..color = woodDark.withValues(alpha: 0.7)
      ..strokeWidth = 1.6;

    final bandXs = [(w * 0.13, w * 0.22), (w * 0.78, w * 0.87)];
    final body = RRect.fromLTRBR(w * 0.06, h * 0.46, w * 0.94, h * 0.97, Radius.circular(w * 0.04));

    // Raised lid, behind the chest.
    final openLid = RRect.fromRectAndCorners(
      Rect.fromLTRB(w * 0.09, h * 0.04, w * 0.91, h * 0.30),
      topLeft: const Radius.circular(12),
      topRight: const Radius.circular(12),
    );
    if (open) {
      canvas.drawRRect(
        openLid,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [wood, woodDark],
          ).createShader(openLid.outerRect),
      );
      canvas.save();
      canvas.clipRRect(openLid);
      for (final (a, b) in bandXs) {
        final r = Rect.fromLTRB(a, h * 0.04, b, h * 0.30);
        canvas.drawRect(r, gold(r));
      }
      final lidBand = Rect.fromLTRB(w * 0.09, h * 0.24, w * 0.91, h * 0.30);
      canvas.drawRect(lidBand, gold(lidBand));
      canvas.restore();
      canvas.drawRRect(openLid, edge);
    }

    // Body.
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [wood, woodDark],
        ).createShader(body.outerRect),
    );
    for (final y in [0.63, 0.80]) {
      canvas.drawLine(Offset(w * 0.06, h * y), Offset(w * 0.94, h * y), plank);
    }

    if (open) {
      // Opening of the chest with golden light rising from it.
      final mouth = RRect.fromLTRBR(w * 0.09, h * 0.40, w * 0.91, h * 0.52, const Radius.circular(8));
      canvas.drawRRect(mouth, Paint()..color = const Color(0xFF3A2010));
      final light = Rect.fromLTRB(w * 0.12, h * 0.02, w * 0.88, h * 0.46);
      canvas.drawRect(
        light,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Color(0xCCFFE9A8), Color(0x00FFE9A8)],
          ).createShader(light),
      );
      for (var i = 0; i < 5; i++) {
        canvas.drawCircle(
          Offset(w * (0.25 + i * 0.125), h * (0.44 - (i.isEven ? 0.02 : 0.0))),
          w * 0.045,
          Paint()..color = const Color(0xFFF0C552),
        );
      }
    } else {
      // Domed lid.
      final lid = RRect.fromRectAndCorners(
        Rect.fromLTRB(w * 0.06, h * 0.12, w * 0.94, h * 0.50),
        topLeft: Radius.elliptical(w * 0.2, h * 0.24),
        topRight: Radius.elliptical(w * 0.2, h * 0.24),
      );
      canvas.drawRRect(
        lid,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [woodLight, wood],
          ).createShader(lid.outerRect),
      );
      canvas.save();
      canvas.clipRRect(lid);
      canvas.drawLine(Offset(w * 0.06, h * 0.31), Offset(w * 0.94, h * 0.31), plank);
      for (final (a, b) in bandXs) {
        final r = Rect.fromLTRB(a, h * 0.12, b, h * 0.50);
        canvas.drawRect(r, gold(r));
      }
      final lidBand = Rect.fromLTRB(w * 0.06, h * 0.43, w * 0.94, h * 0.50);
      canvas.drawRect(lidBand, gold(lidBand));
      canvas.restore();
      canvas.drawRRect(lid, edge);
    }

    // Bands and rivets on the body.
    canvas.save();
    canvas.clipRRect(body);
    for (final (a, b) in bandXs) {
      final r = Rect.fromLTRB(a, h * 0.46, b, h * 0.97);
      canvas.drawRect(r, gold(r));
    }
    final foot = Rect.fromLTRB(w * 0.06, h * 0.90, w * 0.94, h * 0.97);
    canvas.drawRect(foot, gold(foot));
    canvas.restore();
    for (final (a, b) in bandXs) {
      for (final y in [0.56, 0.70, 0.84]) {
        canvas.drawCircle(Offset((a + b) / 2, h * y), w * 0.013, Paint()..color = rivet);
      }
    }
    canvas.drawRRect(body, edge);
  }

  @override
  bool shouldRepaint(_ChestPainter oldDelegate) => oldDelegate.open != open;
}
