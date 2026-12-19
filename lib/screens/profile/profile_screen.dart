import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../character/character_select_screen.dart';
import '../notes/topic_notes_screen.dart';

/// "Profile" tab (PROFILE PAGE): avatar, stats, streak, badges, settings.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ch = s.character!;
    final accuracy = s.totalAnswered == 0 ? 0 : (s.totalCorrect * 100 / s.totalAnswered).round();
    final cards = s.powerCards.values.fold<int>(0, (a, b) => a + b);
    final l = context.lang;

    return PatternBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
            Row(
              children: [
                const SizedBox(width: 48),
                Expanded(
                  child: Text(
                    trIn(l, 'My Profile', 'Profil Saya', 'ملفي الشخصي'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: trIn(l, 'Settings', 'Tetapan', 'الإعدادات'),
                  icon: const Icon(Icons.settings_rounded, color: AppColors.ink, size: 28),
                  onPressed: () => _settings(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: Semantics(
                button: true,
                label: trIn(l, 'Change character', 'Tukar watak', 'تغيير الشخصية'),
                child: Bouncy(
                  onTap: () => _changeCharacter(context),
                  child: Stack(
                    children: [
                      // Same picture as the character chosen on the character page.
                      CharacterAvatar(asset: ch.avatar, size: 128, ring: s.rankProgress),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.cocoaLight,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.swap_horiz_rounded, color: AppColors.goldLight, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              s.name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            ),
            Text(
              trIn(l, 'Orientalism ${s.rankIn(l)} · playing as ${ch.name}',
                  '${s.rankIn(l)} Orientalisme · bermain sebagai ${ch.name}',
                  '${s.rankIn(l)} في الاستشراق · تلعب بشخصية ${ch.name}'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.inkSoft, fontSize: 15.5),
            ),
            const SizedBox(height: 16),
            CreamCard(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    _Stat(trIn(l, 'Joined', 'Menyertai', 'الانضمام'),
                        '${Tx.months(l)[s.joinedAt.month - 1]} ${s.joinedAt.year}'),
                    const VerticalDivider(color: AppColors.line, width: 1),
                    _Stat(trIn(l, 'Progress', 'Kemajuan', 'التقدم'), '${(s.courseProgress * 100).round()}%'),
                    const VerticalDivider(color: AppColors.line, width: 1),
                    _Stat(trIn(l, 'Rank', 'Pangkat', 'الرتبة'), s.rankIn(l)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            CreamCard(
              glow: s.streak > 0,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Image.asset('assets/images/streak_fire.png', height: 78),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.streak == 0
                              ? trIn(l, 'Start a streak today!', 'Mulakan rentetan hari ini!', 'ابدأ سلسلة اليوم!')
                              : trIn(l, '${s.streak} Day Streak!', 'Rentetan ${s.streak} Hari!', 'سلسلة ${s.streak} أيام!'),
                          style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (var i = 0; i < 7; i++)
                              _DayDot(
                                letter: Tx.weekdayLetters(l)[i],
                                active: s.weekActivity[i],
                                today: i == s.now.weekday - 1,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Tile(Icons.bolt_rounded, '${s.xp}', trIn(l, 'Total XP', 'Jumlah XP', 'نقاط الخبرة'), AppColors.goldDeep),
                const SizedBox(width: 8),
                _Tile(Icons.flag_rounded, '${s.completedLevels}/$levelCount', trIn(l, 'Levels', 'Tahap', 'المستويات'),
                    AppColors.correct),
                const SizedBox(width: 8),
                _Tile(Icons.track_changes_rounded, '$accuracy%', trIn(l, 'Accuracy', 'Ketepatan', 'الدقة'),
                    const Color(0xFF3B78B5)),
                const SizedBox(width: 8),
                _Tile(Icons.style_rounded, '$cards', trIn(l, 'Cards', 'Kad', 'البطاقات'), const Color(0xFF8A5CC9)),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Text(trIn(l, 'Badges', 'Lencana', 'الأوسمة'),
                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                const Spacer(),
                Text(
                  trIn(l, '${s.badges.length}/${AppState.badgeIds.length} unlocked',
                      '${s.badges.length}/${AppState.badgeIds.length} dibuka', '${s.badges.length}/${AppState.badgeIds.length} مفتوحة'),
                  style: const TextStyle(color: AppColors.inkSoft),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 5,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.72,
              children: [
                for (final id in AppState.badgeIds)
                  _Badge(
                    id: id,
                    name: AppState.badgeInfo(id, l).$1,
                    description: AppState.badgeInfo(id, l).$2,
                    earned: s.badges.contains(id),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            _MenuTile(Icons.badge_outlined, trIn(l, 'Personal Info', 'Maklumat Peribadi', 'المعلومات الشخصية'),
                () => _personalInfo(context)),
            _MenuTile(Icons.sports_esports_outlined, trIn(l, 'Game Progress', 'Kemajuan Permainan', 'تقدم اللعبة'),
                () => _gameProgress(context)),
            _MenuTile(Icons.menu_book_outlined, trIn(l, 'Saved Notes', 'Nota Disimpan', 'الملاحظات المحفوظة'),
                () => _savedNotes(context)),
            _MenuTile(Icons.face_retouching_natural_rounded, trIn(l, 'Change Character', 'Tukar Watak', 'تغيير الشخصية'),
                () => _changeCharacter(context)),
            _MenuTile(Icons.translate_rounded, trIn(l, 'Language', 'Bahasa', 'اللغة'), () => _settings(context),
                trailing: l.nativeName),
            _MenuTile(Icons.settings_outlined, trIn(l, 'Settings', 'Tetapan', 'الإعدادات'), () => _settings(context)),
            _MenuTile(Icons.logout_rounded, trIn(l, 'Logout', 'Log Keluar', 'تسجيل الخروج'), () => _logout(context)),
          ],
        ),
      ),
    );
  }

  void _changeCharacter(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const CharacterSelectScreen(changing: true)),
  );

  Future<void> _personalInfo(BuildContext context) async {
    final s = AppScope.read(context);
    final name = TextEditingController(text: s.name);
    final saved = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: AppColors.creamLight,
        title: Text(d.tr('Personal Info', 'Maklumat Peribadi', 'المعلومات الشخصية')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: d.tr('Display name', 'Nama paparan', 'الاسم المعروض')),
            ),
            const SizedBox(height: 12),
            TextField(
              enabled: false,
              controller: TextEditingController(text: s.email),
              decoration: InputDecoration(labelText: d.tr('Email', 'E-mel', 'البريد الإلكتروني')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(false), child: Text(Tx.cancel(d.lang))),
          TextButton(onPressed: () => Navigator.of(d).pop(true), child: Text(d.tr('Save', 'Simpan', 'حفظ'))),
        ],
      ),
    );
    if (saved == true && name.text.trim().isNotEmpty) s.rename(name.text);
    name.dispose();
  }

  void _gameProgress(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.creamLight,
      showDragHandle: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        builder: (context, scroll) {
          final s = AppScope.of(context);
          final l = context.lang;
          return ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
            children: [
              Text(trIn(l, 'Game Progress', 'Kemajuan Permainan', 'تقدم اللعبة'),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              for (final lv in levels)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: s.isUnlocked(lv.number) ? AppColors.cocoaLight : AppColors.line,
                    child: s.isUnlocked(lv.number)
                        ? Text('${lv.number}',
                            style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w800))
                        : const Icon(Icons.lock_rounded, color: AppColors.inkSoft, size: 18),
                  ),
                  title: Text(lv.title(l), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${lv.unitsLabel(l)} · ${trIn(l, 'Stages ${s.stagesDone(lv.number)}/${lv.stageCount}', 'Peringkat ${s.stagesDone(lv.number)}/${lv.stageCount}', 'المراحل ${s.stagesDone(lv.number)}/${lv.stageCount}')}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < 3; i++)
                        Icon(
                          Icons.star_rounded,
                          size: 20,
                          color: i < s.levelStars(lv.number) ? const Color(0xFFF2B93B) : AppColors.line,
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _savedNotes(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.creamLight,
      showDragHandle: true,
      builder: (sheet) {
        final s = AppScope.of(sheet);
        final saved = s.bookmarks.toList()..sort();
        final l = sheet.lang;
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(trIn(l, 'Saved Notes', 'Nota Disimpan', 'الملاحظات المحفوظة'),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              if (saved.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    trIn(l, 'Bookmark a topic in the Note tab to find it here.',
                        'Tandakan topik dalam tab Nota untuk menemuinya di sini.',
                        'أضف إشارة مرجعية لموضوع في تبويب الملاحظات لتجده هنا.'),
                    style: const TextStyle(color: AppColors.inkSoft),
                  ),
                ),
              for (final u in saved)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.bookmark_rounded, color: AppColors.goldDeep),
                  title: Text('${Tx.level(l, u)}: ${levelOf(u).title(l)}'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(sheet).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => TopicNotesScreen(level: u)),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _settings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.creamLight,
      showDragHandle: true,
      builder: (sheet) {
        final s = AppScope.of(sheet);
        final l = sheet.lang;
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(trIn(l, 'Settings', 'Tetapan', 'الإعدادات'),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.translate_rounded, color: AppColors.cocoaLight),
                  const SizedBox(width: 8),
                  Text(trIn(l, 'Language', 'Bahasa', 'اللغة'), style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 8),
              const Align(alignment: AlignmentDirectional.centerStart, child: LanguagePicker()),
              const SizedBox(height: 4),
              Text(
                trIn(l, 'Course notes and question papers stay in their original English.',
                    'Nota kursus dan kertas soalan kekal dalam bahasa Inggeris asal.',
                    'تبقى ملاحظات المقرر وأوراق الأسئلة بلغتها الإنجليزية الأصلية.'),
                style: const TextStyle(color: AppColors.inkSoft, fontSize: 12.5),
              ),
              const Divider(height: 24),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: s.soundOn,
                onChanged: s.setSound,
                activeThumbColor: AppColors.cocoaLight,
                title: Text(trIn(l, 'Sound effects', 'Kesan bunyi', 'المؤثرات الصوتية')),
                subtitle: Text(trIn(l, 'Click sounds when answering', 'Bunyi klik semasa menjawab', 'صوت نقرة عند الإجابة')),
              ),
              Text(trIn(l, 'Narration speed', 'Kelajuan bacaan suara', 'سرعة القراءة الصوتية'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Slider(
                value: s.narrationRate,
                min: 0.3,
                max: 0.7,
                divisions: 4,
                label: '${(s.narrationRate / 0.5).toStringAsFixed(2)}×',
                activeColor: AppColors.cocoaLight,
                onChanged: (v) {
                  s.setNarrationRate(v);
                  AppScope.narratorOf(sheet).setRate(v);
                },
              ),
              const SizedBox(height: 8),
              TactileButton(
                label: trIn(l, 'Reset Progress', 'Set Semula Kemajuan', 'إعادة ضبط التقدم'),
                icon: Icons.restart_alt_rounded,
                style: TactileStyle.red,
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: sheet,
                    builder: (d) => AlertDialog(
                      backgroundColor: AppColors.creamLight,
                      title: Text(trIn(l, 'Reset all progress?', 'Set semula semua kemajuan?', 'إعادة ضبط كل التقدم؟')),
                      content: Text(trIn(
                        l,
                        'This clears your XP, streak, stage stars, missions, badges and bookmarks. Your account, character and posts are kept. This can’t be undone.',
                        'Ini akan memadam XP, rentetan, bintang peringkat, misi, lencana dan penanda anda. Akaun, watak dan hantaran anda dikekalkan. Tindakan ini tidak boleh dibatalkan.',
                        'سيؤدي هذا إلى مسح نقاط الخبرة والسلسلة ونجوم المراحل والمهام والأوسمة والإشارات المرجعية. يُحتفظ بحسابك وشخصيتك ومنشوراتك. لا يمكن التراجع عن ذلك.',
                      )),
                      actions: [
                        TextButton(onPressed: () => Navigator.of(d).pop(false), child: Text(Tx.cancel(l))),
                        TextButton(
                          onPressed: () => Navigator.of(d).pop(true),
                          child: Text(trIn(l, 'Reset', 'Set Semula', 'إعادة الضبط'),
                              style: const TextStyle(color: AppColors.wrong)),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    s.resetProgress();
                    if (sheet.mounted) Navigator.of(sheet).pop();
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: AppColors.creamLight,
        title: Text(d.tr('Log out?', 'Log keluar?', 'تسجيل الخروج؟')),
        content: Text(d.tr('Your progress stays saved on this device for next time.',
            'Kemajuan anda kekal disimpan pada peranti ini untuk kali seterusnya.',
            'يبقى تقدمك محفوظًا على هذا الجهاز للمرة القادمة.')),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(false), child: Text(Tx.cancel(d.lang))),
          TextButton(onPressed: () => Navigator.of(d).pop(true), child: Text(d.tr('Log out', 'Log keluar', 'تسجيل الخروج'))),
        ],
      ),
    );
    if (ok == true && context.mounted) AppScope.read(context).signOut();
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(label, style: const TextStyle(color: AppColors.inkSoft, fontSize: 14)),
        const SizedBox(height: 2),
        FittedBox(
          child: Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.letter, required this.active, required this.today});
  final String letter;
  final bool active;
  final bool today;

  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: active
          ? const RadialGradient(colors: [Color(0xFFF7DE9C), Color(0xFFDDAE55)])
          : null,
      color: active ? null : AppColors.creamLight,
      border: Border.all(
        color: today ? AppColors.flame : (active ? AppColors.goldDeep : AppColors.line),
        width: today ? 2 : 1.2,
      ),
    ),
    child: active
        ? const Icon(Icons.check_rounded, size: 17, color: AppColors.ink)
        : Text(letter, style: const TextStyle(color: AppColors.inkSoft, fontWeight: FontWeight.w700)),
  );
}

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.value, this.label, this.color);
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: CreamCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Column(
        children: [
          Icon(icon, color: color),
          FittedBox(
            child: Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          Text(label, style: const TextStyle(color: AppColors.inkSoft, fontSize: 12)),
        ],
      ),
    ),
  );
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.id,
    required this.name,
    required this.description,
    required this.earned,
  });

  final String id;
  final String name;
  final String description;
  final bool earned;

  static const _icons = <String, IconData>{
    'first_steps': Icons.directions_walk_rounded,
    'perfect': Icons.diamond_rounded,
    'streak3': Icons.local_fire_department_rounded,
    'streak7': Icons.whatshot_rounded,
    'bookworm': Icons.auto_stories_rounded,
    'listener': Icons.headphones_rounded,
    'halfway': Icons.flag_circle_rounded,
    'grand': Icons.workspace_premium_rounded,
    'voice': Icons.campaign_rounded,
    'xp1000': Icons.bolt_rounded,
  };

  @override
  Widget build(BuildContext context) => Tooltip(
    message: '$name: $description${earned ? ' ✓' : ''}',
    triggerMode: TooltipTriggerMode.tap,
    child: Column(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: earned
                ? const LinearGradient(
                    colors: [Color(0xFFF7DE9C), Color(0xFFC99A45)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: earned ? null : AppColors.parchment,
            border: Border.all(color: earned ? AppColors.goldDeep : AppColors.line, width: 2),
            boxShadow: earned
                ? [BoxShadow(color: AppColors.gold.withValues(alpha: 0.45), blurRadius: 10)]
                : null,
          ),
          child: Icon(
            earned ? _icons[id] : Icons.lock_rounded,
            color: earned ? AppColors.ink : AppColors.line,
            size: 26,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          name,
          maxLines: 2,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10.5,
            height: 1.1,
            fontWeight: FontWeight.w700,
            color: earned ? AppColors.ink : AppColors.inkSoft,
          ),
        ),
      ],
    ),
  );
}

class _MenuTile extends StatelessWidget {
  const _MenuTile(this.icon, this.title, this.onTap, {this.trailing});
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: CreamCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: AppColors.cocoaLight, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          if (trailing != null)
            Text(trailing!, style: const TextStyle(color: AppColors.inkSoft, fontWeight: FontWeight.w700)),
          const Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft),
        ],
      ),
    ),
  );
}
