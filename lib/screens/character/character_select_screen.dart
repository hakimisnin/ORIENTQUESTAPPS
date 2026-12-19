import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// "Choose Your Character" (CHARACTER PAGE). Shown after first log-in and
/// from Profile to switch explorers.
class CharacterSelectScreen extends StatelessWidget {
  const CharacterSelectScreen({super.key, this.changing = false});

  /// Opened from Profile: pop back after choosing.
  final bool changing;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.cocoa,
      appBar: changing
          ? AppBar(
              backgroundColor: Colors.transparent,
              foregroundColor: AppColors.goldLight,
              elevation: 0,
            )
          : null,
      extendBodyBehindAppBar: true,
      body: PatternBackground(
        dark: true,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight - 42),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const _Wordmark(),
                    const SizedBox(height: 26),
                    Text(
                      context.tr('Choose Your Character', 'Pilih Watak Anda', 'اختر شخصيتك'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.goldLight,
                        fontSize: 29,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.tr('Select an explorer to begin your quest', 'Pilih seorang penjelajah untuk memulakan pengembaraan',
                          'اختر مستكشفًا لتبدأ رحلتك'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.goldLight.withValues(alpha: 0.85),
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 26),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final ch in Character.values) ...[
                          if (ch != Character.values.first)
                            const SizedBox(width: 12),
                          Expanded(
                            child: _CharacterCard(
                              character: ch,
                              selected: s.character == ch,
                              onSelect: () {
                                s.chooseCharacter(ch);
                                if (changing) {
                                  Navigator.of(context).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(context.trNow(
                                        '${ch.name} is ready for the quest!',
                                        '${ch.name} sedia untuk pengembaraan!',
                                        '${ch.name} مستعد للرحلة!',
                                      )),
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/images/logo.png', height: 62),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'OrienQuest',
                style: TextStyle(
                  fontFamily: AppText.serif,
                  color: AppColors.goldLight,
                  fontSize: 32,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                context.tr('Orientalism & History Quest', 'Pengembaraan Orientalisme & Sejarah', 'رحلة الاستشراق والتاريخ'),
                style: TextStyle(
                  color: AppColors.gold.withValues(alpha: 0.9),
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CharacterCard extends StatelessWidget {
  const _CharacterCard({
    required this.character,
    required this.selected,
    required this.onSelect,
  });

  final Character character;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: Colors.white.withValues(alpha: selected ? 0.20 : 0.10),
        border: Border.all(
          color: selected
              ? AppColors.gold
              : AppColors.goldLight.withValues(alpha: 0.3),
          width: selected ? 2 : 1,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.35),
                  blurRadius: 24,
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 0.78,
            child: Hero(
              tag: 'portrait-${character.name}',
              child: Image.asset(
                character.portrait,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
          ),
          Container(
            width: double.infinity,
            color: Colors.white.withValues(alpha: 0.08),
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 14),
            child: Column(
              children: [
                Text(
                  character.name,
                  style: const TextStyle(
                    color: AppColors.goldLight,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  character.title(context.lang).toUpperCase(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.goldLight.withValues(alpha: 0.85),
                    fontSize: 12,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final t in character.tags(context.lang))
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.goldLight.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          t,
                          style: const TextStyle(
                            color: AppColors.goldLight,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TactileButton(
                  label: selected
                      ? context.tr('Selected', 'Dipilih', 'تم الاختيار')
                      : context.tr('Select', 'Pilih', 'اختر'),
                  icon: selected ? Icons.check_rounded : null,
                  height: 44,
                  fontSize: 16,
                  radius: 22,
                  onPressed: onSelect,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
