import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/confetti.dart';
import 'quiz_launcher.dart';

/// Level completion summary: XP earned, accuracy, stars and next unlock.
class LevelCompleteScreen extends StatefulWidget {
  const LevelCompleteScreen({
    super.key,
    required this.result,
    required this.outOfHearts,
    required this.practice,
    this.bonusCard,
  });

  final SessionResult result;
  final bool outOfHearts;
  final bool practice;
  final PowerCard? bonusCard;

  @override
  State<LevelCompleteScreen> createState() => _LevelCompleteScreenState();
}

class _LevelCompleteScreenState extends State<LevelCompleteScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.result.passed || (widget.practice && widget.result.accuracy >= 0.6)) {
      _confetti.forward();
    }
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  String get _headline {
    final r = widget.result;
    final l = context.lang;
    if (widget.outOfHearts) return trIn(l, 'Out of Hearts!', 'Nyawa Habis!', 'نفدت القلوب!');
    if (widget.practice) {
      return r.accuracy >= 0.6
          ? trIn(l, 'Practice Complete!', 'Latihan Selesai!', 'اكتمل التدريب!')
          : trIn(l, 'Keep Practising!', 'Teruskan Berlatih!', 'واصل التدريب!');
    }
    if (!r.passed) return trIn(l, 'Almost There!', 'Hampir Berjaya!', 'اقتربت!');
    if (r.levelCompleted) return trIn(l, 'Level Complete!', 'Tahap Selesai!', 'اكتمل المستوى!');
    if (r.stars == 3) return trIn(l, 'Perfect Score!', 'Markah Penuh!', 'علامة كاملة!');
    return trIn(l, 'Stage Complete!', 'Peringkat Selesai!', 'اكتملت المرحلة!');
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final pct = (r.accuracy * 100).round();
    final s = AppScope.of(context);
    final l = context.lang;
    final level = r.level;
    return Scaffold(
      body: PatternBackground(
        child: Stack(
          children: [
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                child: Column(
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.4, end: 1),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.elasticOut,
                      builder: (_, v, child) => Transform.scale(scale: v, child: child),
                      child: Image.asset(
                        r.passed || widget.practice
                            ? 'assets/images/mascot_wave.png'
                            : 'assets/images/mascot_pencil.png',
                        height: 150,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _headline,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      level == null
                          ? trIn(l, 'Practice Round', 'Pusingan Latihan', 'جولة تدريبية')
                          : '${Tx.level(l, level)} · ${Tx.stage(l, r.stage!)}: ${levelOf(level).title(l)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.inkSoft, fontSize: 15.5),
                    ),
                    if (!widget.practice && level != null) ...[
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < 3; i++)
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: Duration(milliseconds: 500 + i * 250),
                              curve: Curves.easeOutBack,
                              builder: (_, v, child) => Transform.scale(scale: v, child: child),
                              child: Icon(
                                Icons.star_rounded,
                                size: i == 1 ? 64 : 52,
                                color: i < r.stars ? const Color(0xFFF2B93B) : AppColors.line,
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _StatBox(
                          label: trIn(l, 'XP Earned', 'XP Diperoleh', 'نقاط مكتسبة'),
                          value: '+${r.xpEarned}',
                          icon: Icons.bolt_rounded,
                          color: AppColors.goldDeep,
                        ),
                        const SizedBox(width: 10),
                        _StatBox(
                          label: trIn(l, 'Accuracy', 'Ketepatan', 'الدقة'),
                          value: '$pct%',
                          icon: Icons.track_changes_rounded,
                          color: pct >= 80 ? AppColors.correct : (pct >= 60 ? AppColors.goldDeep : AppColors.wrong),
                        ),
                        const SizedBox(width: 10),
                        _StatBox(
                          label: trIn(l, 'Correct', 'Betul', 'صحيحة'),
                          value: '${r.correct}/${r.total}',
                          icon: Icons.check_circle_rounded,
                          color: AppColors.correct,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (level != null && !widget.practice)
                      _Banner(
                        icon: Icons.layers_rounded,
                        color: AppColors.cocoaLight,
                        text: trIn(
                          l,
                          'Stages done in Level $level: ${s.stagesDone(level)}/${levelOf(level).stageCount}',
                          'Peringkat selesai dalam Tahap $level: ${s.stagesDone(level)}/${levelOf(level).stageCount}',
                          'المراحل المكتملة في المستوى $level: ${s.stagesDone(level)}/${levelOf(level).stageCount}',
                        ),
                      ),
                    if (r.unlockedLevel != null)
                      _Banner(
                        icon: Icons.lock_open_rounded,
                        color: AppColors.correct,
                        text: trIn(l, 'Level ${r.unlockedLevel} unlocked: ', 'Tahap ${r.unlockedLevel} dibuka: ',
                                'تم فتح المستوى ${r.unlockedLevel}: ') +
                            levelOf(r.unlockedLevel!).title(l),
                      ),
                    if (!r.passed && !widget.practice && level != null)
                      _Banner(
                        icon: Icons.info_outline_rounded,
                        color: AppColors.goldDeep,
                        text: widget.outOfHearts
                            ? trIn(
                                l,
                                'You ran out of hearts. Practise to earn one back, or review the notes and try again.',
                                'Nyawa anda telah habis. Berlatih untuk mendapatkannya semula, atau ulang kaji nota dan cuba lagi.',
                                'نفدت قلوبك. تدرّب لتستعيد قلبًا، أو راجع الملاحظات وحاول مرة أخرى.',
                              )
                            : trIn(
                                l,
                                'Score 60% or more to complete this stage. Review the notes and try again!',
                                'Dapatkan 60% atau lebih untuk melepasi peringkat ini. Ulang kaji nota dan cuba lagi!',
                                'احصل على 60٪ أو أكثر لاجتياز هذه المرحلة. راجع الملاحظات وحاول مرة أخرى!',
                              ),
                      ),
                    if (widget.practice)
                      _Banner(
                        icon: Icons.favorite_rounded,
                        color: AppColors.heart,
                        text: trIn(l, 'Practice complete: +1 heart restored.', 'Latihan selesai: +1 nyawa dipulihkan.',
                            'اكتمل التدريب: استُعيد قلب واحد.'),
                      ),
                    if (widget.bonusCard != null)
                      _Banner(
                        icon: Icons.style_rounded,
                        color: AppColors.goldDeep,
                        text: trIn(l, 'Power Card earned: ', 'Kad Kuasa diperoleh: ', 'حصلت على بطاقة قوة: ') +
                            Tx.powerCard(l, widget.bonusCard!.name),
                      ),
                    for (final b in r.newBadges)
                      _Banner(
                        icon: Icons.military_tech_rounded,
                        color: const Color(0xFF8A5CC9),
                        text: trIn(l, 'New badge: ', 'Lencana baharu: ', 'وسام جديد: ') + AppState.badgeInfo(b, l).$1,
                      ),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      runSpacing: 4,
                      children: [
                        const Icon(Icons.local_fire_department_rounded, color: AppColors.flame),
                        Text(
                          ' ${Tx.streak(l, s.streak)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 16),
                        const Icon(Icons.favorite_rounded, color: AppColors.heart),
                        Text(
                          ' ${trIn(l, '${s.hearts} hearts', '${s.hearts} nyawa', '${s.hearts} قلوب')}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    if (level != null && r.nextStage != null && s.hearts > 0) ...[
                      TactileButton(
                        label: trIn(l, 'Next: Stage ${r.nextStage}', 'Seterusnya: Peringkat ${r.nextStage}',
                            'التالي: المرحلة ${r.nextStage}'),
                        icon: Icons.play_arrow_rounded,
                        style: TactileStyle.green,
                        onPressed: () => startStage(context, level, stage: r.nextStage, replace: true),
                      ),
                      const SizedBox(height: 10),
                    ] else if (r.unlockedLevel != null && s.hearts > 0) ...[
                      TactileButton(
                        label: trIn(l, 'Start Level ${r.unlockedLevel}', 'Mula Tahap ${r.unlockedLevel}',
                            'ابدأ المستوى ${r.unlockedLevel}'),
                        icon: Icons.play_arrow_rounded,
                        style: TactileStyle.green,
                        onPressed: () => startStage(context, r.unlockedLevel!, stage: 1, replace: true),
                      ),
                      const SizedBox(height: 10),
                    ] else if (level != null && !r.passed && s.hearts > 0) ...[
                      TactileButton(
                        label: trIn(l, 'Try Again', 'Cuba Lagi', 'حاول مرة أخرى'),
                        icon: Icons.replay_rounded,
                        onPressed: () => startStage(context, level, stage: r.stage, replace: true),
                      ),
                      const SizedBox(height: 10),
                    ] else if (s.hearts == 0) ...[
                      TactileButton(
                        label: trIn(l, 'Practice to Restore a Heart', 'Berlatih untuk Dapatkan Nyawa', 'تدرّب لاستعادة قلب'),
                        icon: Icons.fitness_center_rounded,
                        style: TactileStyle.green,
                        onPressed: () => startPractice(context, replace: true),
                      ),
                      const SizedBox(height: 10),
                    ],
                    TactileButton(
                      key: const ValueKey('done'),
                      label: trIn(l, 'Continue', 'Teruskan', 'متابعة'),
                      style: TactileStyle.cream,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
            Positioned.fill(child: IgnorePointer(child: ConfettiOverlay(animation: _confetti, count: 110))),
          ],
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: CreamCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 4),
          FittedBox(
            child: Text(
              value,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color),
            ),
          ),
          Text(label, style: const TextStyle(color: AppColors.inkSoft, fontSize: 12.5)),
        ],
      ),
    ),
  );
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: color.withValues(alpha: 0.4)),
    ),
    child: Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600))),
      ],
    ),
  );
}
