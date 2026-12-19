import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_apps_rahman_pro_1/l10n/strings.dart';
import 'package:flutter_apps_rahman_pro_1/models/content.dart';
import 'package:flutter_apps_rahman_pro_1/services/prayer_times.dart';
import 'package:flutter_apps_rahman_pro_1/state/app_state.dart';

void main() {
  late AppState s;
  final now = DateTime(2026, 12, 17, 10);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    s = AppState(await SharedPreferences.getInstance(), clock: () => now);
  });

  /// Passes every stage of [level] with a perfect score.
  void clearLevel(int level) {
    for (var st = 1; st <= levelOf(level).stageCount; st++) {
      s.finishSession(level: level, stage: st, correct: 10, total: 10, outOfHearts: false);
    }
  }

  test('there are 9 levels with 40/50/60 questions split into stages', () {
    expect(levels.map((l) => l.questionCount), [40, 40, 60, 60, 50, 40, 40, 40, 50]);
    expect(levels.map((l) => l.stageCount), [4, 4, 6, 6, 5, 4, 4, 4, 5]);
    expect(s.totalStages, 42);
  });

  test('only level 1 stage 1 is open at the start', () {
    expect(s.currentLevel, 1);
    expect(s.isUnlocked(1), isTrue);
    expect(s.isUnlocked(2), isFalse);
    expect(s.isStageUnlocked(1, 1), isTrue);
    expect(s.isStageUnlocked(1, 2), isFalse);
  });

  test('passing a stage opens the next stage of the same level', () {
    final r = s.finishSession(level: 1, stage: 1, correct: 8, total: 10, outOfHearts: false);
    expect(r.passed, isTrue);
    expect(r.stars, 2);
    expect(r.nextStage, 2);
    expect(r.unlockedLevel, isNull);
    expect(s.isStageUnlocked(1, 2), isTrue);
    expect(s.isUnlocked(2), isFalse);
  });

  test('failing a stage keeps the next one locked', () {
    final r = s.finishSession(level: 1, stage: 1, correct: 5, total: 10, outOfHearts: false);
    expect(r.passed, isFalse);
    expect(r.nextStage, isNull);
    expect(s.isStageUnlocked(1, 2), isFalse);
  });

  test('running out of hearts fails the stage', () {
    final r = s.finishSession(level: 1, stage: 1, correct: 4, total: 4, outOfHearts: true);
    expect(r.passed, isFalse);
  });

  test('finishing every stage completes the level and unlocks the next', () {
    for (var st = 1; st < 4; st++) {
      s.finishSession(level: 1, stage: st, correct: 10, total: 10, outOfHearts: false);
    }
    final r = s.finishSession(level: 1, stage: 4, correct: 10, total: 10, outOfHearts: false);
    expect(r.levelCompleted, isTrue);
    expect(r.unlockedLevel, 2);
    expect(s.isLevelCompleted(1), isTrue);
    expect(s.levelStars(1), 3);
    expect(s.currentLevel, 2);
    expect(s.badges, contains('first_steps'));
  });

  test('all 9 levels complete the course', () {
    for (var l = 1; l <= levelCount; l++) {
      clearLevel(l);
    }
    expect(s.completedLevels, 9);
    expect(s.courseProgress, 1);
    expect(s.badges, containsAll(['halfway', 'grand']));
  });

  test('practice rounds do not change stage progress', () {
    s.finishSession(level: null, correct: 6, total: 6, outOfHearts: false, practice: true);
    expect(s.completedStages, 0);
  });

  test('progress and language survive a restart', () async {
    s.finishSession(level: 1, stage: 1, correct: 10, total: 10, outOfHearts: false);
    s.setLanguage(AppLanguage.ms);
    await s.flush();
    final again = AppState(await SharedPreferences.getInstance(), clock: () => now);
    expect(again.stageProgress(1, 1).stars, 3);
    expect(again.language, AppLanguage.ms);
  });

  test('progress saved by the old 15-unit layout is not reused', () async {
    SharedPreferences.setMockInitialValues({
      'orienquest_state_v1': '{"units": {"1": {"stars": 3, "best": 1.0, "attempts": 1}}, "xp": 50}',
    });
    final old = AppState(await SharedPreferences.getInstance(), clock: () => now);
    expect(old.completedStages, 0);
    expect(old.xp, 50);
  });

  test('profile picture is the picture chosen on the character page', () {
    for (final c in Character.values) {
      expect(c.avatar, c.portrait);
    }
    s.chooseCharacter(Character.layla);
    expect(s.character!.avatar, 'assets/images/char_layla.png');
    // Posts saved with the old avatar art show the character picture.
    expect(Character.syncAvatar('assets/images/avatar_tariq_chibi.png'), Character.tariq.portrait);
    expect(Character.syncAvatar('assets/images/logo.png'), 'assets/images/logo.png');
  });

  test('new posts use the chosen character picture', () {
    s.signIn(name: 'Rahman', email: 'r@example.com');
    s.chooseCharacter(Character.layla);
    s.addPost(unit: 1, kind: PostKind.tip, text: 'Hello');
    expect(s.posts.first.avatar, Character.layla.portrait);
  });

  test('labels follow the chosen language', () {
    expect(Tx.level(AppLanguage.en, 3), 'Level 3');
    expect(Tx.level(AppLanguage.ms, 3), 'Tahap 3');
    expect(Tx.level(AppLanguage.ar, 3), 'المستوى 3');
    expect(AppLanguage.ar.isRtl, isTrue);
    expect(AppState.badgeInfo('grand', AppLanguage.ms).$1, 'Sarjana Agung');
  });

  test('unit-based note bookmarks carry over to levels', () async {
    SharedPreferences.setMockInitialValues({
      'orienquest_state_v1': '{"loggedIn":true,"bookmarks":[4,11,14],"notesEverRead":[3,5],"listened":["12"]}',
    });
    final a = AppState(await SharedPreferences.getInstance(), clock: () => now);
    expect(a.bookmarks, {3, 6, 9});
    expect(a.notesEverRead, {3});
    expect(a.listenedUnits, {'7'});
    await a.flush();
    final b = AppState(await SharedPreferences.getInstance(), clock: () => now);
    expect(b.bookmarks, {3, 6, 9});
  });

  test('prayer times for Kuala Lumpur are in order, and the city is saved', () async {
    final t = prayerTimesFor(prayerCityNamed('Kuala Lumpur'), DateTime(2026, 12, 17));
    final order = [for (final p in Prayer.values) t[p]!];
    for (var i = 1; i < order.length; i++) {
      expect(order[i].isAfter(order[i - 1]), isTrue);
    }
    expect(t[Prayer.zohor]!.hour, 13);
    expect(qiblaBearing(prayerCityNamed('Kuala Lumpur')).round(), inInclusiveRange(292, 293));
    s.setPrayerCity('Kota Bharu');
    await s.flush();
    expect(AppState(await SharedPreferences.getInstance(), clock: () => now).prayerCity, 'Kota Bharu');
  });
}
