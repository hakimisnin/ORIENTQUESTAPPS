import 'package:material_ui/material_ui.dart';

import '../state/app_scope.dart';

/// Languages offered in Settings. English is the default.
enum AppLanguage {
  en('English', 'EN', TextDirection.ltr),
  ms('Bahasa Melayu', 'BM', TextDirection.ltr),
  ar('العربية', 'ع', TextDirection.rtl);

  const AppLanguage(this.nativeName, this.short, this.direction);

  /// The language's name written in that language.
  final String nativeName;
  final String short;
  final TextDirection direction;

  bool get isRtl => direction == TextDirection.rtl;
}

/// Picks the string for [lang]. Every user-facing string in the app goes
/// through this (or [L10nContext.tr]) so a language change updates it all.
String trIn(AppLanguage lang, String en, String ms, String ar) => switch (lang) {
  AppLanguage.en => en,
  AppLanguage.ms => ms,
  AppLanguage.ar => ar,
};

extension L10nContext on BuildContext {
  /// Current app language (rebuilds the caller when it changes).
  AppLanguage get lang => AppScope.of(this).language;

  /// Current app language without subscribing to changes (for callbacks).
  AppLanguage get langNow => AppScope.read(this).language;

  String tr(String en, String ms, String ar) => trIn(lang, en, ms, ar);

  /// Same as [tr] but safe inside callbacks (doesn't subscribe).
  String trNow(String en, String ms, String ar) => trIn(langNow, en, ms, ar);
}

/// Shared phrases used on several screens.
abstract final class Tx {
  static String unit(AppLanguage l, int u) => trIn(l, 'Unit $u', 'Unit $u', 'الوحدة $u');
  static String level(AppLanguage l, int n) => trIn(l, 'Level $n', 'Tahap $n', 'المستوى $n');
  static String stage(AppLanguage l, int n) => trIn(l, 'Stage $n', 'Peringkat $n', 'المرحلة $n');
  static String questions(AppLanguage l, int n) =>
      trIn(l, '$n questions', '$n soalan', '$n سؤالًا');
  static String completed(AppLanguage l, int pct) =>
      trIn(l, '$pct% Completed', '$pct% Selesai', 'اكتمل $pct%');
  static String streak(AppLanguage l, int n) =>
      trIn(l, '$n-day streak', 'Rentetan $n hari', 'سلسلة $n أيام');
  static String cancel(AppLanguage l) => trIn(l, 'Cancel', 'Batal', 'إلغاء');
  static String back(AppLanguage l) => trIn(l, 'Back', 'Kembali', 'رجوع');
  static String bookmark(AppLanguage l, bool saved) => saved
      ? trIn(l, 'Remove bookmark', 'Buang penanda', 'إزالة الإشارة المرجعية')
      : trIn(l, 'Bookmark', 'Tanda', 'إضافة إشارة مرجعية');

  /// Display name of a question category from the question papers.
  static String questionType(AppLanguage l, String type) => switch (type) {
    'Direct Question' => trIn(l, 'Direct Question', 'Soalan Langsung', 'سؤال مباشر'),
    'Fill in the Blank' => trIn(l, 'Fill in the Blank', 'Isi Tempat Kosong', 'املأ الفراغ'),
    'Years' => trIn(l, 'Years', 'Tahun', 'السنوات'),
    'Name' => trIn(l, 'Name', 'Nama', 'الأسماء'),
    'Question Choices' => trIn(l, 'Puzzle (i–iv)', 'Teka-teki (i–iv)', 'لغز (i–iv)'),
    'Yes or No' => trIn(l, 'Yes or No', 'Ya atau Tidak', 'نعم أو لا'),
    'True or Wrong' => trIn(l, 'True or Wrong', 'Betul atau Salah', 'صواب أو خطأ'),
    'KBAT' => trIn(l, 'KBAT (Higher-Order)', 'KBAT', 'مهارات التفكير العليا'),
    'Picture' => trIn(l, 'Picture', 'Gambar', 'صورة'),
    _ => type,
  };

  static String powerCard(AppLanguage l, String id) => switch (id) {
    'fiftyFifty' => '50:50',
    'extraTime' => trIn(l, '+10s Time', '+10s Masa', '+10 ثوانٍ'),
    _ => trIn(l, 'Hint', 'Petunjuk', 'تلميح'),
  };

  static String rank(AppLanguage l, String rank) => switch (rank) {
    'Orientalist Sage' => trIn(l, 'Orientalist Sage', 'Bijak Pandai Orientalis', 'حكيم الاستشراق'),
    'Master Scholar' => trIn(l, 'Master Scholar', 'Sarjana Ulung', 'عالم متمكّن'),
    'Scholar' => trIn(l, 'Scholar', 'Sarjana', 'باحث'),
    'Explorer' => trIn(l, 'Explorer', 'Penjelajah', 'مستكشف'),
    _ => trIn(l, 'Novice', 'Pemula', 'مبتدئ'),
  };

  static String timeAgo(AppLanguage l, DateTime t, DateTime now) {
    final d = now.difference(t);
    if (d.inMinutes < 1) return trIn(l, 'just now', 'baru sahaja', 'الآن');
    if (d.inMinutes < 60) {
      return trIn(l, '${d.inMinutes}m ago', '${d.inMinutes} min lalu', 'قبل ${d.inMinutes} د');
    }
    if (d.inHours < 24) {
      return trIn(l, '${d.inHours}h ago', '${d.inHours} jam lalu', 'قبل ${d.inHours} س');
    }
    if (d.inDays < 7) {
      return trIn(l, '${d.inDays}d ago', '${d.inDays} hari lalu', 'قبل ${d.inDays} يوم');
    }
    return '${t.day}/${t.month}/${t.year}';
  }

  static List<String> months(AppLanguage l) => switch (l) {
    AppLanguage.en => const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
    AppLanguage.ms => const ['Jan', 'Feb', 'Mac', 'Apr', 'Mei', 'Jun', 'Jul', 'Ogo', 'Sep', 'Okt', 'Nov', 'Dis'],
    AppLanguage.ar => const ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'],
  };

  /// Monday-first one-letter day labels.
  static List<String> weekdayLetters(AppLanguage l) => switch (l) {
    AppLanguage.en => const ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
    AppLanguage.ms => const ['I', 'S', 'R', 'K', 'J', 'S', 'A'],
    AppLanguage.ar => const ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'],
  };
}
