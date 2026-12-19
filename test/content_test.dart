import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_apps_rahman_pro_1/data/content_repository.dart';
import 'package:flutter_apps_rahman_pro_1/models/content.dart';
import 'package:flutter_apps_rahman_pro_1/screens/play/game_steps.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ContentRepository content;

  setUpAll(() async {
    content = await ContentRepository.load();
  });

  test('every level holds all the questions of its paper', () {
    expect(content.questions.length, 420);
    for (final l in levels) {
      expect(content.questionsForLevel(l.number).length, l.questionCount, reason: 'Level ${l.number}');
    }
  });

  test('every question has 4 options and a valid answer', () {
    for (final q in content.questions) {
      expect(q.options.length, 4, reason: q.id);
      expect(q.answer, inInclusiveRange(0, 3), reason: q.id);
      expect(q.options.every((o) => o.trim().isNotEmpty), isTrue, reason: q.id);
    }
  });

  test('stages use each question of a level exactly once', () {
    for (final l in levels) {
      final ids = <String>[];
      for (var st = 1; st <= l.stageCount; st++) {
        final qs = content.stageQuestions(l.number, st);
        // Questions are dealt round-robin, so earlier stages may get one extra.
        final expected = (l.questionCount - st + l.stageCount) ~/ l.stageCount;
        expect(qs.length, expected, reason: 'Level ${l.number} stage $st');
        ids.addAll(qs.map((q) => q.id));
      }
      expect(ids.toSet().length, l.questionCount);
    }
  });

  test('a stage mixes the games and still scores every question', () {
    var scramble = 0, matching = 0, puzzle = 0;
    for (final l in levels) {
      for (var st = 1; st <= l.stageCount; st++) {
        final qs = content.stageQuestions(l.number, st);
        final steps = buildStageSteps(qs);
        final covered = steps.expand((s) => s.questions).map((q) => q.id).toList();
        expect(covered.toSet(), qs.map((q) => q.id).toSet());
        expect(covered.length, qs.length);
        scramble += steps.whereType<ScrambleStep>().length;
        matching += steps.whereType<MatchStep>().length;
        puzzle += steps.whereType<McqStep>().where((s) => s.isPuzzle).length;
      }
    }
    expect(scramble, greaterThan(30));
    expect(matching, greaterThan(30));
    expect(puzzle, greaterThan(30));
  });

  test('shuffling options keeps the right answer', () {
    for (final q in content.questions.take(50)) {
      final s = ContentRepository.shuffled(q);
      expect(s.correctText, q.correctText);
    }
  });

  test('notes exist for all 15 units', () {
    for (var u = 1; u <= 15; u++) {
      expect(content.notesFor(u).sections, isNotEmpty);
      expect(levelForUnit(u).units, contains(u));
    }
  });

  test('every level has a slide deck that opens with a cover and ends with a recap', () {
    expect(content.topicNotes, hasLength(levelCount));
    expect(content.topicNotes.fold<int>(0, (n, t) => n + t.slides.length), 61);
    for (final n in content.topicNotes) {
      expect(n.slides.first.type, 'cover', reason: 'Level ${n.level}');
      expect(n.slides.last.type, 'recap', reason: 'Level ${n.level}');
      expect(n.paragraphs.every((p) => !p.contains('*')), isTrue);
    }
    final hits = content.searchSlides('Edward Said');
    expect(hits, isNotEmpty);
    expect(hits.first.level, 1);
  });
}
