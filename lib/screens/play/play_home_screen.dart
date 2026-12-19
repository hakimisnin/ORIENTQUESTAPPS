import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/prayer_card.dart';
import '../audio/audio_screen.dart';
import '../missions/missions_screen.dart';
import 'game_map_screen.dart';
import 'quiz_launcher.dart';

/// "Home" tab: the slideable home page (HOME PAGE): greeting, prayer times
/// and qibla, the learning path and the Daily Voice Mission.
class PlayHomeScreen extends StatefulWidget {
  const PlayHomeScreen({super.key});

  @override
  State<PlayHomeScreen> createState() => _PlayHomeScreenState();
}

class _PlayHomeScreenState extends State<PlayHomeScreen> {
  late final PageController _pages = PageController(
    viewportFraction: 0.84,
    initialPage: AppScope.read(context).currentLevel - 1,
  );
  late int _page = AppScope.read(context).currentLevel - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = context.lang;
    return PatternBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 110),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              child: _Header(state: s),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: const PrayerCard(),
            ),
            const SizedBox(height: 18),
            _sectionTitle(
              trIn(l, 'Learning Path', 'Laluan Pembelajaran', 'مسار التعلّم'),
              trIn(l, 'Swipe through Levels 1–9', 'Leret Tahap 1–9', 'اسحب بين المستويات 1–9'),
            ),
            SizedBox(
              height: 262,
              child: PageView.builder(
                controller: _pages,
                itemCount: levelCount,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => AnimatedBuilder(
                  animation: _pages,
                  builder: (context, child) {
                    var delta = 0.0;
                    if (_pages.position.haveDimensions) {
                      delta = (_pages.page! - i).abs().clamp(0.0, 1.0);
                    } else {
                      delta = i == _page ? 0 : 1;
                    }
                    return Transform.scale(scale: 1 - delta * 0.07, child: child);
                  },
                  child: _LevelCard(level: i + 1),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _Dots(count: levelCount, index: _page),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: _DailyVoiceCard(state: s),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, String sub) => Padding(
    padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            sub,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.inkSoft, fontSize: 13.5),
          ),
        ),
      ],
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CharacterAvatar(
          asset: state.character!.avatar,
          size: 62,
          ring: state.rankProgress,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('Welcome, ${state.name}!', 'Selamat datang, ${state.name}!', 'مرحبًا، ${state.name}!'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              Text(
                context.tr('Orientalism ${state.rankIn(context.lang)}', '${state.rankIn(context.lang)} Orientalisme',
                    '${state.rankIn(context.lang)} في الاستشراق'),
                style: const TextStyle(color: AppColors.inkSoft, fontSize: 15),
              ),
              const SizedBox(height: 6),
              const TopStatsBar(),
            ],
          ),
        ),
        IconButton(
          key: const ValueKey('home-bell'),
          tooltip: trIn(context.lang, 'Missions', 'Misi', 'المهام'),
          onPressed: () => showMissionsPopup(context),
          icon: const Icon(Icons.notifications_none_rounded, size: 30, color: AppColors.ink),
        ),
      ],
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.level});
  final int level;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = context.lang;
    final lv = levelOf(level);
    final unlocked = s.isUnlocked(level);
    final done = s.isLevelCompleted(level);
    final stagesDone = s.stagesDone(level);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: CreamCard(
        glow: unlocked && !done,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => GameMapScreen(initialLevel: level)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: unlocked ? AppColors.cocoaLight : AppColors.line,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    Tx.level(l, level).toUpperCase(),
                    style: TextStyle(
                      color: unlocked ? AppColors.goldLight : AppColors.inkSoft,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    lv.unitsLabel(l),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.inkSoft, fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
                const Spacer(),
                if (!unlocked)
                  const Icon(Icons.lock_rounded, color: AppColors.inkSoft)
                else
                  _Stars(stars: s.levelStars(level)),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              lv.title(l),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                lv.blurb(l),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.inkSoft, fontSize: 14, height: 1.3),
              ),
            ),
            Row(
              children: [
                Icon(Icons.quiz_outlined, size: 17, color: AppColors.inkSoft.withValues(alpha: 0.9)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '${Tx.questions(l, lv.questionCount)} · '
                    '${trIn(l, 'Stage $stagesDone/${lv.stageCount}', 'Peringkat $stagesDone/${lv.stageCount}', 'المرحلة $stagesDone/${lv.stageCount}')}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.inkSoft, fontSize: 12.5),
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 120,
                  child: TactileButton(
                    label: !unlocked
                        ? trIn(l, 'Locked', 'Berkunci', 'مقفل')
                        : (done ? trIn(l, 'Replay', 'Main Semula', 'إعادة') : trIn(l, 'Start', 'Mula', 'ابدأ')),
                    icon: !unlocked ? Icons.lock_outline_rounded : Icons.play_arrow_rounded,
                    style: unlocked ? TactileStyle.gold : TactileStyle.cream,
                    height: 42,
                    fontSize: 15.5,
                    onPressed: unlocked
                        ? () => startStage(context, level)
                        : () => ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(context.trNow(
                                'Complete Level ${level - 1} to unlock Level $level.',
                                'Selesaikan Tahap ${level - 1} untuk membuka Tahap $level.',
                                'أكمل المستوى ${level - 1} لفتح المستوى $level.',
                              )),
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.stars});
  final int stars;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 3; i++)
        Icon(
          Icons.star_rounded,
          size: 24,
          color: i < stars ? const Color(0xFFF2B93B) : AppColors.line,
        ),
    ],
  );
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});
  final int count;
  final int index;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < count; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.symmetric(horizontal: 2.5),
          width: i == index ? 18 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: i == index ? AppColors.goldDeep : AppColors.line,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
    ],
  );
}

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
