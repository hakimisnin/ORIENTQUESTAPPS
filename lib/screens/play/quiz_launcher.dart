import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../state/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../notes/topic_notes_screen.dart';
import 'game_steps.dart';
import 'quiz_screen.dart';

/// Questions per practice round (Yes/No only; no hearts lost; restores a
/// heart).
const practiceSessionLength = 6;

/// Launches one stage of a level, or explains how to get hearts back.
/// Without [stage], plays the level's next unfinished stage.
Future<void> startStage(
  BuildContext context,
  int level, {
  int? stage,
  bool replace = false,
}) async {
  final s = AppScope.read(context);
  if (s.hearts == 0) {
    await showOutOfHearts(context, level: level);
    return;
  }
  final st = stage ?? s.nextStageOf(level);
  final content = AppScope.contentOf(context);
  final route = MaterialPageRoute<void>(
    builder: (_) => QuizScreen(
      level: level,
      stage: st,
      steps: buildStageSteps(content.stageQuestions(level, st)),
    ),
  );
  final nav = Navigator.of(context);
  await (replace ? nav.pushReplacement(route) : nav.push(route));
}

/// A heart-free Yes/No practice round over the unlocked levels (or one
/// [level]). Finishing it restores a heart.
Future<void> startPractice(BuildContext context, {int? level, bool replace = false}) async {
  final s = AppScope.read(context);
  final content = AppScope.contentOf(context);
  final pool = content.questions
      .where((q) => level == null ? s.isUnlocked(q.level) : q.level == level)
      .toList();
  final route = MaterialPageRoute<void>(
    builder: (_) => QuizScreen.practice(
      steps: buildYesNoSteps(pool, practiceSessionLength),
    ),
  );
  final nav = Navigator.of(context);
  await (replace ? nav.pushReplacement(route) : nav.push(route));
}

Future<void> showOutOfHearts(BuildContext context, {int? level}) {
  final s = AppScope.read(context);
  final wait = s.nextHeartIn;
  final l = context.langNow;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.creamLight,
    showDragHandle: true,
    builder: (sheet) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.heart_broken_rounded, color: AppColors.heart, size: 64),
          const SizedBox(height: 8),
          Text(
            trIn(l, 'Out of hearts', 'Nyawa habis', 'نفدت القلوب'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            wait == null
                ? trIn(l, 'Your hearts are full.', 'Nyawa anda sudah penuh.', 'قلوبك ممتلئة.')
                : trIn(
                    l,
                    'A heart refills in ${wait.inMinutes + 1} min. Practise now to earn one back straight away.',
                    'Satu nyawa akan diisi semula dalam ${wait.inMinutes + 1} min. Berlatih sekarang untuk mendapatkannya segera.',
                    'يُستعاد قلب بعد ${wait.inMinutes + 1} دقيقة. تدرّب الآن لتستعيد قلبًا فورًا.',
                  ),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.inkSoft, fontSize: 15),
          ),
          const SizedBox(height: 18),
          TactileButton(
            label: trIn(l, 'Practice to Restore a Heart', 'Berlatih untuk Dapatkan Nyawa', 'تدرّب لاستعادة قلب'),
            icon: Icons.fitness_center_rounded,
            style: TactileStyle.green,
            onPressed: () {
              Navigator.of(sheet).pop();
              startPractice(context);
            },
          ),
          if (level != null) ...[
            const SizedBox(height: 10),
            TactileButton(
              label: trIn(l, 'Review Level $level Notes', 'Ulang Kaji Nota Tahap $level', 'مراجعة ملاحظات المستوى $level'),
              icon: Icons.menu_book_rounded,
              style: TactileStyle.cream,
              onPressed: () {
                Navigator.of(sheet).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => TopicNotesScreen(level: level),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    ),
  );
}
