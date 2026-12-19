/// Course content: the question bank (assets/data/questions.json, built
/// from the nine "QUESTION TOPIC" papers) and the 15 units of notes.
library;

import '../l10n/strings.dart';

class Question {
  const Question({
    required this.id,
    required this.unit,
    required this.type,
    required this.text,
    required this.options,
    required this.answer,
    this.level = 1,
    this.picture,
    this.image,
    this.note,
  });

  factory Question.fromJson(Map<String, dynamic> j) => Question(
    id: j['id'] as String,
    level: j['level'] as int? ?? 1,
    unit: j['unit'] as int,
    type: j['type'] as String,
    text: j['question'] as String,
    options: (j['options'] as List).cast<String>(),
    answer: j['answer'] as int,
    picture: j['picture'] as String?,
    image: j['image'] as String?,
    note: j['note'] as String?,
  );

  final String id;

  /// Game level (1–9) the question belongs to.
  final int level;

  /// First syllabus unit covered by the question's level.
  final int unit;

  /// Question category from the source papers: Direct Question, Fill in the
  /// Blank, Years, Name, Question Choices, Yes or No, True or Wrong, KBAT,
  /// Picture.
  final String type;
  final String text;
  final List<String> options;

  /// Index of the correct option in [options].
  final int answer;

  /// Caption of the picture a Picture question refers to.
  final String? picture;

  /// Bundled image for a Picture question (assets/images/pic_l*_q*.jpg).
  final String? image;

  /// Short verified answer given in the source paper, when it has one.
  final String? note;

  String get correctText => options[answer];

  static final _letter = RegExp(r'\p{L}', unicode: true);
  static final _wordsShape = RegExp(r"^\p{L}+(?:[ \-'’ʿʾ]\p{L}+){0,2}$", unicode: true);

  /// Short answers (up to three words, 3–14 letters) can be played as a
  /// Scramble: spelt from letter tiles.
  bool get spellable {
    if (image != null || !_wordsShape.hasMatch(correctText)) return false;
    if (!const {'Fill in the Blank', 'Name', 'Direct Question'}.contains(type)) return false;
    final n = _letter.allMatches(correctText).length;
    return n >= 3 && n <= 14;
  }

  /// Short question/answer pairs fit side by side on the Matching board.
  bool get matchable =>
      correctText.length <= 60 &&
      text.length <= 220 &&
      !text.contains('\n') &&
      image == null &&
      !const {'Question Choices', 'Yes or No', 'True or Wrong', 'Picture'}.contains(type);

  Question copyWith({List<String>? options, int? answer}) => Question(
    id: id,
    level: level,
    unit: unit,
    type: type,
    text: text,
    options: options ?? this.options,
    answer: answer ?? this.answer,
    picture: picture,
    image: image,
    note: note,
  );
}

enum NoteItemKind { text, arabic }

class NoteItem {
  const NoteItem(this.kind, this.text);
  final NoteItemKind kind;
  final String text;
}

class NoteSection {
  const NoteSection(this.heading, this.items);
  final String heading;
  final List<NoteItem> items;
}

class UnitNotes {
  const UnitNotes({
    required this.unit,
    required this.title,
    required this.sections,
  });

  factory UnitNotes.fromJson(Map<String, dynamic> j) => UnitNotes(
    unit: j['unit'] as int,
    title: j['title'] as String,
    sections: [
      for (final s in j['sections'] as List)
        NoteSection(s['heading'] as String, [
          for (final i in s['items'] as List)
            NoteItem(
              i['kind'] == 'arabic' ? NoteItemKind.arabic : NoteItemKind.text,
              i['text'] as String,
            ),
        ]),
    ],
  );

  final int unit;
  final String title;
  final List<NoteSection> sections;

  /// Plain text for narration and search.
  Iterable<String> get paragraphs sync* {
    for (final s in sections) {
      for (final i in s.items) {
        if (i.kind == NoteItemKind.text) yield i.text;
      }
    }
  }
}


/// One playable level. The nine levels follow the nine question papers;
/// some papers cover several syllabus units.
class Level {
  const Level(this.number, this.units, this.questionCount);

  final int number;
  final List<int> units;

  /// Questions in this level's paper (40, 50 or 60).
  final int questionCount;

  /// Stages per level. On screen a level is a "Topic" and its stages are
  /// "Level 1–4": every topic is a chain of four, which share out all the
  /// questions in the topic's paper (10–15 questions each).
  static const stagesPerLevel = 4;

  int get stageCount => stagesPerLevel;

  String unitsLabel(AppLanguage l) => units.length == 1
      ? Tx.unit(l, units.first)
      : trIn(l, 'Units ${units.first}–${units.last}', 'Unit ${units.first}–${units.last}',
          'الوحدات ${units.first}–${units.last}');

  String title(AppLanguage l) => switch (number) {
    3 => trIn(l, 'Criticism in the Abbasid Era & Modern Framework',
        'Kritikan Zaman Abbasiyah & Kerangka Moden', 'النقد في العصر العباسي والإطار الحديث'),
    4 => trIn(l, 'Collection & Codification of the Qurʾān', 'Pengumpulan & Pembukuan al-Quran',
        'جمع القرآن وتدوينه'),
    5 => trIn(l, 'Foreign Theological Influence in the Qurʾān',
        'Pengaruh Teologi Asing dalam al-Quran', 'التأثير اللاهوتي الأجنبي في القرآن'),
    9 => trIn(l, 'Criticism of Hadiths: Goldziher & Schacht',
        'Kritikan terhadap Hadis: Goldziher & Schacht', 'نقد الحديث: جولدتسيهر وشاخت'),
    _ => unitTopic(units.first, l),
  };

  String blurb(AppLanguage l) => switch (number) {
    3 => trIn(
        l,
        'Al-Kindī’s Risālah, Timothy I, Abū Qurrah, Abū Rāʾiṭa, Nonnus of Nisibis and the framework for modern criticism.',
        'Risālah al-Kindī, Timothy I, Abū Qurrah, Abū Rāʾiṭa, Nonnus dari Nisibis dan kerangka kritikan moden.',
        'رسالة الكندي، وطيماثاوس الأول، وأبو قرة، وأبو رائطة، ونونّوس النصيبيني، وإطار النقد الحديث.'),
    4 => trIn(
        l,
        'Abū Bakr’s collection, ʿUthmān’s codification, alleged missing verses and claims of corruption.',
        'Pengumpulan zaman Abū Bakr, pembukuan zaman ʿUthmān, dakwaan ayat hilang dan dakwaan penyelewengan.',
        'جمع أبي بكر، وتدوين عثمان، ودعاوى الآيات المفقودة، ودعاوى التحريف.'),
    5 => trIn(
        l,
        'Gemeindeprodukt, alleged informants and teachers, shared narratives and Qurʾān–Bible differences.',
        'Gemeindeprodukt, dakwaan pemberi maklumat dan guru, kisah yang serupa serta perbezaan al-Quran dan Bible.',
        'فكرة «نتاج الجماعة»، ودعاوى المخبرين والمعلمين، والقصص المتشابهة، والفروق بين القرآن والكتاب المقدس.'),
    9 => trIn(
        l,
        'Goldziher’s arguments, Schacht’s e-silentio and back-growth of isnad, and Muslim scholarly responses.',
        'Hujah Goldziher, hujah e-silentio dan “back-growth of isnad” Schacht, serta jawapan sarjana Muslim.',
        'حجج جولدتسيهر، وحجة السكوت ونظرية «النمو العكسي للإسناد» عند شاخت، وردود العلماء المسلمين.'),
    _ => unitBlurb(units.first, l),
  };
}

const levels = <Level>[
  Level(1, [1], 40),
  Level(2, [2], 40),
  Level(3, [3, 4, 5], 60),
  Level(4, [6, 7, 8], 60),
  Level(5, [9, 10], 50),
  Level(6, [11], 40),
  Level(7, [12], 40),
  Level(8, [13], 40),
  Level(9, [14, 15], 50),
];

const levelCount = 9;

Level levelOf(int number) => levels[number - 1];

/// The level whose paper covers syllabus [unit].
Level levelForUnit(int unit) => levels.firstWhere((l) => l.units.contains(unit));

/// Short topic name of a syllabus unit (1–15), used for notes and audio.
String unitTopic(int unit, AppLanguage l) {
  final t = _unitTopics[unit]!;
  return trIn(l, t.$1, t.$2, t.$3);
}

String unitBlurb(int unit, AppLanguage l) {
  final t = _unitBlurbs[unit]!;
  return trIn(l, t.$1, t.$2, t.$3);
}

const _unitTopics = <int, (String, String, String)>{
  1: ('Orientalism & Muslim’s Perspective', 'Orientalisme & Perspektif Muslim', 'الاستشراق ومنظور المسلمين'),
  2: ('Criticism on the Qurʾān: A Historical Overview', 'Kritikan terhadap al-Quran: Tinjauan Sejarah', 'نقد القرآن: لمحة تاريخية'),
  3: ('Criticism during the Abbasid’s Era (I)', 'Kritikan pada Zaman Abbasiyah (I)', 'النقد في العصر العباسي (I)'),
  4: ('Criticism during the Abbasid’s Era (II)', 'Kritikan pada Zaman Abbasiyah (II)', 'النقد في العصر العباسي (II)'),
  5: ('Abbasid’s Era: Analysis & Modern Framework', 'Zaman Abbasiyah: Analisis & Kerangka Moden', 'العصر العباسي: التحليل والإطار الحديث'),
  6: ('Collection & Codification (I)', 'Pengumpulan & Pembukuan (I)', 'الجمع والتدوين (I)'),
  7: ('Collection & Codification (II): Missing Verses', 'Pengumpulan & Pembukuan (II): Dakwaan Ayat Hilang', 'الجمع والتدوين (II): دعوى الآيات المفقودة'),
  8: ('Collection & Codification (III): Reduction & Corruption', 'Pengumpulan & Pembukuan (III): Pengurangan & Penyelewengan', 'الجمع والتدوين (III): النقص والتحريف'),
  9: ('Foreign Theological Influence (I)', 'Pengaruh Teologi Asing (I)', 'التأثير اللاهوتي الأجنبي (I)'),
  10: ('Foreign Theological Influence (II)', 'Pengaruh Teologi Asing (II)', 'التأثير اللاهوتي الأجنبي (II)'),
  11: ('Linguistic Obscurity in the Qurʾān', 'Kekaburan Bahasa dalam al-Quran', 'الغموض اللغوي في القرآن'),
  12: ('Crystallization & Wansbrough’s Theory', 'Pengkristalan al-Quran & Teori Wansbrough', 'تبلور القرآن ونظرية وانسبرو'),
  13: ('The Qurʾān as a Historical Source', 'Al-Quran sebagai Sumber Sejarah', 'القرآن بوصفه مصدرًا تاريخيًا'),
  14: ('Criticism of Hadiths (I): Goldziher', 'Kritikan terhadap Hadis (I): Goldziher', 'نقد الحديث (I): جولدتسيهر'),
  15: ('Criticism of Hadiths (II): Schacht', 'Kritikan terhadap Hadis (II): Schacht', 'نقد الحديث (II): شاخت'),
};

const _unitBlurbs = <int, (String, String, String)>{
  1: ('What “Orient” means, Edward Said’s critique and the factors behind orientalist research.',
      'Maksud “Orient”, kritikan Edward Said dan faktor di sebalik kajian orientalis.',
      'معنى «الشرق»، ونقد إدوارد سعيد، والعوامل الكامنة وراء البحث الاستشراقي.'),
  2: ('The Quraysh’s first criticisms and Umayyad-era works such as John of Damascus.',
      'Kritikan awal kaum Quraysh dan karya zaman Umayyah seperti John of Damascus.',
      'أول انتقادات قريش، ومؤلفات العصر الأموي مثل يوحنا الدمشقي.'),
  3: ('Al-Kindī’s Risālah and the debate between Timothy I and Caliph al-Mahdī.',
      'Risālah al-Kindī dan perdebatan antara Timothy I dengan Khalifah al-Mahdī.',
      'رسالة الكندي، والمناظرة بين طيماثاوس الأول والخليفة المهدي.'),
  4: ('Theodore Abū Qurrah, Abū Rāʾiṭa, Eulógio of Córdoba and Nikēta Byzantinou.',
      'Theodore Abū Qurrah, Abū Rāʾiṭa, Eulógio dari Córdoba dan Nikēta Byzantinou.',
      'ثيودور أبو قرة، وأبو رائطة، وإولوجيو القرطبي، ونيكيتاس البيزنطي.'),
  5: ('Nonnus of Nisibis, recurring themes and the framework for modern criticism.',
      'Nonnus dari Nisibis, tema yang berulang dan kerangka kritikan moden.',
      'نونّوس النصيبيني، والموضوعات المتكررة، وإطار النقد الحديث.'),
  6: ('How the Qurʾān was collected under Abū Bakr and codified under ʿUthmān.',
      'Bagaimana al-Quran dikumpulkan pada zaman Abū Bakr dan dibukukan pada zaman ʿUthmān.',
      'كيف جُمع القرآن في عهد أبي بكر ودُوّن في عهد عثمان.'),
  7: ('Claims of missing verses: al-Fātiḥah, al-Muʿawwizatayn, al-Ḥafd and al-Khalʿ.',
      'Dakwaan ayat hilang: al-Fātiḥah, al-Muʿawwizatayn, al-Ḥafd dan al-Khalʿ.',
      'دعاوى الآيات المفقودة: الفاتحة، والمعوذتان، وسورتا الحفد والخلع.'),
  8: ('The goat narration, reduction of words and claims of textual corruption.',
      'Riwayat kambing, pengurangan perkataan dan dakwaan penyelewengan teks.',
      'رواية الداجن، ونقص الكلمات، ودعاوى تحريف النص.'),
  9: ('The gemeindeprodukt idea and claims about Muḥammad’s informants.',
      'Idea gemeindeprodukt dan dakwaan tentang pemberi maklumat kepada Nabi Muḥammad.',
      'فكرة «نتاج الجماعة»، والدعاوى حول مخبري النبي محمد.'),
  10: ('Alleged Christian teachers, similar narratives and Qurʾān–Bible contradictions.',
      'Dakwaan guru Kristian, kisah yang serupa dan percanggahan al-Quran dengan Bible.',
      'دعاوى المعلمين النصارى، والقصص المتشابهة، والتعارض بين القرآن والكتاب المقدس.'),
  11: ('Mysterious letters, foreign vocabulary and hapax legomena such as al-Kawthar.',
      'Huruf muqattaʿah, perbendaharaan kata asing dan hapax legomena seperti al-Kawthar.',
      'الحروف المقطعة، والمفردات الأعجمية، والألفاظ الفريدة مثل «الكوثر».'),
  12: ('Wansbrough’s late-crystallization theory and Nevo’s supporting thesis.',
      'Teori pengkristalan lewat Wansbrough dan tesis sokongan Nevo.',
      'نظرية وانسبرو في التبلور المتأخر، وأطروحة نيفو الداعمة لها.'),
  13: ('Whether the Qurʾān can serve as a source for the Prophet’s biography.',
      'Sama ada al-Quran boleh menjadi sumber biografi Nabi.',
      'هل يصلح القرآن مصدرًا لسيرة النبي؟'),
  14: ('Goldziher’s arguments on hadith and the Muslim scholarly responses.',
      'Hujah Goldziher tentang hadis dan jawapan sarjana Muslim.',
      'حجج جولدتسيهر حول الحديث، وردود العلماء المسلمين.'),
  15: ('Schacht’s e-silentio argument and the “back growth of isnad” theory.',
      'Hujah e-silentio Schacht dan teori “back growth of isnad”.',
      'حجة السكوت عند شاخت، ونظرية «النمو العكسي للإسناد».'),
};

// ------------------------------------------------------------ slide notes ---

/// One slide of a topic's slide-poster notes. Text uses **bold**, *italic*
/// and ***bold italic*** markup.
class NoteSlide {
  const NoteSlide({
    required this.type,
    this.kicker,
    this.title,
    this.summary,
    this.items = const [],
    this.pairs = const [],
    this.keywords = const [],
    this.noteLabel,
    this.noteText,
  });

  factory NoteSlide.fromJson(Map<String, dynamic> j) {
    List<String> strings(String k) => [for (final s in (j[k] as List? ?? [])) s as String];
    List<(String, String)> pairs(String k) => [
      for (final p in (j[k] as List? ?? [])) ((p as List)[0] as String, p[1] as String),
    ];
    final type = j['type'] as String;
    final note = j['note'] as Map<String, dynamic>?;
    return NoteSlide(
      type: type,
      kicker: j['kicker'] as String?,
      title: j['title'] as String?,
      summary: j['summary'] as String?,
      items: type == 'cover' ? strings('inThisTopic') : strings('points'),
      pairs: switch (type) {
        'people' => pairs('people'),
        'versus' => pairs('rows'),
        'recap' => pairs('facts'),
        _ => const [],
      },
      keywords: strings('keywords'),
      noteLabel: note?['label'] as String?,
      noteText: note?['text'] as String?,
    );
  }

  /// cover, points, people, versus or recap.
  final String type;
  final String? kicker;
  final String? title;
  final String? summary;

  /// Bullet points, or the "in this topic" list on a cover.
  final List<String> items;

  /// Name–description (people), claim–response (versus) or
  /// question–answer (recap).
  final List<(String, String)> pairs;
  final List<String> keywords;
  final String? noteLabel;
  final String? noteText;

  /// Plain sentences for narration and search, markup removed.
  List<String> get plainText => [
    if (title != null) plain(title!),
    if (summary != null) plain(summary!),
    for (final i in items) plain(i),
    for (final (a, b) in pairs)
      type == 'versus' ? 'Claim: ${plain(a)}. Response: ${plain(b)}' : '${plain(a)}: ${plain(b)}',
    if (noteLabel != null) '${plain(noteLabel!)}: ${plain(noteText ?? '')}',
  ];

  static String plain(String s) => s.replaceAll('*', '');
}

class TopicNotes {
  const TopicNotes({required this.level, required this.slides});

  factory TopicNotes.fromJson(Map<String, dynamic> j) => TopicNotes(
    level: j['id'] as int,
    slides: [for (final s in j['slides'] as List) NoteSlide.fromJson(s as Map<String, dynamic>)],
  );

  /// The level (topic) this deck belongs to, 1–9.
  final int level;
  final List<NoteSlide> slides;

  /// The whole deck as plain sentences, for narration.
  List<String> get paragraphs => [for (final s in slides) ...s.plainText];
}
