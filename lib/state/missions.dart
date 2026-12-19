import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'app_state.dart';

enum MissionPeriod { daily, weekly }

class Mission {
  const Mission({
    required this.id,
    required (String, String, String) title,
    required this.period,
    required this.target,
    required this.xp,
    required this.icon,
    required this.progress,
    this.card,
  }) : _title = title;

  final String id;
  final (String, String, String) _title;

  String title(AppLanguage l) => trIn(l, _title.$1, _title.$2, _title.$3);
  final MissionPeriod period;
  final int target;
  final int xp;
  final PowerCard? card;
  final IconData icon;
  final int Function(AppState s) progress;

  /// Claim key: one claim per mission per day/week.
  String keyFor(AppState s) =>
      '$id@${period == MissionPeriod.daily ? s.todayKey : s.thisWeekKey}';

  int current(AppState s) => progress(s).clamp(0, target);
  bool done(AppState s) => progress(s) >= target;
}

final missions = <Mission>[
  Mission(
    id: 'quiz1',
    title: ('Complete 1 Stage Today', 'Selesaikan 1 Peringkat Hari Ini', 'أكمل مرحلة واحدة اليوم'),
    period: MissionPeriod.daily,
    target: 1,
    xp: 20,
    card: PowerCard.hint,
    icon: Icons.sports_esports_rounded,
    progress: (s) => s.counter(s.today, 'quizzes'),
  ),
  Mission(
    id: 'notes2',
    title: ('Read 2 Study Notes', 'Baca 2 Nota Pembelajaran', 'اقرأ ملاحظتين دراسيتين'),
    period: MissionPeriod.daily,
    target: 2,
    xp: 15,
    icon: Icons.menu_book_rounded,
    progress: (s) => s.notesReadToday,
  ),
  Mission(
    id: 'correct15',
    title: ('Answer 15 Questions Correctly', 'Jawab 15 Soalan dengan Betul', 'أجب عن 15 سؤالًا إجابة صحيحة'),
    period: MissionPeriod.daily,
    target: 15,
    xp: 25,
    card: PowerCard.fiftyFifty,
    icon: Icons.check_circle_rounded,
    progress: (s) => s.counter(s.today, 'correct'),
  ),
  Mission(
    id: 'score80',
    title: ('Score 80%+ on Any Stage', 'Dapatkan 80%+ dalam Mana-mana Peringkat', 'احصل على 80٪ فأكثر في أي مرحلة'),
    period: MissionPeriod.daily,
    target: 1,
    xp: 30,
    card: PowerCard.extraTime,
    icon: Icons.emoji_events_rounded,
    progress: (s) => s.counter(s.today, 'high80'),
  ),
  Mission(
    id: 'listen1',
    title: ('Listen to a Voice Note', 'Dengar Satu Nota Suara', 'استمع إلى ملاحظة صوتية'),
    period: MissionPeriod.daily,
    target: 1,
    xp: 10,
    icon: Icons.headphones_rounded,
    progress: (s) => s.counter(s.today, 'listened'),
  ),
  Mission(
    id: 'streak3',
    title: ('Maintain a 3-Day Streak', 'Kekalkan Rentetan 3 Hari', 'حافظ على سلسلة 3 أيام'),
    period: MissionPeriod.weekly,
    target: 3,
    xp: 50,
    card: PowerCard.hint,
    icon: Icons.local_fire_department_rounded,
    progress: (s) => s.streak,
  ),
  Mission(
    id: 'level1score80',
    title: ('Score 80%+ on a Level 1 Stage', 'Dapatkan 80%+ dalam Peringkat Tahap 1', 'احصل على 80٪ فأكثر في مرحلة من المستوى 1'),
    period: MissionPeriod.weekly,
    target: 1,
    xp: 40,
    card: PowerCard.fiftyFifty,
    icon: Icons.star_rounded,
    progress: (s) => s.counter(s.thisWeek, 'level1High'),
  ),
  Mission(
    id: 'stages3',
    title: ('Complete 3 New Stages', 'Selesaikan 3 Peringkat Baharu', 'أكمل 3 مراحل جديدة'),
    period: MissionPeriod.weekly,
    target: 3,
    xp: 80,
    card: PowerCard.extraTime,
    icon: Icons.flag_rounded,
    progress: (s) => s.counter(s.thisWeek, 'stagesCompleted'),
  ),
  Mission(
    id: 'notes5',
    title: ('Read Notes from 5 Topics', 'Baca Nota daripada 5 Topik', 'اقرأ ملاحظات 5 مواضيع'),
    period: MissionPeriod.weekly,
    target: 5,
    xp: 40,
    icon: Icons.auto_stories_rounded,
    progress: (s) => s.notesReadThisWeek,
  ),
  Mission(
    id: 'post1',
    title: ('Share a Post in the Sharing Corner', 'Kongsi Hantaran di Sudut Perkongsian', 'شارك منشورًا في ركن المشاركة'),
    period: MissionPeriod.weekly,
    target: 1,
    xp: 30,
    icon: Icons.forum_rounded,
    progress: (s) => s.counter(s.thisWeek, 'posts'),
  ),
  Mission(
    id: 'xp300',
    title: ('Earn 300 XP This Week', 'Kumpul 300 XP Minggu Ini', 'اجمع 300 نقطة خبرة هذا الأسبوع'),
    period: MissionPeriod.weekly,
    target: 300,
    xp: 60,
    card: PowerCard.hint,
    icon: Icons.bolt_rounded,
    progress: (s) => s.counter(s.thisWeek, 'xp'),
  ),
];

/// Number of finished-but-unclaimed missions (shown as a nav badge).
int claimableMissions(AppState s) =>
    missions.where((m) => m.done(s) && !s.isClaimed(m.keyFor(s))).length;
