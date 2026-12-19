import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../audio/audio_screen.dart';
import '../play/quiz_launcher.dart';
import 'note_reader_screen.dart';

/// A topic's study notes as a deck of slide posters ("Book" on the Notes
/// page). Swipe or use the arrows; the last slide is a recap that leads to
/// the topic's game level.
class TopicNotesScreen extends StatefulWidget {
  const TopicNotesScreen({super.key, required this.level, this.initialSlide = 0});

  /// The level (topic) whose deck is shown, 1–9.
  final int level;
  final int initialSlide;

  @override
  State<TopicNotesScreen> createState() => _TopicNotesScreenState();
}

class _TopicNotesScreenState extends State<TopicNotesScreen> {
  late final PageController _pages = PageController(initialPage: widget.initialSlide);
  late int _index = widget.initialSlide;
  bool _marked = false;

  Level get _level => levelOf(widget.level);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _onPage(int i, int count) {
    setState(() => _index = i);
    // Reaching the recap counts as reading the topic.
    if (!_marked && i == count - 1) {
      _marked = true;
      AppScope.read(context).markNoteRead(widget.level);
    }
  }

  void _go(int delta) => _pages.animateToPage(
    _index + delta,
    duration: const Duration(milliseconds: 320),
    curve: Curves.easeOutCubic,
  );

  void _fullNotes() {
    final units = _level.units;
    if (units.length == 1) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => NoteReaderScreen(unit: units.single)),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.creamLight,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Text(
                  context.trNow('Full lecture notes', 'Nota kuliah penuh', 'ملاحظات المحاضرة الكاملة'),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              for (final u in units)
                ListTile(
                  leading: const Icon(Icons.description_outlined, color: AppColors.goldDeep),
                  title: Text(Tx.unit(context.langNow, u), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(unitTopic(u, context.langNow)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(sheet).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => NoteReaderScreen(unit: u)),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = context.lang;
    final slides = AppScope.contentOf(context).notesForLevel(widget.level).slides;
    final saved = s.bookmarks.contains(widget.level);
    return Scaffold(
      body: PatternBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: Tx.back(l),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${Tx.level(l, widget.level)} · ${_level.unitsLabel(l)}'.toUpperCase(),
                            style: const TextStyle(
                              color: AppColors.goldDeep,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              letterSpacing: 0.6,
                            ),
                          ),
                          Text(
                            _level.title(l),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: trIn(l, 'Listen', 'Dengar', 'استمع'),
                      icon: const Icon(Icons.headphones_rounded),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => AudioScreen(level: widget.level)),
                      ),
                    ),
                    IconButton(
                      tooltip: trIn(l, 'Full lecture notes', 'Nota kuliah penuh', 'ملاحظات المحاضرة الكاملة'),
                      icon: const Icon(Icons.article_outlined),
                      onPressed: _fullNotes,
                    ),
                    IconButton(
                      tooltip: Tx.bookmark(l, saved),
                      icon: Icon(
                        saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                        color: AppColors.goldDeep,
                      ),
                      onPressed: () => s.toggleBookmark(widget.level),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: slides.length,
                  onPageChanged: (i) => _onPage(i, slides.length),
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: SlidePoster(
                      level: _level,
                      slide: slides[i],
                      index: i,
                      count: slides.length,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: trIn(l, 'Previous slide', 'Slaid sebelum', 'الشريحة السابقة'),
                      onPressed: _index > 0 ? () => _go(-1) : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: _index == slides.length - 1
                          ? Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: TactileButton(
                                key: const ValueKey('play-topic-level'),
                                label: s.isUnlocked(widget.level)
                                    ? trIn(l, 'Play Topic ${widget.level}', 'Main Topik ${widget.level}', 'العب الموضوع ${widget.level}')
                                    : trIn(l, 'Topic ${widget.level} locked', 'Topik ${widget.level} berkunci', 'الموضوع ${widget.level} مقفل'),
                                icon: s.isUnlocked(widget.level)
                                    ? Icons.play_arrow_rounded
                                    : Icons.lock_rounded,
                                height: 46,
                                fontSize: 16,
                                onPressed: s.isUnlocked(widget.level)
                                    ? () => startStage(context, widget.level)
                                    : null,
                              ),
                            )
                          : _Dots(count: slides.length, index: _index),
                    ),
                    IconButton.filledTonal(
                      tooltip: trIn(l, 'Next slide', 'Slaid seterusnya', 'الشريحة التالية'),
                      onPressed: _index < slides.length - 1 ? () => _go(1) : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: i == index ? 20 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: i == index ? AppColors.goldDeep : AppColors.line,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
    ],
  );
}

/// One slide poster: a parchment card with the topic chip, a kicker, a serif
/// title and the slide's content laid out by type.
class SlidePoster extends StatelessWidget {
  const SlidePoster({
    super.key,
    required this.level,
    required this.slide,
    required this.index,
    required this.count,
  });

  final Level level;
  final NoteSlide slide;
  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l = context.lang;
    final cover = slide.type == 'cover';
    return Container(
      decoration: BoxDecoration(
        gradient: cover
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF6B4226), Color(0xFF3E2210)],
              )
            : const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFCF6EA), Color(0xFFF5E8D0)],
              ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: cover ? const Color(0x66E9C987) : AppColors.line, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.cocoa.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: cover ? AppColors.gold : AppColors.cocoaLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${Tx.level(l, level.number)} · ${level.unitsLabel(l)}',
                    style: TextStyle(
                      color: cover ? AppColors.ink : AppColors.goldLight,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${index + 1} / $count',
                  style: TextStyle(
                    color: cover ? AppColors.goldLight : AppColors.inkSoft,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: switch (slide.type) {
                'cover' => _cover(l),
                'people' => _people(),
                'versus' => _versus(l),
                'recap' => _recap(l),
                _ => _points(),
              },
            ),
          ),
        ],
      ),
    );
  }

  static const _body = TextStyle(fontSize: 15.5, height: 1.45, color: AppColors.ink);

  Widget _kicker(String text, {bool light = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(
        color: light ? AppColors.gold : AppColors.goldDeep,
        fontWeight: FontWeight.w800,
        fontSize: 12.5,
        letterSpacing: 1.1,
      ),
    ),
  );

  Widget _title(String text, {bool light = false, double size = 25}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: MarkupText(
      text,
      style: TextStyle(
        fontFamily: AppText.serif,
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.15,
        color: light ? AppColors.goldLight : AppColors.ink,
      ),
    ),
  );

  Widget _cover(AppLanguage l) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 10),
      Center(child: Image.asset('assets/images/logo.png', height: 78)),
      const SizedBox(height: 16),
      _kicker(Tx.level(l, level.number), light: true),
      _title(level.title(l), light: true, size: 29),
      if (slide.summary != null)
        MarkupText(
          slide.summary!,
          style: TextStyle(fontSize: 16, height: 1.45, color: AppColors.goldLight.withValues(alpha: 0.92)),
        ),
      const SizedBox(height: 18),
      _kicker(trIn(l, 'In this topic', 'Dalam topik ini', 'في هذا الموضوع'), light: true),
      for (final item in slide.items)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.explore_rounded, size: 18, color: AppColors.gold),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MarkupText(
                  item,
                  style: const TextStyle(fontSize: 15.5, height: 1.35, color: AppColors.goldLight),
                ),
              ),
            ],
          ),
        ),
      const SizedBox(height: 22),
      Text(
        trIn(l, 'Swipe to begin  →', 'Leret untuk mula  →', 'اسحب للبدء  ←'),
        style: TextStyle(color: AppColors.gold.withValues(alpha: 0.9), fontWeight: FontWeight.w700),
      ),
    ],
  );

  Widget _points() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (slide.kicker != null) _kicker(slide.kicker!),
      if (slide.title != null) _title(slide.title!),
      for (final p in slide.items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8, right: 10),
                width: 7,
                height: 7,
                decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
              ),
              Expanded(child: MarkupText(p, style: _body)),
            ],
          ),
        ),
      if (slide.noteLabel != null) _noteBox(),
    ],
  );

  Widget _noteBox() => Container(
    margin: const EdgeInsets.only(top: 6),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFF3E1BB),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.gold.withValues(alpha: 0.6)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.lightbulb_rounded, size: 18, color: AppColors.goldDeep),
            const SizedBox(width: 6),
            Expanded(
              child: MarkupText(
                slide.noteLabel!,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: AppColors.ink),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        MarkupText(slide.noteText ?? '', style: _body.copyWith(fontSize: 14.5)),
      ],
    ),
  );

  Widget _people() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (slide.kicker != null) _kicker(slide.kicker!),
      if (slide.title != null) _title(slide.title!),
      for (final (name, desc) in slide.pairs)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.cocoaLight,
                child: Text(
                  NoteSlide.plain(name).characters.first,
                  style: const TextStyle(color: AppColors.goldLight, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarkupText(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: AppColors.ink),
                    ),
                    const SizedBox(height: 2),
                    MarkupText(desc, style: _body.copyWith(fontSize: 14.5)),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
  );

  Widget _versus(AppLanguage l) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (slide.kicker != null) _kicker(slide.kicker!),
      if (slide.title != null) _title(slide.title!),
      for (final (claim, response) in slide.pairs)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
            color: Colors.white.withValues(alpha: 0.6),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: AppColors.wrongLight,
                padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
                child: _labelled(trIn(l, 'Claim', 'Dakwaan', 'الادعاء'), claim, AppColors.wrong),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
                child: _labelled(trIn(l, 'Response', 'Jawapan', 'الرد'), response, AppColors.correct),
              ),
            ],
          ),
        ),
      if (slide.noteLabel != null) _noteBox(),
    ],
  );

  Widget _labelled(String label, String text, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label.toUpperCase(),
        style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 11.5, letterSpacing: 0.8),
      ),
      const SizedBox(height: 2),
      MarkupText(text, style: _body.copyWith(fontSize: 14.5)),
    ],
  );

  Widget _recap(AppLanguage l) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _kicker(trIn(l, 'Recap', 'Rumusan', 'الخلاصة')),
      _title(slide.title ?? trIn(l, 'Quick Recap', 'Rumusan Ringkas', 'خلاصة سريعة')),
      for (final (q, a) in slide.pairs)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 3),
                child: Icon(Icons.check_circle_rounded, size: 17, color: AppColors.correct),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      ...markupSpans(q),
                      const TextSpan(text: '  →  ', style: TextStyle(color: AppColors.goldDeep)),
                      ...markupSpans(a, base: const TextStyle(fontWeight: FontWeight.w800)),
                    ],
                  ),
                  style: _body.copyWith(fontSize: 14.5),
                ),
              ),
            ],
          ),
        ),
      if (slide.keywords.isNotEmpty) ...[
        const SizedBox(height: 10),
        _kicker(trIn(l, 'Keywords', 'Kata Kunci', 'الكلمات المفتاحية')),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final k in slide.keywords)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.parchment,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.line),
                ),
                child: Text(k, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
          ],
        ),
      ],
      const SizedBox(height: 14),
      Text(
        trIn(l, '★ Ready? Play Topic ${level.number} in the Game tab.', '★ Sedia? Main Topik ${level.number} di tab Permainan.', '★ مستعد؟ العب الموضوع ${level.number} في تبويب اللعبة.'),
        style: const TextStyle(color: AppColors.goldDeep, fontWeight: FontWeight.w800),
      ),
    ],
  );
}

/// Text with the notes' inline markup: **bold**, *italic*, ***both***.
class MarkupText extends StatelessWidget {
  const MarkupText(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) =>
      Text.rich(TextSpan(children: markupSpans(text)), style: style);
}

final _markup = RegExp(r'\*\*\*(.+?)\*\*\*|\*\*(.+?)\*\*|\*(.+?)\*');

List<TextSpan> markupSpans(String text, {TextStyle? base}) {
  final spans = <TextSpan>[];
  var at = 0;
  for (final m in _markup.allMatches(text)) {
    if (m.start > at) spans.add(TextSpan(text: text.substring(at, m.start), style: base));
    final (content, style) = m[1] != null
        ? (m[1]!, const TextStyle(fontWeight: FontWeight.w800, fontStyle: FontStyle.italic))
        : m[2] != null
        ? (m[2]!, const TextStyle(fontWeight: FontWeight.w800))
        : (m[3]!, const TextStyle(fontStyle: FontStyle.italic));
    spans.add(TextSpan(text: content, style: base?.merge(style) ?? style));
    at = m.end;
  }
  if (at < text.length) spans.add(TextSpan(text: text.substring(at), style: base));
  return spans;
}
