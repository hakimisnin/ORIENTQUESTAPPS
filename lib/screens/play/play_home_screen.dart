import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../state/missions.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/prayer_card.dart';
import '../audio/audio_screen.dart';
import '../missions/missions_screen.dart';
import 'quiz_launcher.dart';

/// Colour of the chapter map and of the selected topic tab (they join up).
const _mapColor = Color(0xFFEAD3A4);

/// "Home" tab (HOME PAGE): a greeting, a row of Topic 1–9 tabs and, for the
/// chosen topic, a winding chapter map of its four levels. New learners
/// land here straight after choosing a character; returning learners land
/// here when the app opens.
///
/// In code a topic is a [Level] (1–9) and its four levels are its stages.
class PlayHomeScreen extends StatefulWidget {
  const PlayHomeScreen({super.key});

  @override
  State<PlayHomeScreen> createState() => _PlayHomeScreenState();
}

class _PlayHomeScreenState extends State<PlayHomeScreen> with SingleTickerProviderStateMixin {
  static const _tabWidth = 122.0;
  static const _tabGap = 8.0;

  late int _topic = AppScope.read(context).currentLevel;
  late final AnimationController _pulse;
  final ScrollController _tabs = ScrollController();

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))
      ..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToTab(_topic, animate: false));
  }

  @override
  void dispose() {
    _pulse.dispose();
    _tabs.dispose();
    super.dispose();
  }

  void _scrollToTab(int topic, {bool animate = true}) {
    if (!_tabs.hasClients) return;
    final target = ((topic - 1) * (_tabWidth + _tabGap) - 60)
        .clamp(0.0, _tabs.position.maxScrollExtent)
        .toDouble();
    if (animate) {
      _tabs.animateTo(target, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
    } else {
      _tabs.jumpTo(target);
    }
  }

  void _select(int topic) {
    if (topic == _topic) return;
    setState(() => _topic = topic);
    _scrollToTab(topic);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = context.lang;
    return PatternBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 120),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 14, 0),
              child: _Header(state: s),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 70,
              child: ListView.builder(
                controller: _tabs,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: levelCount,
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsetsDirectional.only(end: _tabGap),
                  child: _TopicTab(
                    topic: i + 1,
                    width: _tabWidth,
                    selected: i + 1 == _topic,
                    onTap: () => _select(i + 1),
                  ),
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: _mapColor,
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 14, offset: Offset(0, 6))],
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Column(
                  key: ValueKey(_topic),
                  children: [
                    _TopicBanner(topic: _topic),
                    _ChapterMap(topic: _topic, pulse: _pulse),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
              child: Text(
                trIn(l, 'For Today', 'Untuk Hari Ini', 'لليوم'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18),
              child: PrayerCard(),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: _DailyVoiceCard(state: s),
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------- header ---

class _Header extends StatelessWidget {
  const _Header({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final l = context.lang;
    final claimable = claimableMissions(state);
    final character = state.character;
    return Row(
      children: [
        Container(
          width: 60,
          height: 60,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.parchment,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.gold, width: 2.4),
            boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: 0.4), blurRadius: 10)],
          ),
          child: character == null
              ? const Icon(Icons.person_rounded, color: AppColors.inkSoft, size: 34)
              : Image.asset(
                  character.avatar,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.75),
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.person_rounded, color: AppColors.inkSoft, size: 34),
                ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                trIn(l, 'Hi, ${state.name}!', 'Hai, ${state.name}!', 'مرحبًا، ${state.name}!'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _StatChip(
                    icon: Icons.emoji_events_rounded,
                    color: const Color(0xFFE0A526),
                    value: '${state.completedStages}/${state.totalStages}',
                    tooltip: trIn(l, 'Levels completed', 'Level selesai', 'المستويات المكتملة'),
                  ),
                  _StatChip(
                    icon: Icons.favorite_rounded,
                    color: AppColors.heart,
                    value: '${state.hearts}/${AppState.maxHearts}',
                    tooltip: trIn(l, 'Hearts', 'Nyawa', 'القلوب'),
                  ),
                  _StatChip(
                    icon: Icons.bolt_rounded,
                    color: AppColors.goldDeep,
                    value: '${state.xp}',
                    tooltip: trIn(l, 'Total XP', 'Jumlah XP', 'مجموع نقاط الخبرة'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Badge(
          isLabelVisible: claimable > 0,
          label: Text('$claimable'),
          backgroundColor: AppColors.heart,
          child: Material(
            color: AppColors.creamLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.line),
            ),
            child: IconButton(
              key: const ValueKey('home-gift'),
              tooltip: trIn(l, 'Missions', 'Misi', 'المهام'),
              onPressed: () => showMissionsPopup(context),
              icon: const Icon(Icons.card_giftcard_rounded, size: 28, color: Color(0xFFB0579B)),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.color,
    required this.value,
    required this.tooltip,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
        decoration: BoxDecoration(
          color: AppColors.creamLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(icon, size: 15, color: Colors.white),
            ),
            const SizedBox(width: 6),
            Text(
              value,
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.ink),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------- topic tabs ---

class _TopicTab extends StatelessWidget {
  const _TopicTab({
    required this.topic,
    required this.width,
    required this.selected,
    required this.onTap,
  });

  final int topic;
  final double width;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = context.lang;
    final unlocked = s.isUnlocked(topic);
    final done = s.isLevelCompleted(topic);
    final stages = levelOf(topic).stageCount;
    final color = selected ? AppColors.cocoaLight : AppColors.inkSoft;
    return Semantics(
      button: true,
      selected: selected,
      label: Tx.level(l, topic),
      child: GestureDetector(
        onTap: onTap,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: width,
            height: selected ? 70 : 54,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: selected ? _mapColor : AppColors.creamLight,
              borderRadius: BorderRadius.vertical(
                top: const Radius.circular(20),
                bottom: Radius.circular(selected ? 0 : 20),
              ),
              border: selected ? null : Border.all(color: AppColors.line),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!unlocked) ...[
                      Icon(Icons.lock_rounded, size: 14, color: color),
                      const SizedBox(width: 3),
                    ] else if (done) ...[
                      const Icon(Icons.check_circle_rounded, size: 15, color: AppColors.correct),
                      const SizedBox(width: 3),
                    ],
                    Flexible(
                      child: Text(
                        Tx.level(l, topic).toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                if (selected)
                  Text(
                    trIn(l, '${s.stagesDone(topic)}/$stages levels', '${s.stagesDone(topic)}/$stages level',
                        '${s.stagesDone(topic)}/$stages مستويات'),
                    maxLines: 1,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.ink, fontWeight: FontWeight.w600),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Title strip at the top of the map: the topic's name and progress.
class _TopicBanner extends StatelessWidget {
  const _TopicBanner({required this.topic});
  final int topic;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = context.lang;
    final lv = levelOf(topic);
    final unlocked = s.isUnlocked(topic);
    final done = s.stagesDone(topic);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${Tx.level(l, topic).toUpperCase()} · ${lv.unitsLabel(l)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: AppColors.cocoaLight,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  lv.title(l),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, height: 1.2, fontWeight: FontWeight.w800),
                ),
                if (!unlocked) ...[
                  const SizedBox(height: 4),
                  Text(
                    trIn(
                      l,
                      'Complete Topic ${topic - 1} to unlock this topic.',
                      'Selesaikan Topik ${topic - 1} untuk membuka topik ini.',
                      'أكمل الموضوع ${topic - 1} لفتح هذا الموضوع.',
                    ),
                    style: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 52,
            height: 52,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: done / lv.stageCount,
                    strokeWidth: 5,
                    backgroundColor: Colors.white.withValues(alpha: 0.6),
                    color: AppColors.goldDeep,
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Text(
                  '$done/${lv.stageCount}',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------- chapter map ---

/// Look of each of a topic's four levels (chapter cards).
class _Chapter {
  const _Chapter(this.name, this.icon, this.frame, this.sky);
  final (String, String, String) name;
  final IconData icon;
  final Color frame;
  final List<Color> sky;
}

const _chapters = <_Chapter>[
  _Chapter(('Beginning', 'Permulaan', 'البداية'), Icons.menu_book_rounded, Color(0xFFC8794B),
      [Color(0xFFFFF0DA), Color(0xFFF6CFA0)]),
  _Chapter(('Exploration', 'Penerokaan', 'الاستكشاف'), Icons.explore_rounded, Color(0xFF6F9460),
      [Color(0xFFEFF6E4), Color(0xFFCDE1B8)]),
  _Chapter(('Deep Dive', 'Pendalaman', 'التعمّق'), Icons.history_edu_rounded, Color(0xFF8C5A7A),
      [Color(0xFFF8EAF2), Color(0xFFE2C3D8)]),
  _Chapter(('Final Challenge', 'Cabaran Akhir', 'التحدي الأخير'), Icons.emoji_events_rounded,
      Color(0xFFCF9A35), [Color(0xFFFFF6DA), Color(0xFFF5D98F)]),
];

/// The chain of a topic's four levels on a winding road, like a board game.
class _ChapterMap extends StatelessWidget {
  const _ChapterMap({required this.topic, required this.pulse});
  final int topic;
  final Animation<double> pulse;

  static const _top = 26.0;
  static const _rowHeight = 206.0;
  static const _cardHeight = 178.0;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final stages = levelOf(topic).stageCount;
    final topicOpen = s.isUnlocked(topic);
    final current = topicOpen && !s.isLevelCompleted(topic) ? s.nextStageOf(topic) : null;
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final cardW = (w * 0.42).clamp(128.0, 190.0);
        final side = w * 0.06;
        final rects = [
          for (var i = 0; i < stages; i++)
            Rect.fromLTWH(
              i.isEven ? side : w - side - cardW,
              _top + i * _rowHeight,
              cardW,
              _cardHeight,
            ),
        ];
        final height = _top + (stages - 1) * _rowHeight + _cardHeight + 46;
        return SizedBox(
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _MapPainter(
                    cards: rects,
                    done: [for (var i = 0; i < stages; i++) s.stageProgress(topic, i + 1).completed],
                    topic: topic,
                  ),
                ),
              ),
              for (var i = 0; i < stages; i++)
                Positioned.fromRect(
                  rect: rects[i],
                  child: _ChapterCard(
                    topic: topic,
                    stage: i + 1,
                    chapter: _chapters[i % _chapters.length],
                    isCurrent: current == i + 1,
                    pulse: pulse,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// One level of the topic, drawn as a storybook cover.
class _ChapterCard extends StatelessWidget {
  const _ChapterCard({
    required this.topic,
    required this.stage,
    required this.chapter,
    required this.isCurrent,
    required this.pulse,
  });

  final int topic;
  final int stage;
  final _Chapter chapter;
  final bool isCurrent;
  final Animation<double> pulse;

  void _open(BuildContext context, bool unlocked) {
    if (unlocked) {
      startStage(context, topic, stage: stage);
      return;
    }
    final s = AppScope.read(context);
    final msg = !s.isUnlocked(topic)
        ? context.trNow(
            'Complete Topic ${topic - 1} to unlock Topic $topic.',
            'Selesaikan Topik ${topic - 1} untuk membuka Topik $topic.',
            'أكمل الموضوع ${topic - 1} لفتح الموضوع $topic.',
          )
        : context.trNow(
            'Finish Level ${stage - 1} first to unlock Level $stage.',
            'Selesaikan Level ${stage - 1} dahulu untuk membuka Level $stage.',
            'أكمل المستوى ${stage - 1} أولًا لفتح المستوى $stage.',
          );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = context.lang;
    final unlocked = s.isStageUnlocked(topic, stage);
    final progress = s.stageProgress(topic, stage);
    final done = progress.completed;
    final count = AppScope.contentOf(context).stageQuestions(topic, stage).length;
    final name = trIn(l, chapter.name.$1, chapter.name.$2, chapter.name.$3);

    final cover = Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: unlocked ? chapter.frame : const Color(0xFFC9B89C),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 5))],
      ),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: unlocked ? chapter.sky : const [Color(0xFFF1E8D8), Color(0xFFDCCFB8)],
                ),
              ),
              child: Stack(
                children: [
                  // Ground and a soft sun behind the picture.
                  Positioned(
                    left: -10,
                    right: -10,
                    bottom: -18,
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.45),
                        borderRadius: const BorderRadius.all(Radius.elliptical(120, 22)),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 10,
                    top: 30,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(9, 8, 9, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          trIn(l, 'LEVEL $stage', 'LEVEL $stage', 'المستوى $stage'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: unlocked ? chapter.frame : AppColors.inkSoft,
                          ),
                        ),
                        Text(
                          name.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.ink,
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.75),
                                border: Border.all(
                                  color: (unlocked ? chapter.frame : AppColors.inkSoft).withValues(alpha: 0.5),
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                unlocked ? chapter.icon : Icons.lock_rounded,
                                size: 36,
                                color: unlocked ? chapter.frame : AppColors.inkSoft,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: AppColors.creamLight,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    trIn(l, '$count questions', '$count soalan', '$count سؤالًا'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.inkSoft),
                  ),
                ),
                if (done) ...[
                  for (var i = 0; i < 3; i++)
                    Icon(
                      Icons.star_rounded,
                      size: 15,
                      color: i < progress.stars ? const Color(0xFFF2B93B) : AppColors.line,
                    ),
                ] else if (isCurrent)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: chapter.frame,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.play_arrow_rounded, size: 14, color: Colors.white),
                        Text(
                          trIn(l, 'Play', 'Main', 'العب'),
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ],
                    ),
                  )
                else if (!unlocked)
                  const Icon(Icons.lock_rounded, size: 15, color: AppColors.inkSoft),
              ],
            ),
          ),
        ],
      ),
    );

    final card = Stack(
      clipBehavior: Clip.none,
      children: [
        if (isCurrent)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: pulse,
              builder: (_, _) => DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF7D27A).withValues(alpha: 0.45 + 0.4 * pulse.value),
                      blurRadius: 14 + 10 * pulse.value,
                      spreadRadius: 2 + 4 * pulse.value,
                    ),
                  ],
                ),
              ),
            ),
          ),
        Positioned.fill(child: cover),
        if (done)
          PositionedDirectional(
            top: -9,
            end: -9,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.correct,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 2))],
              ),
              child: const Icon(Icons.check_rounded, size: 20, color: Colors.white),
            ),
          ),
      ],
    );

    return Semantics(
      button: true,
      label: '${Tx.stage(l, stage)}: $name'
          '${done ? ' ★${progress.stars}' : ''}${unlocked ? '' : ' 🔒'}',
      child: Bouncy(
        onTap: () => _open(context, unlocked),
        child: Opacity(opacity: unlocked ? 1 : 0.8, child: card),
      ),
    );
  }
}

/// Paints the map behind the cards: the winding road joining the four
/// levels and desert-oasis scenery in the empty spaces.
class _MapPainter extends CustomPainter {
  _MapPainter({required this.cards, required this.done, required this.topic});

  final List<Rect> cards;
  final List<bool> done;
  final int topic;

  @override
  void paint(Canvas canvas, Size size) {
    if (cards.isEmpty) return;
    final w = size.width;
    final scale = (w / 360).clamp(0.8, 1.2).toDouble();
    final centers = [for (final r in cards) r.center];

    // Soft patches of darker sand for texture.
    final patch = Paint()..color = const Color(0xFFDFC48F).withValues(alpha: 0.5);
    for (var i = 0; i < cards.length; i++) {
      final r = cards[i];
      final emptyX = r.center.dx < w / 2 ? w * 0.75 : w * 0.25;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(emptyX, r.bottom - 6), width: w * 0.42, height: 26 * scale),
        patch,
      );
    }

    // Road segments: from the top edge to the first card, card to card,
    // and from the last card to the bottom edge.
    final segments = <Path>[];
    Path seg(Offset a, Offset b) {
      final dy = (b.dy - a.dy) * 0.55;
      return Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx, a.dy + dy, b.dx, b.dy - dy, b.dx, b.dy);
    }

    segments.add(Path()
      ..moveTo(centers.first.dx, -10)
      ..lineTo(centers.first.dx, centers.first.dy));
    for (var i = 0; i < centers.length - 1; i++) {
      segments.add(seg(centers[i], centers[i + 1]));
    }
    segments.add(Path()
      ..moveTo(centers.last.dx, centers.last.dy)
      ..lineTo(centers.last.dx, size.height + 10));

    final edge = Paint()
      ..color = const Color(0xFFC29A5E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 42 * scale
      ..strokeCap = StrokeCap.round;
    final road = Paint()
      ..color = const Color(0xFFF8EEDB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 33 * scale
      ..strokeCap = StrokeCap.round;
    for (final p in segments) {
      canvas.drawPath(p, edge);
    }
    for (final p in segments) {
      canvas.drawPath(p, road);
    }
    // Centre line: gold where the road leads to a finished level.
    for (var i = 0; i < segments.length; i++) {
      final reached = i == 0 ? true : (i - 1 < done.length && done[i - 1]);
      final line = Paint()
        ..color = reached ? const Color(0xFFD9A441) : const Color(0xFFD8C3A0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * scale
        ..strokeCap = StrokeCap.round;
      _dashed(canvas, segments[i], line, 12 * scale, 12 * scale);
    }

    // Scenery on the open side of each card, varied per topic.
    for (var i = 0; i < cards.length; i++) {
      final r = cards[i];
      final x = r.center.dx < w / 2 ? w - w * 0.06 - r.width / 2 : w * 0.06 + r.width / 2;
      final base = Offset(x, r.top + r.height * 0.74);
      switch ((i + topic) % 4) {
        case 0:
          _pond(canvas, base.translate(0, -18 * scale), scale);
        case 1:
          _mosque(canvas, base, scale * 0.9);
        case 2:
          _dunes(canvas, base, scale);
        default:
          _tent(canvas, base, scale);
      }
    }

    // A few small shrubs along the road.
    final shrub = Paint()..color = const Color(0xFF7FA463);
    final shrubDark = Paint()..color = const Color(0xFF6A8F52);
    for (var i = 0; i < centers.length - 1; i++) {
      final mid = Offset((centers[i].dx + centers[i + 1].dx) / 2, (centers[i].dy + centers[i + 1].dy) / 2);
      final o = mid.translate(i.isEven ? 34 * scale : -34 * scale, -28 * scale);
      canvas.drawCircle(o, 7 * scale, shrubDark);
      canvas.drawCircle(o.translate(8 * scale, 2 * scale), 6 * scale, shrub);
      canvas.drawCircle(o.translate(-7 * scale, 3 * scale), 5 * scale, shrub);
    }
  }

  static void _dashed(Canvas c, Path p, Paint paint, double dash, double gap) {
    for (final m in p.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        c.drawPath(m.extractPath(d, math.min(d + dash, m.length)), paint);
        d += dash + gap;
      }
    }
  }

  static void _palm(Canvas c, Offset base, double s) {
    final top = base.translate(7 * s, -46 * s);
    final trunk = Paint()
      ..color = const Color(0xFF9A6A3A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5 * s
      ..strokeCap = StrokeCap.round;
    c.drawPath(
      Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(base.dx + 10 * s, base.dy - 24 * s, top.dx, top.dy),
      trunk,
    );
    final leafA = Paint()..color = const Color(0xFF6F9B57);
    final leafB = Paint()..color = const Color(0xFF88B36C);
    for (var k = 0; k < 6; k++) {
      final a = -math.pi + k * math.pi / 5;
      final tip = top.translate(math.cos(a) * 27 * s, math.sin(a) * 14 * s + 9 * s);
      final ctrl = top.translate(math.cos(a) * 14 * s, math.sin(a) * 20 * s - 4 * s);
      final leaf = Path()
        ..moveTo(top.dx, top.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy - 5 * s, tip.dx, tip.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy + 4 * s, top.dx, top.dy)
        ..close();
      c.drawPath(leaf, k.isEven ? leafA : leafB);
    }
    final nut = Paint()..color = const Color(0xFF7A4E2A);
    c.drawCircle(top.translate(-2 * s, 4 * s), 3 * s, nut);
    c.drawCircle(top.translate(3 * s, 4 * s), 3 * s, nut);
  }

  static void _pond(Canvas c, Offset ctr, double s) {
    final r = Rect.fromCenter(center: ctr, width: 118 * s, height: 50 * s);
    c.drawOval(r.inflate(5 * s), Paint()..color = const Color(0xFFD4B47F));
    c.drawOval(r, Paint()..color = const Color(0xFF8CC8C0));
    c.drawOval(
      Rect.fromCenter(center: ctr.translate(-16 * s, -8 * s), width: 42 * s, height: 9 * s),
      Paint()..color = Colors.white.withValues(alpha: 0.5),
    );
    final pad = Paint()..color = const Color(0xFF6F9B57);
    c.drawCircle(ctr.translate(20 * s, 8 * s), 6 * s, pad);
    c.drawCircle(ctr.translate(32 * s, 2 * s), 4 * s, pad);
    _palm(c, ctr.translate(-52 * s, -4 * s), 0.95 * s);
    _palm(c, ctr.translate(50 * s, -10 * s), 0.75 * s);
  }

  static void _mosque(Canvas c, Offset base, double s) {
    final wall = Paint()..color = const Color(0xFFFBF1DE);
    final line = Paint()
      ..color = const Color(0xFF8A6038)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * s;
    final gold = Paint()..color = const Color(0xFFE2B865);
    c.drawOval(
      Rect.fromCenter(center: base.translate(0, 3 * s), width: 140 * s, height: 14 * s),
      Paint()..color = const Color(0x26000000),
    );
    // Minarets.
    for (final side in [-1.0, 1.0]) {
      final mx = base.dx + side * 56 * s;
      final m = Rect.fromLTWH(mx - 6 * s, base.dy - 72 * s, 12 * s, 72 * s);
      c.drawRect(m, wall);
      c.drawRect(m, line);
      final cap = Path()
        ..moveTo(mx - 8 * s, base.dy - 72 * s)
        ..lineTo(mx, base.dy - 90 * s)
        ..lineTo(mx + 8 * s, base.dy - 72 * s)
        ..close();
      c.drawPath(cap, gold);
      c.drawPath(cap, line);
      final balcony = Rect.fromLTWH(mx - 8 * s, base.dy - 54 * s, 16 * s, 4 * s);
      c.drawRect(balcony, gold);
    }
    // Prayer hall.
    final body = Rect.fromLTWH(base.dx - 44 * s, base.dy - 42 * s, 88 * s, 42 * s);
    c.drawRect(body, wall);
    c.drawRect(body, line);
    // Dome with a crescent on top.
    final d = Offset(base.dx, base.dy - 42 * s);
    final dome = Path()
      ..moveTo(d.dx - 28 * s, d.dy)
      ..cubicTo(d.dx - 31 * s, d.dy - 30 * s, d.dx - 5 * s, d.dy - 36 * s, d.dx, d.dy - 44 * s)
      ..cubicTo(d.dx + 5 * s, d.dy - 36 * s, d.dx + 31 * s, d.dy - 30 * s, d.dx + 28 * s, d.dy)
      ..close();
    c.drawPath(dome, gold);
    c.drawPath(dome, line);
    c.drawLine(d.translate(0, -44 * s), d.translate(0, -51 * s), line);
    final crescent = Path.combine(
      ui.PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: d.translate(0, -56 * s), radius: 5 * s)),
      Path()..addOval(Rect.fromCircle(center: d.translate(2.6 * s, -57.5 * s), radius: 4.2 * s)),
    );
    c.drawPath(crescent, gold);
    // Door and windows (arches).
    final dark = Paint()..color = const Color(0xFF8A5A2E);
    Path arch(double cx, double bottom, double half, double h) => Path()
      ..moveTo(cx - half, bottom)
      ..lineTo(cx - half, bottom - h + half)
      ..arcToPoint(Offset(cx + half, bottom - h + half), radius: Radius.circular(half))
      ..lineTo(cx + half, bottom)
      ..close();
    c.drawPath(arch(base.dx, base.dy, 9 * s, 26 * s), dark);
    c.drawPath(arch(base.dx - 28 * s, base.dy - 14 * s, 5 * s, 16 * s), dark);
    c.drawPath(arch(base.dx + 28 * s, base.dy - 14 * s, 5 * s, 16 * s), dark);
  }

  static void _dunes(Canvas c, Offset base, double s) {
    final back = Path()
      ..moveTo(base.dx - 72 * s, base.dy)
      ..quadraticBezierTo(base.dx - 22 * s, base.dy - 56 * s, base.dx + 30 * s, base.dy)
      ..close();
    final front = Path()
      ..moveTo(base.dx - 26 * s, base.dy)
      ..quadraticBezierTo(base.dx + 26 * s, base.dy - 40 * s, base.dx + 74 * s, base.dy)
      ..close();
    c.drawPath(back, Paint()..color = const Color(0xFFD3AC6C));
    _palm(c, Offset(base.dx - 22 * s, base.dy - 27 * s), 0.85 * s);
    c.drawPath(front, Paint()..color = const Color(0xFFE6C78C));
    // Little sparkle stars in the sky.
    final star = Paint()..color = const Color(0xFFF6DC8A);
    for (final o in [Offset(36 * s, -62 * s), Offset(56 * s, -44 * s)]) {
      final p = base + o;
      final r = 5 * s;
      c.drawPath(
        Path()
          ..moveTo(p.dx, p.dy - r)
          ..quadraticBezierTo(p.dx, p.dy, p.dx + r, p.dy)
          ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy + r)
          ..quadraticBezierTo(p.dx, p.dy, p.dx - r, p.dy)
          ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy - r)
          ..close(),
        star,
      );
    }
  }

  static void _tent(Canvas c, Offset base, double s) {
    c.drawOval(
      Rect.fromCenter(center: base.translate(0, 3 * s), width: 120 * s, height: 12 * s),
      Paint()..color = const Color(0x26000000),
    );
    final tent = Path()
      ..moveTo(base.dx - 48 * s, base.dy)
      ..lineTo(base.dx - 32 * s, base.dy - 42 * s)
      ..lineTo(base.dx + 32 * s, base.dy - 42 * s)
      ..lineTo(base.dx + 48 * s, base.dy)
      ..close();
    c.drawPath(tent, Paint()..color = const Color(0xFFB4724A));
    c.save();
    c.clipPath(tent);
    final stripe = Paint()..color = const Color(0xFFE9C987);
    for (var k = -3; k <= 3; k += 2) {
      c.drawRect(Rect.fromLTWH(base.dx + k * 14 * s - 5 * s, base.dy - 44 * s, 10 * s, 46 * s), stripe);
    }
    c.restore();
    c.drawPath(
      tent,
      Paint()
        ..color = const Color(0xFF7A4A2A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * s,
    );
    final door = Path()
      ..moveTo(base.dx - 12 * s, base.dy)
      ..lineTo(base.dx, base.dy - 26 * s)
      ..lineTo(base.dx + 12 * s, base.dy)
      ..close();
    c.drawPath(door, Paint()..color = const Color(0xFF5A3417));
    // Hanging lantern on a pole.
    final pole = Paint()
      ..color = const Color(0xFF7A4A2A)
      ..strokeWidth = 2.4 * s;
    final px = base.dx + 62 * s;
    c.drawLine(Offset(px, base.dy), Offset(px, base.dy - 50 * s), pole);
    c.drawLine(Offset(px, base.dy - 50 * s), Offset(px - 10 * s, base.dy - 50 * s), pole);
    final lantern = RRect.fromRectAndRadius(
      Rect.fromLTWH(px - 16 * s, base.dy - 46 * s, 12 * s, 16 * s),
      Radius.circular(4 * s),
    );
    c.drawCircle(lantern.center, 12 * s, Paint()..color = const Color(0x55F7D27A));
    c.drawRRect(lantern, Paint()..color = const Color(0xFFE2B865));
    _palm(c, base.translate(-64 * s, 0), 0.8 * s);
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.topic != topic || old.cards.length != cards.length || !_sameRects(old.cards) || !_sameDone(old.done);

  bool _sameRects(List<Rect> o) {
    if (o.length != cards.length) return false;
    for (var i = 0; i < o.length; i++) {
      if (o[i] != cards[i]) return false;
    }
    return true;
  }

  bool _sameDone(List<bool> o) {
    if (o.length != done.length) return false;
    for (var i = 0; i < o.length; i++) {
      if (o[i] != done[i]) return false;
    }
    return true;
  }
}

// ------------------------------------------------------ daily voice card ---

/// "Daily Voice Mission": a random topic's voice note each day; listening to
/// the end earns a Power Card.
class _DailyVoiceCard extends StatelessWidget {
  const _DailyVoiceCard({required this.state});
  final AppState state;

  static int topicOfTheDay(AppState s) {
    final d = s.now;
    final seed = d.year * 400 + d.month * 31 + d.day;
    return seed % levelCount + 1;
  }

  @override
  Widget build(BuildContext context) {
    final topic = topicOfTheDay(state);
    final key = 'dailyVoice@${state.todayKey}';
    final earned = state.isClaimed(key);
    final l = context.lang;
    return CreamCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.mic_rounded, color: AppColors.inkSoft, size: 30),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        trIn(l, 'Daily Voice Mission', 'Misi Suara Harian', 'مهمة الصوت اليومية'),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.goldLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        trIn(l, 'Random Topic', 'Topik Rawak', 'موضوع عشوائي'),
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${trIn(l, 'Topic', 'Topik', 'الموضوع')} $topic: ${levelOf(topic).title(l)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, height: 1.25),
                ),
                Text(
                  earned
                      ? trIn(l, 'Power Card earned today ✓', 'Kad Kuasa diperoleh hari ini ✓', 'حصلت على بطاقة قوة اليوم ✓')
                      : trIn(l, 'Listen to the end to get a Power Card!', 'Dengar hingga habis untuk dapat Kad Kuasa!',
                          'استمع حتى النهاية لتحصل على بطاقة قوة!'),
                  style: const TextStyle(color: AppColors.inkSoft, fontSize: 13),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: 120,
                  child: TactileButton(
                    label: trIn(l, 'Play', 'Main', 'تشغيل'),
                    icon: Icons.play_arrow_rounded,
                    height: 40,
                    fontSize: 15,
                    radius: 20,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => AudioScreen(level: topic, dailyMission: true),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 92,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.parchment,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Image.asset('assets/images/power_card.png', height: 66),
                const SizedBox(height: 4),
                Text(
                  trIn(l, 'Earn a Power Card', 'Dapat Kad Kuasa', 'احصل على بطاقة قوة'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
