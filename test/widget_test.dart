import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_apps_rahman_pro_1/data/content_repository.dart';
import 'package:flutter_apps_rahman_pro_1/l10n/strings.dart';
import 'package:flutter_apps_rahman_pro_1/main.dart';
import 'package:flutter_apps_rahman_pro_1/services/narrator.dart';
import 'package:flutter_apps_rahman_pro_1/state/app_state.dart';
import 'package:flutter_apps_rahman_pro_1/widgets/common.dart';

void main() {
  late ContentRepository content;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    content = await ContentRepository.load();
  });

  Future<AppState> freshState() async {
    SharedPreferences.setMockInitialValues({});
    return AppState(await SharedPreferences.getInstance());
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('choosing Bahasa Melayu relabels the log-in screen', (tester) async {
    final s = await freshState();
    await tester.pumpWidget(OrienQuestApp(state: s, content: content, narrator: Narrator()));
    await settle(tester);
    expect(find.text('Welcome to OrienQuest'), findsOneWidget);

    await tester.tap(find.text(AppLanguage.ms.nativeName));
    await settle(tester);
    expect(s.language, AppLanguage.ms);
    expect(find.text('Selamat Datang ke OrienQuest'), findsOneWidget);

    await tester.tap(find.text(AppLanguage.ar.nativeName));
    await settle(tester);
    expect(find.text('مرحبًا بك في OrienQuest'), findsOneWidget);
  });

  testWidgets('home avatar shows the chosen character picture', (tester) async {
    final s = await freshState();
    s.signIn(name: 'Rahman', email: 'r@example.com');
    s.chooseCharacter(Character.layla);
    await tester.pumpWidget(OrienQuestApp(state: s, content: content, narrator: Narrator()));
    await settle(tester);
    final avatars = tester.widgetList<CharacterAvatar>(find.byType(CharacterAvatar));
    expect(avatars, isNotEmpty);
    expect(avatars.every((a) => a.asset == Character.layla.portrait), isTrue);
  });

  testWidgets('home has no separate practice games any more', (tester) async {
    final s = await freshState();
    s.signIn(name: 'Rahman', email: 'r@example.com');
    s.chooseCharacter(Character.tariq);
    await tester.pumpWidget(OrienQuestApp(state: s, content: content, narrator: Narrator()));
    await settle(tester);
    expect(find.text('Practice Games'), findsNothing);
    expect(find.text('Waktu Solat & Arah Qiblat'), findsNothing); // English by default
    expect(find.text('Prayer Times & Qibla'), findsOneWidget);
    await tester.drag(find.text('Prayer Times & Qibla'), const Offset(0, -500));
    await settle(tester);
    expect(find.text('LEVEL 1'), findsOneWidget);
  });

  testWidgets('five tabs, a Mission pop-up and slide-poster notes', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final s = await freshState();
    s.signIn(name: 'Rahman', email: 'r@example.com');
    s.chooseCharacter(Character.tariq);
    await tester.pumpWidget(OrienQuestApp(state: s, content: content, narrator: Narrator()));
    await settle(tester);

    for (final tab in ['Home', 'Notes', 'Game', 'Sharing', 'Profile']) {
      expect(find.text(tab), findsWidgets);
    }
    for (final p in ['Subuh', 'Zohor', 'Asar', 'Maghrib', 'Isyak']) {
      expect(find.text(p), findsOneWidget);
    }

    // Mission is a small box above the bottom bar that opens a pop-up.
    await tester.tap(find.byKey(const ValueKey('mission-box')));
    await settle(tester);
    expect(find.text('Daily'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);
    expect(find.text('Daily'), findsNothing);

    await tester.tap(find.text('Game').last);
    await settle(tester);
    expect(find.text('ORIENTALISM QUEST'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);

    await tester.tap(find.text('Notes').last);
    await settle(tester);
    expect(find.textContaining('TOPIC 1:'), findsOneWidget);
    await tester.tap(find.textContaining('TOPIC 1:'));
    await settle(tester);
    await tester.tap(find.text('Book').first);
    await settle(tester);
    expect(find.text('1 / ${content.notesForLevel(1).slides.length}'), findsOneWidget);
    await tester.tap(find.byTooltip('Next slide'));
    await settle(tester);
    expect(find.text('What is an Orientalist?'), findsOneWidget);
  });
}
