import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'quiz_launcher.dart';

/// Topic selection (GAME PAGE): a winding path through Topics 1–9, with
/// the selected topic's four levels listed underneath. (In code a topic is
/// a "level" and its levels are "stages".)
class GameMapScreen extends StatefulWidget {
  const GameMapScreen({super.key, this.initialLevel, this.embedded = false});

  /// Level to show first; the current level when null.
  final int? initialLevel;

  /// Shown as the Game tab: no back button.
  final bool embedded;

  @override
  State<GameMapScreen> createState() => _GameMapScreenState();
}

class _GameMapScreenState extends State<GameMapScreen> with SingleTickerProviderStateMixin {
  late int _selected = widget.initialLevel ?? AppScope.read(context).currentLevel;
  int? _stage; // chosen stage of the selected level (null = next unfinished)
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);
  late final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        final offset = math.max(0.0, _PathMap.offsetFor(_selected));
        _scroll.jumpTo(offset);
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final pct = (s.courseProgress * 100).round();
    final unlocked = s.isUnlocked(_selected);
    final l = context.lang;
    final level = levelOf(_selected);
    final stage = _stage ?? s.nextStageOf(_selected);
    return Scaffold(
      body: PatternBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 0),
                child: GlassPanel(
                  padding: const EdgeInsets.fromLTRB(8, 10, 14, 14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          if (!widget.embedded)
                            IconButton(
                              tooltip: Tx.back(l),
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const BackButtonIcon(),
                              color: AppColors.goldLight,
                            ),
                          if (widget.embedded) const SizedBox(width: 6),
                          Image.asset('assets/images/logo.png', height: 50),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'ORIENTALISM QUEST',
                                  style: TextStyle(
                                    fontFamily: AppText.serif,
                                    color: AppColors.goldLight,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 18,
                                  ),
                                ),
                                Text(
                                  trIn(
                                    l,
                                    'Orientalism Subject Education',
                                    'Pendidikan Subjek Orientalisme',
                                    'تعليم مادة الاستشراق',
                                  ),
                                  style: const TextStyle(color: AppColors.goldLight, fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _showGuide(context),
                            icon: const Icon(Icons.description_outlined, size: 18),
                            label: Text(trIn(l, 'GUIDE', 'PANDUAN', 'الدليل')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.goldLight,
                              side: BorderSide(color: AppColors.goldLight.withValues(alpha: 0.6)),
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: GoldProgressBar(
                                value: s.courseProgress,
                                height: 22,
                                label: Tx.completed(l, pct),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.star_rounded, color: Color(0xFFF2C75C), size: 26),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(10, 16, 10, 16),
                  child: _PathMap(
                    selected: _selected,
                    pulse: _pulse,
                    onTap: (u) => setState(() {
                      _selected = u;
                      _stage = null;
                    }),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: GlassPanel(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Column(
                      key: ValueKey(_selected),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${Tx.level(l, _selected)}: ${level.title(l)}',
                          style: const TextStyle(
                            color: AppColors.goldLight,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${level.unitsLabel(l)} · ${Tx.questions(l, level.questionCount)} · '
                          '${trIn(l, '${level.stageCount} levels', '${level.stageCount} level', '${level.stageCount} مستويات')}',
                          style: TextStyle(color: AppColors.goldLight.withValues(alpha: 0.85), fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          unlocked
                              ? level.blurb(l)
                              : trIn(
                                  l,
                                  'Locked: complete Topic ${_selected - 1} first to unlock this topic.',
                                  'Berkunci: selesaikan Topik ${_selected - 1} dahulu untuk membuka topik ini.',
                                  'مقفل: أكمل الموضوع ${_selected - 1} أولًا لفتح هذا الموضوع.',
                                ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: AppColors.goldLight.withValues(alpha: 0.9), fontSize: 14),
                        ),
                        if (unlocked) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 58,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: [
                                for (var st = 1; st <= level.stageCount; st++)
                                  _StageChip(
                                    stage: st,
                                    stars: s.stageProgress(_selected, st).stars,
                                    unlocked: s.isStageUnlocked(_selected, st),
                                    selected: st == stage,
                                    onTap: () => setState(() => _stage = st),
                                  ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        TactileButton(
                          key: const ValueKey('enter-level'),
                          label: !unlocked
                              ? trIn(l, 'Locked', 'Berkunci', 'مقفل')
                              : !s.isStageUnlocked(_selected, stage)
                              ? trIn(
                                  l,
                                  'Finish Level ${stage - 1} first',
                                  'Selesaikan Level ${stage - 1} dahulu',
                                  'أكمل المستوى ${stage - 1} أولًا',
                                )
                              : trIn(
                                  l,
                                  'Play ${Tx.stage(l, stage)}',
                                  'Main ${Tx.stage(l, stage)}',
                                  'العب ${Tx.stage(l, stage)}',
                                ),
                          icon: unlocked && s.isStageUnlocked(_selected, stage)
                              ? Icons.play_arrow_rounded
                              : Icons.lock_rounded,
                          onPressed: unlocked && s.isStageUnlocked(_selected, stage)
                              ? () => startStage(context, _selected, stage: stage)
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showGuide(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.creamLight,
      showDragHandle: true,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sheet.tr('How to play', 'Cara bermain', 'طريقة اللعب'),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              _GuideLine(
                Icons.route_rounded,
                sheet.tr(
                  'There are 9 topics, one for each question paper (40, 50 or 60 questions). Each topic is a chain of 4 levels that share out the paper’s questions, so you play every question in it.',
                  'Terdapat 9 topik, satu bagi setiap kertas soalan (40, 50 atau 60 soalan). Setiap topik ialah rantaian 4 level yang berkongsi soalan kertas itu, jadi anda akan menjawab setiap soalan di dalamnya.',
                  'هناك 9 مواضيع، لكل ورقة أسئلة موضوع (40 أو 50 أو 60 سؤالًا). كل موضوع سلسلة من 4 مستويات تتقاسم أسئلة الورقة، فتجيب عن كل أسئلتها.',
                ),
              ),
              _GuideLine(
                Icons.extension_rounded,
                sheet.tr(
                  'Levels mix four games: Puzzle (i–iv statements), Fill in the Blank, Scramble (spell the answer) and Matching (pair questions with answers).',
                  'Setiap level menggabungkan empat permainan: Teka-teki (pernyataan i–iv), Isi Tempat Kosong, Susun Huruf (eja jawapan) dan Padanan (padankan soalan dengan jawapan).',
                  'تجمع المستويات أربع ألعاب: اللغز (عبارات i–iv)، واملأ الفراغ، وترتيب الحروف (تهجئة الإجابة)، والمطابقة (اربط الأسئلة بإجاباتها).',
                ),
              ),
              _GuideLine(
                Icons.lock_open_rounded,
                sheet.tr(
                  'Score 60% or more to pass a level and open the next. Pass every level to unlock the next topic.',
                  'Dapatkan 60% atau lebih untuk melepasi level dan membuka level seterusnya. Lepasi semua level untuk membuka topik seterusnya.',
                  'احصل على 60٪ أو أكثر لاجتياز المستوى وفتح التالي. اجتز كل المستويات لفتح الموضوع التالي.',
                ),
              ),
              _GuideLine(
                Icons.favorite_rounded,
                sheet.tr(
                  'You have 5 hearts. A wrong answer costs one; they refill over time or through a practice round.',
                  'Anda ada 5 nyawa. Jawapan salah akan menolak satu nyawa; ia diisi semula dari semasa ke semasa atau melalui pusingan latihan.',
                  'لديك 5 قلوب. تكلّفك الإجابة الخاطئة قلبًا؛ وتُستعاد مع الوقت أو عبر جولة تدريبية.',
                ),
              ),
              _GuideLine(
                Icons.timer_rounded,
                sheet.tr(
                  'Multiple-choice and Secret Chest questions have a timer. Running out of time counts as a wrong answer.',
                  'Soalan aneka pilihan dan Peti Rahsia mempunyai pemasa. Jika masa tamat, ia dikira sebagai jawapan salah.',
                  'لأسئلة الاختيار من متعدد والصندوق السري مؤقّت. انتهاء الوقت يُحسب إجابة خاطئة.',
                ),
              ),
              _GuideLine(
                Icons.style_rounded,
                sheet.tr(
                  'Kad Kuasa (Power Cards): 50:50 removes two wrong options, +10s adds time, Hint shows a line from the notes.',
                  'Kad Kuasa: 50:50 membuang dua pilihan salah, +10s menambah masa, Petunjuk memaparkan satu ayat daripada nota.',
                  'بطاقات القوة: 50:50 تحذف خيارين خاطئين، و+10 ثوانٍ تضيف وقتًا، والتلميح يعرض سطرًا من الملاحظات.',
                ),
              ),
              _GuideLine(
                Icons.star_rounded,
                sheet.tr(
                  'Stars: 1 for passing, 2 for 80%+, 3 for a perfect score. Earn XP for every correct answer.',
                  'Bintang: 1 untuk lulus, 2 untuk 80%+, 3 untuk markah penuh. Dapatkan XP bagi setiap jawapan betul.',
                  'النجوم: نجمة للنجاح، ونجمتان لـ 80٪ فأكثر، وثلاث للعلامة الكاملة. اكسب نقاط خبرة عن كل إجابة صحيحة.',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideLine extends StatelessWidget {
  const _GuideLine(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.goldDeep),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 15, height: 1.35))),
      ],
    ),
  );
}

/// One stage button in the selected level's stage list.
class _StageChip extends StatelessWidget {
  const _StageChip({
    required this.stage,
    required this.stars,
    required this.unlocked,
    required this.selected,
    required this.onTap,
  });

  final int stage;
  final int stars;
  final bool unlocked;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Bouncy(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 64,
          decoration: BoxDecoration(
            color: selected ? AppColors.goldLight : Colors.white.withValues(alpha: unlocked ? 0.18 : 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.gold : AppColors.goldLight.withValues(alpha: 0.4),
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!unlocked)
                Icon(Icons.lock_rounded, size: 18, color: selected ? AppColors.ink : AppColors.goldLight)
              else
                Text(
                  '$stage',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: selected ? AppColors.ink : AppColors.goldLight,
                  ),
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++)
                    Icon(
                      Icons.star_rounded,
                      size: 13,
                      color: i < stars
                          ? const Color(0xFFF2B93B)
                          : AppColors.goldLight.withValues(alpha: 0.35),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lays out the 9 level nodes on a Duolingo-style zigzag path.
class _PathMap extends StatelessWidget {
  const _PathMap({required this.selected, required this.pulse, required this.onTap});

  final int selected;
  final Animation<double> pulse;
  final ValueChanged<int> onTap;

  static const rowHeight = 104.0;
  static const top = 52.0;

  static double offsetFor(int unit) => top + (unit - 1) * rowHeight - 140;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final current = s.currentLevel;
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final positions = [
          for (var i = 0; i < levelCount; i++)
            Offset(w / 2 + math.sin(i * 0.85) * w * 0.26, top + i * rowHeight),
        ];
        final height = top + (levelCount - 1) * rowHeight + 70;
        final cp = positions[current - 1];
        final mascotLeft = cp.dx < w / 2;
        return SizedBox(
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _PathPainter(positions: positions, doneUpTo: s.completedLevels),
                ),
              ),
              // Mascot on the open side of the current level.
              Positioned(
                left: mascotLeft ? cp.dx + 50 : null,
                right: mascotLeft ? null : w - cp.dx + 50,
                top: cp.dy - 62,
                child: IgnorePointer(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 6)],
                        ),
                        child: Text(
                          context.tr('Keep exploring! ✨', 'Teruskan meneroka! ✨', 'واصل الاستكشاف! ✨'),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Image.asset('assets/images/mascot_wave.png', height: 84),
                    ],
                  ),
                ),
              ),
              for (var i = 0; i < levelCount; i++)
                Positioned(
                  left: positions[i].dx - 38,
                  top: positions[i].dy - 38,
                  child: _LevelNode(
                    unit: i + 1,
                    stars: s.levelStars(i + 1),
                    unlocked: s.isUnlocked(i + 1),
                    isCurrent: i + 1 == current && !s.isLevelCompleted(i + 1),
                    isSelected: i + 1 == selected,
                    pulse: pulse,
                    onTap: () => onTap(i + 1),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter({required this.positions, required this.doneUpTo});
  final List<Offset> positions;
  final int doneUpTo;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < positions.length - 1; i++) {
      final a = positions[i], b = positions[i + 1];
      final paint = Paint()
        ..color = i < doneUpTo ? const Color(0xFFA0683A) : const Color(0xFFD8C2A2)
        ..strokeWidth = 12
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final midY = (a.dy + b.dy) / 2;
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx, midY, b.dx, midY, b.dx, b.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) => old.doneUpTo != doneUpTo || old.positions != positions;
}

class _LevelNode extends StatelessWidget {
  const _LevelNode({
    required this.unit,
    required this.stars,
    required this.unlocked,
    required this.isCurrent,
    required this.isSelected,
    required this.pulse,
    required this.onTap,
  });

  final int unit;
  final int stars;
  final bool unlocked;
  final bool isCurrent;
  final bool isSelected;
  final Animation<double> pulse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = stars > 0;
    final node = Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: unlocked
            ? const RadialGradient(
                colors: [Color(0xFF8B5A2E), Color(0xFF5A3417)],
                center: Alignment(-0.3, -0.4),
              )
            : const RadialGradient(colors: [Color(0xFFF3E6D0), Color(0xFFE6D3B5)]),
        border: Border.all(color: unlocked ? const Color(0xFFE2B865) : const Color(0xFFD2BB98), width: 5),
        boxShadow: [
          BoxShadow(
            color: AppColors.cocoa.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
          if (isSelected) const BoxShadow(color: Color(0xAAF2C75C), blurRadius: 16, spreadRadius: 3),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        '$unit',
        style: TextStyle(
          color: unlocked ? AppColors.goldLight : AppColors.inkSoft,
          fontSize: 28,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    return Semantics(
      button: true,
      label: '${Tx.level(context.lang, unit)}${unlocked ? '' : ' 🔒'}${done ? ' ★$stars' : ''}',
      child: Bouncy(
        onTap: onTap,
        child: SizedBox(
          width: 76,
          height: 76,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (isCurrent)
                AnimatedBuilder(
                  animation: pulse,
                  builder: (_, _) => Positioned(
                    left: -10,
                    top: -10,
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF7D27A).withValues(alpha: 0.35 + 0.4 * pulse.value),
                            blurRadius: 18 + 12 * pulse.value,
                            spreadRadius: 2 + 4 * pulse.value,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              node,
              if (done)
                Positioned(
                  top: -22,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 3; i++)
                        Transform.translate(
                          offset: Offset(0, i == 1 ? -4 : 0),
                          child: Transform.rotate(
                            angle: (i - 1) * math.pi / 14,
                            child: Icon(
                              Icons.star_rounded,
                              size: 22,
                              color: i < stars ? const Color(0xFFF2B93B) : const Color(0xFFDCCBB0),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              if (done || !unlocked)
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done ? const Color(0xFFE2B865) : const Color(0xFFCDB592),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Icon(
                      done ? Icons.check_rounded : Icons.lock_rounded,
                      size: 16,
                      color: done ? AppColors.ink : Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
