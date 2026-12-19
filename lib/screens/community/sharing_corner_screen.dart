import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/content.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// "Sharing Corner" tab: learners share tips, summaries, reflections and
/// questions tagged by unit. Posts are stored on this device.
class SharingCornerScreen extends StatefulWidget {
  const SharingCornerScreen({super.key});

  @override
  State<SharingCornerScreen> createState() => _SharingCornerScreenState();
}

class _SharingCornerScreenState extends State<SharingCornerScreen> {
  int? _unit;
  bool _mine = false;
  PostKind? _kind;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final posts = s.posts
        .where((p) =>
            (_unit == null || p.unit == _unit) &&
            (!_mine || p.mine) &&
            (_kind == null || p.kind == _kind))
        .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 84),
        child: FloatingActionButton.extended(
          heroTag: 'new-post',
          backgroundColor: AppColors.cocoaLight,
          foregroundColor: AppColors.goldLight,
          onPressed: () => showNewPostSheet(context),
          icon: const Icon(Icons.edit_rounded),
          label: Text(context.tr('New Post', 'Hantaran Baharu', 'منشور جديد'),
              style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ),
      body: PatternBackground(
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: GlassPanel(
                    child: Row(
                      children: [
                        const Icon(Icons.forum_rounded, color: AppColors.goldLight, size: 44),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('Sharing Corner', 'Sudut Perkongsian', 'ركن المشاركة'),
                                style: const TextStyle(
                                  fontFamily: AppText.serif,
                                  color: AppColors.goldLight,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                context.tr('Share study tips, summaries and questions',
                                    'Kongsi tip belajar, ringkasan dan soalan', 'شارك نصائح الدراسة والملخصات والأسئلة'),
                                style: TextStyle(color: AppColors.goldLight.withValues(alpha: 0.9), fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _chip(context.tr('All', 'Semua', 'الكل'), _unit == null && !_mine && _kind == null, () => setState(() {
                        _unit = null;
                        _mine = false;
                        _kind = null;
                      })),
                      _chip(context.tr('My Posts', 'Hantaran Saya', 'منشوراتي'), _mine, () => setState(() => _mine = !_mine)),
                      for (final k in PostKind.values)
                        _chip(k.label(context.lang), _kind == k, () => setState(() => _kind = _kind == k ? null : k)),
                      for (var u = 1; u <= 15; u++)
                        _chip(Tx.unit(context.lang, u), _unit == u, () => setState(() => _unit = _unit == u ? null : u)),
                    ],
                  ),
                ),
              ),
              if (posts.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(36),
                    child: Text(
                      context.tr('No posts here yet. Be the first to share something!',
                          'Belum ada hantaran di sini. Jadilah yang pertama berkongsi!',
                          'لا توجد منشورات هنا بعد. كن أول من يشارك!'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.inkSoft, fontSize: 15),
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 170),
                sliver: SliverList.builder(
                  itemCount: posts.length,
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PostCard(post: posts[i]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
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
}

Color kindColor(PostKind k) => switch (k) {
  PostKind.tip => const Color(0xFF2F8A62),
  PostKind.summary => const Color(0xFF3B78B5),
  PostKind.reflection => const Color(0xFF8A5CC9),
  PostKind.question => const Color(0xFFC9782F),
};

class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.post, this.inDetail = false});
  final Post post;
  final bool inDetail;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final color = kindColor(post.kind);
    return CreamCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
      onTap: inDetail
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => PostDetailScreen(post: post)),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CharacterAvatar(asset: post.avatar, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.mine ? '${post.author} (${context.tr('you', 'anda', 'أنت')})' : post.author,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    Text(
                      Tx.timeAgo(context.lang, post.at, s.now),
                      style: const TextStyle(color: AppColors.inkSoft, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              if (post.mine)
                PopupMenuButton<String>(
                  tooltip: context.tr('Post options', 'Pilihan hantaran', 'خيارات المنشور'),
                  icon: const Icon(Icons.more_vert_rounded, color: AppColors.inkSoft),
                  onSelected: (_) async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (d) => AlertDialog(
                        backgroundColor: AppColors.creamLight,
                        title: Text(d.tr('Delete this post?', 'Padam hantaran ini?', 'حذف هذا المنشور؟')),
                        actions: [
                          TextButton(onPressed: () => Navigator.of(d).pop(false), child: Text(Tx.cancel(d.lang))),
                          TextButton(
                            onPressed: () => Navigator.of(d).pop(true),
                            child: Text(d.tr('Delete', 'Padam', 'حذف'), style: const TextStyle(color: AppColors.wrong)),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) {
                      s.deletePost(post);
                      if (inDetail && context.mounted) Navigator.of(context).pop();
                    }
                  },
                  itemBuilder: (m) => [
                    PopupMenuItem(value: 'delete', child: Text(m.tr('Delete', 'Padam', 'حذف'))),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              _Tag(text: post.kind.label(context.lang), color: color),
              _Tag(text: Tx.unit(context.lang, post.unit), color: AppColors.goldDeep),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: Text(
              post.text,
              maxLines: inDetail ? null : 6,
              overflow: inDetail ? null : TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, height: 1.45),
            ),
          ),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => s.toggleLike(post),
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                  child: Icon(
                    post.likedByMe ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined,
                    key: ValueKey(post.likedByMe),
                    color: post.likedByMe ? AppColors.goldDeep : AppColors.inkSoft,
                  ),
                ),
                label: Text(
                  '${post.likes}',
                  style: TextStyle(
                    color: post.likedByMe ? AppColors.goldDeep : AppColors.inkSoft,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: inDetail
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => PostDetailScreen(post: post)),
                      ),
                icon: const Icon(Icons.mode_comment_outlined, color: AppColors.inkSoft),
                label: Text(
                  '${post.comments.length}',
                  style: const TextStyle(color: AppColors.inkSoft, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withValues(alpha: 0.4)),
    ),
    child: Text(text, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800)),
  );
}

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({super.key, required this.post});
  final Post post;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _send() {
    final t = _comment.text.trim();
    if (t.isEmpty) return;
    AppScope.read(context).addComment(widget.post, t);
    _comment.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final post = widget.post;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        title: Text(context.tr('Discussion', 'Perbincangan', 'النقاش'), style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: PatternBackground(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  PostCard(post: post, inDetail: true),
                  const SizedBox(height: 14),
                  Text(
                    post.comments.isEmpty
                        ? context.tr('No comments yet', 'Belum ada komen', 'لا توجد تعليقات بعد')
                        : context.tr('Comments (${post.comments.length})', 'Komen (${post.comments.length})',
                            'التعليقات (${post.comments.length})'),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  for (final c in post.comments)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: CreamCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(c.author, style: const TextStyle(fontWeight: FontWeight.w800)),
                                const SizedBox(width: 8),
                                Text(
                                  Tx.timeAgo(context.lang, c.at, s.now),
                                  style: const TextStyle(color: AppColors.inkSoft, fontSize: 12),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(c.text, style: const TextStyle(height: 1.4)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _comment,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 300,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: context.tr('Write a comment…', 'Tulis komen…', 'اكتب تعليقًا…'),
                          counterText: '',
                        ),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: context.tr('Send comment', 'Hantar komen', 'إرسال التعليق'),
                      style: IconButton.styleFrom(backgroundColor: AppColors.cocoaLight),
                      onPressed: _send,
                      icon: const Icon(Icons.send_rounded, color: AppColors.goldLight),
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

Future<void> showNewPostSheet(BuildContext context, {int? unit}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.creamLight,
    showDragHandle: true,
    builder: (_) => _NewPostSheet(initialUnit: unit ?? levelOf(AppScope.read(context).currentLevel).units.first),
  );
}

class _NewPostSheet extends StatefulWidget {
  const _NewPostSheet({required this.initialUnit});
  final int initialUnit;

  @override
  State<_NewPostSheet> createState() => _NewPostSheetState();
}

class _NewPostSheetState extends State<_NewPostSheet> {
  late int _unit = widget.initialUnit;
  PostKind _kind = PostKind.tip;
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _text.text.trim().length >= 10;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr('Share with learners', 'Kongsi dengan pelajar lain', 'شارك مع المتعلمين'),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final k in PostKind.values)
                  ChoiceChip(
                    label: Text(k.label(context.lang)),
                    selected: _kind == k,
                    onSelected: (_) => setState(() => _kind = k),
                    showCheckmark: false,
                    selectedColor: kindColor(k),
                    labelStyle: TextStyle(
                      color: _kind == k ? Colors.white : AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _unit,
              decoration: InputDecoration(labelText: context.tr('Unit tag', 'Tag unit', 'وسم الوحدة')),
              items: [
                for (var u = 1; u <= 15; u++)
                  DropdownMenuItem(
                    value: u,
                    child: Text('${Tx.unit(context.lang, u)} · ${unitTopic(u, context.lang)}', overflow: TextOverflow.ellipsis),
                  ),
              ],
              isExpanded: true,
              onChanged: (v) => setState(() => _unit = v ?? _unit),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _text,
              minLines: 4,
              maxLines: 8,
              maxLength: 600,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: switch (_kind) {
                  PostKind.tip => context.tr('A study tip that helped you…', 'Tip belajar yang membantu anda…',
                      'نصيحة دراسية ساعدتك…'),
                  PostKind.summary => context.tr('Summarise a key idea in your own words…',
                      'Ringkaskan satu idea utama dengan kata-kata anda sendiri…', 'لخّص فكرة رئيسية بأسلوبك…'),
                  PostKind.reflection => context.tr('What did this unit make you think about?',
                      'Apakah yang unit ini buat anda fikirkan?', 'بماذا جعلتك هذه الوحدة تفكر؟'),
                  PostKind.question => context.tr('Ask other learners a question…', 'Tanya soalan kepada pelajar lain…',
                      'اطرح سؤالًا على المتعلمين الآخرين…'),
                },
              ),
            ),
            const SizedBox(height: 8),
            TactileButton(
              label: context.tr('Share Post', 'Kongsi Hantaran', 'نشر المنشور'),
              icon: Icons.send_rounded,
              onPressed: ready
                  ? () {
                      AppScope.read(context).addPost(
                        unit: _unit,
                        kind: _kind,
                        text: _text.text.trim(),
                      );
                      Navigator.of(context).pop();
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
