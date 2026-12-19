import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../models/content.dart';

/// Loads the bundled notes and question bank and answers lookups on them.
class ContentRepository {
  ContentRepository._(this.questions, this.notes, this.topicNotes);

  static Future<ContentRepository> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    final q = jsonDecode(await b.loadString('assets/data/questions.json'));
    final n = jsonDecode(await b.loadString('assets/data/notes.json'));
    final t = jsonDecode(await b.loadString('assets/data/topic_notes.json'));
    return ContentRepository._(
      [for (final j in q as List) Question.fromJson(j as Map<String, dynamic>)],
      [for (final j in n as List) UnitNotes.fromJson(j as Map<String, dynamic>)],
      [
        for (final j in (t as Map<String, dynamic>)['topics'] as List)
          TopicNotes.fromJson(j as Map<String, dynamic>),
      ],
    );
  }

  final List<Question> questions;

  /// Full text of each unit's lecture slides (explanations, the unit reader).
  final List<UnitNotes> notes;

  /// The slide-poster study notes: one deck per level (topic).
  final List<TopicNotes> topicNotes;

  TopicNotes notesForLevel(int level) => topicNotes.firstWhere((n) => n.level == level);

  static const unitCount = 15;

  /// Every question of [level], in paper order (Q1, Q2, ...).
  List<Question> questionsForLevel(int level) =>
      questions.where((q) => q.level == level).toList();

  /// The questions of one stage (1-based) of [level]. Questions are dealt
  /// round-robin across the stages, so together the stages use every
  /// question in the level's paper exactly once. Spellable and matchable
  /// questions are dealt first, so every stage gets its share of Scramble
  /// and Matching rounds; the rest follow in paper order, which spreads the
  /// question types (direct, fill in the blank, puzzle, picture...).
  List<Question> stageQuestions(int level, int stage) {
    final paper = questionsForLevel(level);
    final all = [
      ...paper.where((q) => q.spellable),
      ...paper.where((q) => !q.spellable && q.matchable),
      ...paper.where((q) => !q.spellable && !q.matchable),
    ];
    final n = levelOf(level).stageCount;
    return [
      for (var i = 0; i < all.length; i++)
        if (i % n == stage - 1) all[i],
    ];
  }

  UnitNotes notesFor(int unit) => notes.firstWhere((n) => n.unit == unit);

  /// A quiz session of up to [count] questions from [pool], with each
  /// question's options shuffled so the answer letter can't be guessed.
  static List<Question> buildSession(
    List<Question> pool,
    int count, [
    Random? random,
  ]) {
    final rnd = random ?? Random();
    final picked = [...pool]..shuffle(rnd);
    return [
      for (final q in picked.take(count)) _shuffleOptions(q, rnd),
    ];
  }

  static Question _shuffleOptions(Question q, Random rnd) {
    final order = List.generate(q.options.length, (i) => i)..shuffle(rnd);
    return q.copyWith(
      options: [for (final i in order) q.options[i]],
      answer: order.indexOf(q.answer),
    );
  }

  /// [q] with its options shuffled (used when building a stage).
  static Question shuffled(Question q, [Random? random]) =>
      _shuffleOptions(q, random ?? Random());

  /// The sentence in the unit's notes that best supports [q]'s answer, used
  /// for the "From the notes" explanation and the Hint power card.
  String? supportingSentence(Question q) {
    final words = _keywords('${q.text} ${q.correctText}');
    final answerWords = _keywords(q.correctText);
    if (words.isEmpty) return null;
    String? best;
    var bestScore = 0.0;
    final paragraphs = [
      for (final u in levelOf(q.level).units)
        if (notes.any((n) => n.unit == u)) ...notesFor(u).paragraphs,
    ];
    for (final p in paragraphs) {
      for (final s in p.split(RegExp(r'(?<=[.!?])\s+(?=[A-Z“"‘])'))) {
        if (s.length < 25) continue;
        final sw = _keywords(s);
        var score = 0.0;
        for (final w in sw) {
          if (answerWords.contains(w)) {
            score += 2;
          } else if (words.contains(w)) {
            score += 1;
          }
        }
        score /= sqrt(sw.length + 4);
        if (score > bestScore) {
          bestScore = score;
          best = s;
        }
      }
    }
    if (best == null || bestScore < 1.2) return null;
    return best.length > 420 ? '${best.substring(0, 417)}…' : best;
  }

  /// Full-text search over the notes: (unit, section heading, excerpt).
  List<({int unit, String heading, String excerpt})> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.length < 2) return const [];
    final out = <({int unit, String heading, String excerpt})>[];
    for (final n in notes) {
      for (final s in n.sections) {
        for (final i in s.items) {
          final t = i.text;
          final at = t.toLowerCase().indexOf(q);
          if (at < 0) continue;
          final start = max(0, at - 60);
          final end = min(t.length, at + q.length + 80);
          out.add((
            unit: n.unit,
            heading: s.heading,
            excerpt:
                '${start > 0 ? '…' : ''}${t.substring(start, end)}${end < t.length ? '…' : ''}',
          ));
          break;
        }
      }
    }
    return out;
  }

  /// Full-text search over the slide notes: one hit per matching slide.
  List<({int level, int slide, String heading, String excerpt})> searchSlides(String query) {
    final q = query.trim().toLowerCase();
    if (q.length < 2) return const [];
    final out = <({int level, int slide, String heading, String excerpt})>[];
    for (final n in topicNotes) {
      for (var i = 0; i < n.slides.length; i++) {
        final slide = n.slides[i];
        for (final t in slide.plainText) {
          final at = t.toLowerCase().indexOf(q);
          if (at < 0) continue;
          final start = max(0, at - 60);
          final end = min(t.length, at + q.length + 80);
          out.add((
            level: n.level,
            slide: i,
            heading: NoteSlide.plain(slide.title ?? slide.kicker ?? ''),
            excerpt:
                '${start > 0 ? '…' : ''}${t.substring(start, end)}${end < t.length ? '…' : ''}',
          ));
          break;
        }
      }
    }
    return out;
  }

  static final _stop = {
    'the', 'and', 'that', 'this', 'with', 'from', 'which', 'what', 'were',
    'was', 'for', 'his', 'her', 'their', 'they', 'are', 'not', 'but', 'has',
    'have', 'had', 'been', 'into', 'its', 'who', 'whom', 'how', 'why', 'when',
    'according', 'notes', 'unit', 'based', 'did', 'does', 'also', 'than',
    'only', 'such', 'about', 'these', 'those', 'there', 'other', 'some',
    'would', 'could', 'should', 'being', 'between', 'during', 'after',
    'before', 'over', 'most', 'more', 'many', 'any', 'all', 'one', 'two',
    'following', 'statement', 'true', 'wrong', 'yes', 'section',
  };

  static Set<String> _keywords(String s) => {
    for (final m in RegExp(r"[\p{L}\p{N}ʾʿ'’-]+", unicode: true).allMatches(
      s.toLowerCase(),
    ))
      if (m[0]!.length > 2 && !_stop.contains(m[0])) m[0]!,
  };
}
