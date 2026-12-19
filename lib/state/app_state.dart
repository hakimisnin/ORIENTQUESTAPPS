import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/strings.dart';
import '../models/content.dart';

/// Explorer characters from the character page.
enum Character {
  tariq(
    name: 'Tariq',
    tags: [('History', 'Sejarah', 'التاريخ'), ('Navigation', 'Navigasi', 'الملاحة'), ('Lore', 'Hikayat', 'التراث')],
    portrait: 'assets/images/char_tariq.png',
    legacyAvatar: 'assets/images/avatar_tariq_chibi.png',
  ),
  layla(
    name: 'Layla',
    tags: [('Artifacts', 'Artifak', 'الآثار'), ('Languages', 'Bahasa', 'اللغات'), ('Lore', 'Hikayat', 'التراث')],
    portrait: 'assets/images/char_layla.png',
    legacyAvatar: 'assets/images/avatar_layla.png',
  );

  const Character({
    required this.name,
    required List<(String, String, String)> tags,
    required this.portrait,
    required this.legacyAvatar,
  }) : _tags = tags;

  final String name;
  final List<(String, String, String)> _tags;

  /// The picture shown on the character page.
  final String portrait;

  /// Old separate avatar art. It didn't match the character page, so it is
  /// no longer shown; kept only to recognise it in saved posts.
  final String legacyAvatar;

  /// Profile picture everywhere in the app: the same image the learner
  /// picked on the character page, so the two always match.
  String get avatar => portrait;

  String title(AppLanguage l) => trIn(l, 'Scholar-Explorer', 'Sarjana-Penjelajah', 'باحث مستكشف');

  List<String> tags(AppLanguage l) => [for (final t in _tags) trIn(l, t.$1, t.$2, t.$3)];

  /// Maps any stored avatar path (including the old avatar art) to the
  /// matching character's current picture.
  static String syncAvatar(String path) {
    for (final c in Character.values) {
      if (path == c.legacyAvatar || path == c.portrait) return c.avatar;
    }
    return path;
  }
}

enum PowerCard { fiftyFifty, extraTime, hint }

class UnitProgress {
  UnitProgress({this.stars = 0, this.bestAccuracy = 0, this.attempts = 0});

  factory UnitProgress.fromJson(Map<String, dynamic> j) => UnitProgress(
    stars: j['stars'] as int? ?? 0,
    bestAccuracy: (j['best'] as num?)?.toDouble() ?? 0,
    attempts: j['attempts'] as int? ?? 0,
  );

  int stars;
  double bestAccuracy;
  int attempts;

  bool get completed => stars > 0;

  Map<String, dynamic> toJson() => {
    'stars': stars,
    'best': bestAccuracy,
    'attempts': attempts,
  };
}

class Comment {
  Comment({required this.author, required this.text, required this.at});

  factory Comment.fromJson(Map<String, dynamic> j) => Comment(
    author: j['author'] as String,
    text: j['text'] as String,
    at: DateTime.parse(j['at'] as String),
  );

  final String author;
  final String text;
  final DateTime at;

  Map<String, dynamic> toJson() => {
    'author': author,
    'text': text,
    'at': at.toIso8601String(),
  };
}

enum PostKind {
  tip('Study Tip', 'Tip Belajar', 'نصيحة دراسية'),
  summary('Summary', 'Ringkasan', 'ملخص'),
  reflection('Reflection', 'Refleksi', 'تأمل'),
  question('Question', 'Soalan', 'سؤال');

  const PostKind(this._en, this._ms, this._ar);
  final String _en;
  final String _ms;
  final String _ar;

  String label(AppLanguage l) => trIn(l, _en, _ms, _ar);
}

class Post {
  Post({
    required this.id,
    required this.author,
    required this.avatar,
    required this.unit,
    required this.kind,
    required this.text,
    required this.at,
    this.likes = 0,
    this.likedByMe = false,
    List<Comment>? comments,
    this.mine = false,
  }) : comments = comments ?? [];

  factory Post.fromJson(Map<String, dynamic> j) => Post(
    id: j['id'] as String,
    author: j['author'] as String,
    avatar: Character.syncAvatar(j['avatar'] as String),
    unit: j['unit'] as int,
    kind: PostKind.values.byName(j['kind'] as String),
    text: j['text'] as String,
    at: DateTime.parse(j['at'] as String),
    likes: j['likes'] as int? ?? 0,
    likedByMe: j['liked'] as bool? ?? false,
    comments: [
      for (final c in (j['comments'] as List? ?? []))
        Comment.fromJson(c as Map<String, dynamic>),
    ],
    mine: j['mine'] as bool? ?? false,
  );

  final String id;
  final String author;
  final String avatar;
  final int unit;
  final PostKind kind;
  final String text;
  final DateTime at;
  int likes;
  bool likedByMe;
  final List<Comment> comments;
  final bool mine;

  Map<String, dynamic> toJson() => {
    'id': id,
    'author': author,
    'avatar': avatar,
    'unit': unit,
    'kind': kind.name,
    'text': text,
    'at': at.toIso8601String(),
    'likes': likes,
    'liked': likedByMe,
    'comments': [for (final c in comments) c.toJson()],
    'mine': mine,
  };
}

/// Result of finishing a quiz session, shown on the level-complete screen.
class SessionResult {
  const SessionResult({
    required this.level,
    required this.stage,
    required this.correct,
    required this.total,
    required this.xpEarned,
    required this.stars,
    required this.passed,
    required this.newBadges,
    this.nextStage,
    this.unlockedLevel,
    this.levelCompleted = false,
  });

  /// Level and stage played, or null for a practice round.
  final int? level;
  final int? stage;

  /// The stage to play next in the same level, when this one was passed.
  final int? nextStage;

  /// A level newly unlocked by finishing this stage's level.
  final int? unlockedLevel;

  /// Whether this session completed every stage of its level.
  final bool levelCompleted;
  final int correct;
  final int total;
  final int xpEarned;
  final int stars;
  final bool passed;
  /// Badge ids earned in this session.
  final List<String> newBadges;

  double get accuracy => total == 0 ? 0 : correct / total;
}

/// All learner progress, persisted as one JSON document in local storage.
class AppState extends ChangeNotifier {
  AppState(this._prefs, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    _load();
  }

  static const _key = 'orienquest_state_v1';

  /// Version of the level layout. Version 2 = 9 levels made of stages
  /// (version 1 was 15 one-unit levels, whose stars no longer apply).
  static const _levelsVersion = 2;
  static const maxHearts = 5;
  static const heartRegen = Duration(minutes: 30);
  static const passMark = 0.6;

  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  // ---- profile ----
  bool loggedIn = false;
  String name = '';
  String email = '';
  DateTime joinedAt = DateTime.now();
  Character? character;

  // ---- progress ----
  int xp = 0;
  int totalCorrect = 0;
  int totalAnswered = 0;
  int _hearts = maxHearts;
  DateTime _heartsAt = DateTime.now();
  final Map<PowerCard, int> powerCards = {
    PowerCard.fiftyFifty: 1,
    PowerCard.extraTime: 1,
    PowerCard.hint: 1,
  };
  /// Progress per stage, keyed "level.stage" (e.g. "3.2").
  final Map<String, UnitProgress> stages = {};
  final Set<String> activeDays = {};
  final Set<int> bookmarks = {};
  final Set<int> notesEverRead = {};
  final Set<String> listenedUnits = {};

  /// Per-day counters (key yyyy-mm-dd) and per-week counters (key = Monday).
  final Map<String, Map<String, dynamic>> _daily = {};
  final Map<String, Map<String, dynamic>> _weekly = {};
  final Set<String> claimed = {};
  final Set<String> badges = {};

  // ---- community ----
  final List<Post> posts = [];

  // ---- settings ----
  bool soundOn = true;
  double narrationRate = 0.5;
  AppLanguage language = AppLanguage.en;

  /// City used for the prayer times and qibla on the Home page.
  String prayerCity = 'Kuala Lumpur';

  // ------------------------------------------------------------ helpers ---
  DateTime get now => _clock();

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String weekKey(DateTime d) {
    final monday = DateTime(d.year, d.month, d.day).subtract(
      Duration(days: d.weekday - 1),
    );
    return dayKey(monday);
  }

  String get todayKey => dayKey(now);
  String get thisWeekKey => weekKey(now);

  Map<String, dynamic> get today => _daily.putIfAbsent(todayKey, () => {});
  Map<String, dynamic> get thisWeek => _weekly.putIfAbsent(thisWeekKey, () => {});

  int counter(Map<String, dynamic> bucket, String k) => bucket[k] as int? ?? 0;

  void _bump(String k, [int by = 1]) {
    today[k] = counter(today, k) + by;
    thisWeek[k] = counter(thisWeek, k) + by;
  }

  // ------------------------------------------------------------- hearts ---
  int get hearts {
    _regenHearts();
    return _hearts;
  }

  /// Time until the next heart is restored, or null when full.
  Duration? get nextHeartIn {
    _regenHearts();
    if (_hearts >= maxHearts) return null;
    return heartRegen - now.difference(_heartsAt);
  }

  void _regenHearts() {
    if (_hearts >= maxHearts) {
      _heartsAt = now;
      return;
    }
    final gained = now.difference(_heartsAt).inMinutes ~/ heartRegen.inMinutes;
    if (gained > 0) {
      _hearts = min(maxHearts, _hearts + gained);
      _heartsAt = _heartsAt.add(heartRegen * gained);
    }
  }

  void loseHeart() {
    _regenHearts();
    if (_hearts == maxHearts) _heartsAt = now;
    _hearts = max(0, _hearts - 1);
    _save();
  }

  void restoreHeart([int n = 1]) {
    _regenHearts();
    _hearts = min(maxHearts, _hearts + n);
    _save();
  }

  // ------------------------------------------------------------- streak ---
  int get streak {
    var d = DateTime(now.year, now.month, now.day);
    if (!activeDays.contains(dayKey(d))) {
      d = d.subtract(const Duration(days: 1));
    }
    var n = 0;
    while (activeDays.contains(dayKey(d))) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  bool get activeToday => activeDays.contains(todayKey);

  /// Monday-to-Sunday flags for the current week.
  List<bool> get weekActivity {
    final monday = DateTime(now.year, now.month, now.day).subtract(
      Duration(days: now.weekday - 1),
    );
    return [
      for (var i = 0; i < 7; i++)
        activeDays.contains(dayKey(monday.add(Duration(days: i)))),
    ];
  }

  void _markActive() => activeDays.add(todayKey);

  // ------------------------------------------------------------ progress ---
  static String _stageKey(int level, int stage) => '$level.$stage';

  UnitProgress stageProgress(int level, int stage) =>
      stages[_stageKey(level, stage)] ?? UnitProgress();

  bool isLevelCompleted(int level) {
    final l = levelOf(level);
    for (var st = 1; st <= l.stageCount; st++) {
      if (!stageProgress(level, st).completed) return false;
    }
    return true;
  }

  bool isUnlocked(int level) => level == 1 || isLevelCompleted(level - 1);

  bool isStageUnlocked(int level, int stage) =>
      isUnlocked(level) && (stage == 1 || stageProgress(level, stage - 1).completed);

  int stagesDone(int level) {
    var n = 0;
    for (var st = 1; st <= levelOf(level).stageCount; st++) {
      if (stageProgress(level, st).completed) n++;
    }
    return n;
  }

  /// Stars for a whole level: the lowest stage score once every stage is done.
  int levelStars(int level) {
    if (!isLevelCompleted(level)) return 0;
    var m = 3;
    for (var st = 1; st <= levelOf(level).stageCount; st++) {
      m = min(m, stageProgress(level, st).stars);
    }
    return m;
  }

  /// First unfinished stage of [level] (or 1 when all are done).
  int nextStageOf(int level) {
    for (var st = 1; st <= levelOf(level).stageCount; st++) {
      if (!stageProgress(level, st).completed) return st;
    }
    return 1;
  }

  int get completedLevels =>
      [for (var l = 1; l <= levelCount; l++) l].where(isLevelCompleted).length;

  int get totalStages => levels.fold(0, (a, l) => a + l.stageCount);

  int get completedStages => [
    for (final lv in levels)
      for (var st = 1; st <= lv.stageCount; st++)
        if (stageProgress(lv.number, st).completed) 1,
  ].length;

  /// The first level not yet completed (the learner's current level).
  int get currentLevel {
    for (var l = 1; l <= levelCount; l++) {
      if (!isLevelCompleted(l)) return l;
    }
    return levelCount;
  }

  double get courseProgress => completedStages / totalStages;

  String get rank {
    if (xp >= 3000) return 'Orientalist Sage';
    if (xp >= 1500) return 'Master Scholar';
    if (xp >= 600) return 'Scholar';
    if (xp >= 200) return 'Explorer';
    return 'Novice';
  }

  String rankIn(AppLanguage l) => Tx.rank(l, rank);

  /// Progress to the next rank, 0..1 (used for the avatar ring).
  double get rankProgress {
    const steps = [0, 200, 600, 1500, 3000];
    for (var i = 1; i < steps.length; i++) {
      if (xp < steps[i]) {
        return (xp - steps[i - 1]) / (steps[i] - steps[i - 1]);
      }
    }
    return 1;
  }

  /// Records one answered question during a session.
  void recordAnswer({required bool correct}) {
    totalAnswered++;
    if (correct) {
      totalCorrect++;
      _bump('correct');
    }
    _save();
  }

  /// Records a finished session and returns the summary to show.
  SessionResult finishSession({
    required int? level,
    int? stage,
    required int correct,
    required int total,
    required bool outOfHearts,
    bool practice = false,
  }) {
    final accuracy = total == 0 ? 0.0 : correct / total;
    final passed = !outOfHearts && accuracy >= passMark;
    var earned = correct * 10;
    if (passed) earned += 20;
    if (passed && correct == total) earned += 15;
    if (practice) earned = (earned / 2).round();
    xp += earned;
    _bump('xp', earned);
    _bump('quizzes');
    if (accuracy >= 0.8 && !outOfHearts) _bump('high80');
    _markActive();

    int? nextStage;
    int? unlockedLevel;
    var levelDone = false;
    var stars = 0;
    if (level != null && stage != null && !practice) {
      final wasLevelDone = isLevelCompleted(level);
      final p = stages.putIfAbsent(_stageKey(level, stage), UnitProgress.new);
      final wasCompleted = p.completed;
      p.attempts++;
      if (passed) {
        stars = accuracy >= 1 ? 3 : (accuracy >= 0.8 ? 2 : 1);
        p.stars = max(p.stars, stars);
        p.bestAccuracy = max(p.bestAccuracy, accuracy);
        if (!wasCompleted) _bump('stagesCompleted');
        if (isLevelCompleted(level)) {
          levelDone = !wasLevelDone;
          if (levelDone && level < levelCount) unlockedLevel = level + 1;
        } else {
          nextStage = nextStageOf(level);
        }
      }
      if (level == 1 && accuracy >= 0.8 && !outOfHearts) _bump('level1High');
    }
    if (practice) restoreHeart();
    final newBadges = _checkBadges();
    _save();
    return SessionResult(
      level: level,
      stage: stage,
      correct: correct,
      total: total,
      xpEarned: earned,
      stars: stars,
      passed: passed,
      nextStage: nextStage,
      unlockedLevel: unlockedLevel,
      levelCompleted: levelDone,
      newBadges: newBadges,
    );
  }

  bool useCard(PowerCard c) {
    if ((powerCards[c] ?? 0) <= 0) return false;
    powerCards[c] = powerCards[c]! - 1;
    _save();
    return true;
  }

  void addCard(PowerCard c, [int n = 1]) {
    powerCards[c] = (powerCards[c] ?? 0) + n;
    _save();
  }

  // --------------------------------------------------------------- notes ---
  /// Notes are tracked per level (topic): bookmarks, reads and listens.
  void toggleBookmark(int level) {
    bookmarks.contains(level) ? bookmarks.remove(level) : bookmarks.add(level);
    _save();
  }

  void markNoteRead(int level) {
    final list = (today['notesRead'] as List?)?.cast<int>() ?? <int>[];
    if (!list.contains(level)) {
      today['notesRead'] = [...list, level];
      final wk = (thisWeek['notesRead'] as List?)?.cast<int>() ?? <int>[];
      if (!wk.contains(level)) thisWeek['notesRead'] = [...wk, level];
    }
    notesEverRead.add(level);
    _markActive();
    _checkBadges();
    _save();
  }

  int get notesReadToday => (today['notesRead'] as List?)?.length ?? 0;
  int get notesReadThisWeek => (thisWeek['notesRead'] as List?)?.length ?? 0;

  void markListened(int level) {
    listenedUnits.add('$level');
    _bump('listened');
    _markActive();
    _checkBadges();
    _save();
  }

  // ------------------------------------------------------------ missions ---
  bool isClaimed(String missionKey) => claimed.contains(missionKey);

  void claim(String missionKey, {required int xpReward, PowerCard? card}) {
    if (claimed.contains(missionKey)) return;
    claimed.add(missionKey);
    xp += xpReward;
    _bump('xp', xpReward);
    if (card != null) powerCards[card] = (powerCards[card] ?? 0) + 1;
    _checkBadges();
    _save();
  }

  // ----------------------------------------------------------- community ---
  void addPost({required int unit, required PostKind kind, required String text}) {
    posts.insert(
      0,
      Post(
        id: '${now.microsecondsSinceEpoch}',
        author: name,
        avatar: character?.avatar ?? Character.tariq.avatar,
        unit: unit,
        kind: kind,
        text: text,
        at: now,
        mine: true,
      ),
    );
    _bump('posts');
    _markActive();
    _checkBadges();
    _save();
  }

  void deletePost(Post p) {
    posts.remove(p);
    _save();
  }

  void toggleLike(Post p) {
    p.likedByMe = !p.likedByMe;
    p.likes += p.likedByMe ? 1 : -1;
    _save();
  }

  void addComment(Post p, String text) {
    p.comments.add(Comment(author: name, text: text, at: now));
    _save();
  }

  // -------------------------------------------------------------- badges ---
  static const badgeIds = [
    'first_steps', 'perfect', 'streak3', 'streak7', 'bookworm',
    'listener', 'halfway', 'grand', 'voice', 'xp1000',
  ];

  /// (name, description) of a badge in [l].
  static (String, String) badgeInfo(String id, AppLanguage l) => switch (id) {
    'first_steps' => (trIn(l, 'First Steps', 'Langkah Pertama', 'الخطوات الأولى'),
        trIn(l, 'Complete your first level', 'Selesaikan level pertama anda', 'أكمل مرحلتك الأولى')),
    'perfect' => (trIn(l, 'Flawless', 'Sempurna', 'بلا أخطاء'),
        trIn(l, 'Score 100% on a level', 'Dapatkan 100% dalam satu level', 'احصل على 100٪ في مستوى')),
    'streak3' => (trIn(l, 'On Fire', 'Bersemangat', 'متّقد'),
        trIn(l, 'Reach a 3-day streak', 'Capai rentetan 3 hari', 'حقق سلسلة 3 أيام')),
    'streak7' => (trIn(l, 'Unstoppable', 'Tak Terhenti', 'لا يتوقف'),
        trIn(l, 'Reach a 7-day streak', 'Capai rentetan 7 hari', 'حقق سلسلة 7 أيام')),
    'bookworm' => (trIn(l, 'Bookworm', 'Ulat Buku', 'محب القراءة'),
        trIn(l, 'Read notes from 5 topics', 'Baca nota daripada 5 topik', 'اقرأ ملاحظات 5 مواضيع')),
    'listener' => (trIn(l, 'Good Listener', 'Pendengar Setia', 'مستمع جيد'),
        trIn(l, 'Listen to a voice note', 'Dengar satu nota suara', 'استمع إلى ملاحظة صوتية')),
    'halfway' => (trIn(l, 'Halfway There', 'Separuh Jalan', 'في منتصف الطريق'),
        trIn(l, 'Complete 5 topics', 'Selesaikan 5 topik', 'أكمل 5 مواضيع')),
    'grand' => (trIn(l, 'Grand Scholar', 'Sarjana Agung', 'العالم الكبير'),
        trIn(l, 'Complete all 9 topics', 'Selesaikan kesemua 9 topik', 'أكمل المواضيع التسعة كلها')),
    'voice' => (trIn(l, 'Community Voice', 'Suara Komuniti', 'صوت المجتمع'),
        trIn(l, 'Share a post', 'Kongsi satu hantaran', 'شارك منشورًا')),
    _ => (trIn(l, 'XP Hunter', 'Pemburu XP', 'صائد النقاط'),
        trIn(l, 'Earn 1,000 XP', 'Kumpul 1,000 XP', 'اجمع 1000 نقطة خبرة')),
  };

  List<String> _checkBadges() {
    final earned = <String>[];
    void check(String id, bool cond) {
      if (cond && badges.add(id)) earned.add(id);
    }

    check('first_steps', completedStages >= 1);
    check('perfect', stages.values.any((u) => u.stars >= 3));
    check('streak3', streak >= 3);
    check('streak7', streak >= 7);
    check('bookworm', notesEverRead.length >= 5);
    check('listener', listenedUnits.isNotEmpty);
    check('halfway', completedLevels >= 5);
    check('grand', completedLevels >= levelCount);
    check('voice', posts.any((p) => p.mine));
    check('xp1000', xp >= 1000);
    return earned;
  }

  // ------------------------------------------------------------- account ---
  void signIn({required String name, required String email}) {
    final isNew = this.email != email || this.name.isEmpty;
    loggedIn = true;
    this.email = email;
    if (name.isNotEmpty) this.name = name;
    if (this.name.isEmpty) this.name = email.split('@').first;
    if (isNew && stages.isEmpty && xp == 0) joinedAt = now;
    _seedPosts();
    _save();
  }

  void signOut() {
    loggedIn = false;
    _save();
  }

  void chooseCharacter(Character c) {
    character = c;
    _save();
  }

  void rename(String n) {
    name = n.trim();
    _save();
  }

  void setSound(bool on) {
    soundOn = on;
    _save();
  }

  void setNarrationRate(double r) {
    narrationRate = r;
    _save();
  }

  void setPrayerCity(String city) {
    prayerCity = city;
    _save();
  }

  void setLanguage(AppLanguage l) {
    language = l;
    _save();
  }

  /// Clears learning progress but keeps the account, character and posts.
  void resetProgress() {
    xp = 0;
    totalCorrect = 0;
    totalAnswered = 0;
    _hearts = maxHearts;
    _heartsAt = now;
    powerCards
      ..[PowerCard.fiftyFifty] = 1
      ..[PowerCard.extraTime] = 1
      ..[PowerCard.hint] = 1;
    stages.clear();
    activeDays.clear();
    bookmarks.clear();
    notesEverRead.clear();
    listenedUnits.clear();
    _daily.clear();
    _weekly.clear();
    claimed.clear();
    badges.clear();
    _save();
  }

  /// Starter posts so the Sharing Corner isn't empty on first launch. They
  /// are authored by the app and say so.
  void _seedPosts() {
    if (posts.isNotEmpty) return;
    final t = now;
    posts.addAll([
      Post(
        id: 'seed-1',
        author: 'OrienQuest Team',
        avatar: 'assets/images/logo.png',
        unit: 1,
        kind: PostKind.tip,
        text:
            'Remember the three interdependent features in Edward Said’s definition of orientalism: an academic discipline, a style of thought based on the Orient/Occident distinction, and a Western style for dominating the Orient. Try writing each in your own words!',
        at: t.subtract(const Duration(hours: 5)),
        likes: 3,
      ),
      Post(
        id: 'seed-2',
        author: 'OrienQuest Team',
        avatar: 'assets/images/logo.png',
        unit: 6,
        kind: PostKind.question,
        text:
            'Discussion: why did the martyrdom of many Qurrāʾ at the Battle of Yamāmah push ʿUmar to urge Abū Bakr to compile the Qurʾān? Share your answer below.',
        at: t.subtract(const Duration(days: 1)),
        likes: 2,
      ),
    ]);
  }

  // --------------------------------------------------------- persistence ---
  Timer? _saveTimer;

  void _save() {
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 250), flush);
  }

  /// Writes state now (also called by the debounced saver).
  Future<void> flush() async {
    _saveTimer?.cancel();
    // Keep only the last 21 days / 6 weeks of counters.
    final cutoff = dayKey(now.subtract(const Duration(days: 21)));
    _daily.removeWhere((k, _) => k.compareTo(cutoff) < 0);
    final wCutoff = weekKey(now.subtract(const Duration(days: 42)));
    _weekly.removeWhere((k, _) => k.compareTo(wCutoff) < 0);
    await _prefs.setString(_key, jsonEncode(_toJson()));
  }

  Map<String, dynamic> _toJson() => {
    'loggedIn': loggedIn,
    'name': name,
    'email': email,
    'joinedAt': joinedAt.toIso8601String(),
    'character': character?.name,
    'xp': xp,
    'totalCorrect': totalCorrect,
    'totalAnswered': totalAnswered,
    'hearts': _hearts,
    'heartsAt': _heartsAt.toIso8601String(),
    'powerCards': {for (final e in powerCards.entries) e.key.name: e.value},
    'levelsVersion': _levelsVersion,
    'stages': {for (final e in stages.entries) e.key: e.value.toJson()},
    'activeDays': activeDays.toList(),
    'bookmarks': bookmarks.toList(),
    'notesEverRead': notesEverRead.toList(),
    'listened': listenedUnits.toList(),
    // Notes bookmarks, reads and listens are kept per level (topic) since
    // the slide-poster notes; older saves kept them per unit.
    'notesByLevel': true,
    'daily': _daily,
    'weekly': _weekly,
    'claimed': claimed.toList(),
    'badges': badges.toList(),
    'posts': [for (final p in posts) p.toJson()],
    'soundOn': soundOn,
    'narrationRate': narrationRate,
    'language': language.name,
    'prayerCity': prayerCity,
  };

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      loggedIn = j['loggedIn'] as bool? ?? false;
      name = j['name'] as String? ?? '';
      email = j['email'] as String? ?? '';
      joinedAt = DateTime.tryParse(j['joinedAt'] as String? ?? '') ?? now;
      final c = j['character'] as String?;
      // Character overrides `name` with its display name, so match on that.
      character = Character.values
          .where((v) => v.name.toLowerCase() == c?.toLowerCase())
          .firstOrNull;
      xp = j['xp'] as int? ?? 0;
      totalCorrect = j['totalCorrect'] as int? ?? 0;
      totalAnswered = j['totalAnswered'] as int? ?? 0;
      _hearts = j['hearts'] as int? ?? maxHearts;
      _heartsAt = DateTime.tryParse(j['heartsAt'] as String? ?? '') ?? now;
      (j['powerCards'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
        final card = PowerCard.values.asNameMap()[k];
        if (card != null) powerCards[card] = v as int;
      });
      if (j['levelsVersion'] == _levelsVersion) {
        (j['stages'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
          stages[k] = UnitProgress.fromJson(v as Map<String, dynamic>);
        });
      }
      activeDays.addAll((j['activeDays'] as List? ?? []).cast<String>());
      final byLevel = j['notesByLevel'] == true;
      int levelOfNote(int n) => byLevel ? n : levelForUnit(n).number;
      bookmarks.addAll([for (final n in (j['bookmarks'] as List? ?? []).cast<int>()) levelOfNote(n)]);
      notesEverRead.addAll([for (final n in (j['notesEverRead'] as List? ?? []).cast<int>()) levelOfNote(n)]);
      listenedUnits.addAll([
        for (final n in (j['listened'] as List? ?? []).cast<String>()) '${levelOfNote(int.parse(n))}',
      ]);
      (j['daily'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
        _daily[k] = Map<String, dynamic>.from(v as Map);
      });
      (j['weekly'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
        _weekly[k] = Map<String, dynamic>.from(v as Map);
      });
      claimed.addAll((j['claimed'] as List? ?? []).cast<String>());
      badges.addAll((j['badges'] as List? ?? []).cast<String>());
      posts.addAll([
        for (final p in (j['posts'] as List? ?? []))
          Post.fromJson(p as Map<String, dynamic>),
      ]);
      soundOn = j['soundOn'] as bool? ?? true;
      narrationRate = (j['narrationRate'] as num?)?.toDouble() ?? 0.5;
      language = AppLanguage.values.asNameMap()[j['language']] ?? AppLanguage.en;
      prayerCity = j['prayerCity'] as String? ?? prayerCity;
    } catch (e) {
      debugPrint('OrienQuest: could not read saved progress ($e)');
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }
}
