import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../audio/audio_screen.dart';
import 'topic_notes_screen.dart';

/// "Notes" tab (NOTES PAGE): slide-poster study notes for the 9 topics
/// (one per game level).
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

enum _Filter { all, saved, unread }

class _NotesScreenState extends State<NotesScreen> {
  final _search = TextEditingController();
  String _query = '';
  _Filter _filter = _Filter.all;
  int? _expanded;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final content = AppScope.contentOf(context);
    final list = [
      for (final lv in levels)
        if (switch (_filter) {
              _Filter.all => true,
              _Filter.saved => s.bookmarks.contains(lv.number),
              _Filter.unread => !s.notesEverRead.contains(lv.number),
        })
          lv,
    ];
    final results = _query.length >= 2 ? content.searchSlides(_query) : null;
    final l = context.lang;

    return PatternBackground(
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: CreamCard(
                  color: const Color(0xFFF1E4CD),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Row(
                    children: [
                      CharacterAvatar(asset: s.character!.avatar, size: 60),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'OrienQuest',
                              style: TextStyle(
                                color: AppColors.goldDeep,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              trIn(l, 'Study Notes', 'Nota Pembelajaran', 'ملاحظات الدراسة'),
                              style: const TextStyle(
                                fontFamily: AppText.serif,
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          Text(
                            '${s.notesEverRead.length}/$levelCount',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                          ),
                          Text(trIn(l, 'read', 'dibaca', 'مقروءة'),
                              style: const TextStyle(color: AppColors.inkSoft, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v.trim()),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: trIn(l, 'Search topics or keywords…', 'Cari topik atau kata kunci…', 'ابحث عن موضوعات أو كلمات مفتاحية…'),
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.inkSoft),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: trIn(l, 'Clear search', 'Padam carian', 'مسح البحث'),
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(() {
                              _search.clear();
                              _query = '';
                            }),
                          ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                  ),
                ),
              ),
            ),
            if (results == null) ...[
              SliverToBoxAdapter(child: _filters()),
              if (list.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      trIn(l, 'No notes here yet. Tap the bookmark on a topic to save it.',
                          'Belum ada nota di sini. Ketik ikon penanda pada topik untuk menyimpannya.',
                          'لا توجد ملاحظات هنا بعد. اضغط على أيقونة الإشارة المرجعية في موضوع لحفظه.'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.inkSoft, fontSize: 15),
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                sliver: SliverList.builder(
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final lv = list[i];
                    return _TopicTile(
                      level: lv.number,
                      title: lv.title(l),
                      expanded: _expanded == lv.number,
                      onToggle: () => setState(
                        () => _expanded = _expanded == lv.number ? null : lv.number,
                      ),
                    );
                  },
                ),
              ),
            ] else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                sliver: results.isEmpty
                    ? SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Text(
                            trIn(l, 'No matches in the notes.', 'Tiada padanan dalam nota.', 'لا توجد نتائج في الملاحظات.'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.inkSoft, fontSize: 15),
                          ),
                        ),
                      )
                    : SliverList.builder(
                        itemCount: results.length,
                        itemBuilder: (context, i) {
                          final r = results[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: CreamCard(
                              padding: const EdgeInsets.all(14),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => TopicNotesScreen(
                                    level: r.level,
                                    initialSlide: r.slide,
                                  ),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_topicLabel(l, r.level).toUpperCase()} · ${r.heading}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      color: AppColors.goldDeep,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  HighlightText(text: r.excerpt, query: _query),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _filters() {
    final l = context.lang;
    Widget chip(String label, bool selected, VoidCallback onTap) => Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: AppColors.cocoaLight,
        backgroundColor: AppColors.creamLight,
        side: const BorderSide(color: AppColors.line),
        labelStyle: TextStyle(
          color: selected ? AppColors.goldLight : AppColors.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          chip(trIn(l, 'All', 'Semua', 'الكل'), _filter == _Filter.all, () => setState(() {
            _filter = _Filter.all;
          })),
          chip('★ ${trIn(l, 'Saved', 'Disimpan', 'المحفوظة')}', _filter == _Filter.saved,
              () => setState(() => _filter = _Filter.saved)),
          chip(trIn(l, 'Unread', 'Belum dibaca', 'غير المقروءة'), _filter == _Filter.unread,
              () => setState(() => _filter = _Filter.unread)),
        ],
      ),
    );
  }
}

class _TopicTile extends StatelessWidget {
  const _TopicTile({
    required this.level,
    required this.title,
    required this.expanded,
    required this.onToggle,
  });

  final int level;
  final String title;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final saved = s.bookmarks.contains(level);
    final read = s.notesEverRead.contains(level);
    final l = context.lang;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          gradient: expanded
              ? const LinearGradient(colors: [Color(0xFFFBF0D8), Color(0xFFF3DFB6)])
              : null,
          color: expanded ? null : AppColors.creamLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: expanded ? AppColors.gold : AppColors.line, width: expanded ? 1.5 : 1),
          boxShadow: [
            BoxShadow(
              color: (expanded ? AppColors.gold : AppColors.cocoa).withValues(alpha: expanded ? 0.3 : 0.07),
              blurRadius: expanded ? 14 : 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 8, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_topicLabel(l, level).toUpperCase()}: ${title.toUpperCase()}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          height: 1.3,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    if (read)
                      const Padding(
                        padding: EdgeInsetsDirectional.only(start: 4),
                        child: Icon(Icons.check_circle_rounded, color: AppColors.correct, size: 20),
                      ),
                    IconButton(
                      tooltip: Tx.bookmark(l, saved),
                      onPressed: () => s.toggleBookmark(level),
                      icon: Icon(
                        saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                        color: AppColors.goldDeep,
                      ),
                    ),
                    AnimatedRotation(
                      turns: expanded ? 0.25 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 220),
              crossFadeState: expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              firstChild: const SizedBox(width: double.infinity),
              secondChild: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: TactileButton(
                        label: trIn(l, 'Book', 'Buku', 'الكتاب'),
                        icon: Icons.menu_book_outlined,
                        style: TactileStyle.cream,
                        height: 46,
                        fontSize: 17,
                        radius: 24,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => TopicNotesScreen(level: level)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TactileButton(
                        label: trIn(l, 'Voice', 'Suara', 'الصوت'),
                        icon: Icons.mic_none_rounded,
                        style: TactileStyle.cream,
                        height: 46,
                        fontSize: 17,
                        radius: 24,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => AudioScreen(level: level)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Text with case-insensitive matches of [query] highlighted.
class HighlightText extends StatelessWidget {
  const HighlightText({
    super.key,
    required this.text,
    required this.query,
    this.style = const TextStyle(fontSize: 14.5, height: 1.4, color: AppColors.ink),
  });

  final String text;
  final String query;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) return Text(text, style: style);
    final lower = text.toLowerCase();
    final q = query.toLowerCase();
    final spans = <TextSpan>[];
    var at = 0;
    while (true) {
      final i = lower.indexOf(q, at);
      if (i < 0) {
        spans.add(TextSpan(text: text.substring(at)));
        break;
      }
      spans.add(TextSpan(text: text.substring(at, i)));
      spans.add(
        TextSpan(
          text: text.substring(i, i + q.length),
          style: const TextStyle(backgroundColor: Color(0xFFF7DE9C), fontWeight: FontWeight.w800),
        ),
      );
      at = i + q.length;
    }
    return Text.rich(TextSpan(children: spans), style: style);
  }
}

/// "Topic n" — the notes' name for a level.
String _topicLabel(AppLanguage l, int n) => trIn(l, 'Topic $n', 'Topik $n', 'الموضوع $n');
