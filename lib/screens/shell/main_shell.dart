import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../state/app_scope.dart';
import '../../state/missions.dart';
import '../../theme/app_theme.dart';
import '../community/sharing_corner_screen.dart';
import '../missions/missions_screen.dart';
import '../notes/notes_screen.dart';
import '../play/game_map_screen.dart';
import '../play/play_home_screen.dart';
import '../profile/profile_screen.dart';

enum AppTab {
  home(('Home', 'Utama', 'الرئيسية'), Icons.home_rounded),
  notes(('Notes', 'Nota', 'الملاحظات'), Icons.grid_view_rounded),
  game(('Game', 'Permainan', 'اللعبة'), Icons.sports_esports_rounded),
  sharing(('Sharing', 'Kongsi', 'المشاركة'), Icons.forum_rounded),
  profile(('Profile', 'Profil', 'الملف'), Icons.person_rounded);

  const AppTab(this._label, this.icon);
  final (String, String, String) _label;
  final IconData icon;

  String label(AppLanguage l) => trIn(l, _label.$1, _label.$2, _label.$3);
}

/// The five-tab home of the app, with the Mission box floating above the
/// bottom bar.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  /// Switches tab from anywhere below the shell.
  static void goTo(BuildContext context, AppTab tab) =>
      context.findAncestorStateOfType<_MainShellState>()?._select(tab);

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  AppTab _tab = AppTab.home;

  void _select(AppTab t) {
    if (t == _tab) return;
    setState(() => _tab = t);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final claimable = claimableMissions(s);
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(
            index: _tab.index,
            children: [
              // The chapter map animates; pause it while another tab shows.
              TickerMode(
                enabled: _tab == AppTab.home,
                child: const PlayHomeScreen(),
              ),
              const NotesScreen(),
              // The map animates; pause it while another tab is showing.
              TickerMode(
                enabled: _tab == AppTab.game,
                child: const GameMapScreen(embedded: true),
              ),
              const SharingCornerScreen(),
              const ProfileScreen(),
            ],
          ),
          // The Game tab's level card fills the bottom, so the box steps
          // aside there.
          if (_tab != AppTab.game)
            PositionedDirectional(
              end: 14,
              bottom: _BottomBar.height + 24 + MediaQuery.paddingOf(context).bottom,
              child: MissionBox(claimable: claimable),
            ),
        ],
      ),
      bottomNavigationBar: _BottomBar(
        current: _tab,
        onSelect: _select,
        badges: const {},
      ),
    );
  }
}

/// A small floating "Mission" box. Tapping it opens the daily and weekly
/// missions in a pop-up card just above it.
class MissionBox extends StatelessWidget {
  const MissionBox({super.key, required this.claimable});
  final int claimable;

  @override
  Widget build(BuildContext context) {
    final l = context.lang;
    return Semantics(
      button: true,
      label: trIn(l, 'Missions', 'Misi', 'المهام'),
      child: GestureDetector(
        key: const ValueKey('mission-box'),
        onTap: () => showMissionsPopup(context),
        child: Badge(
          isLabelVisible: claimable > 0,
          label: Text('$claimable'),
          backgroundColor: AppColors.heart,
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF8A6A4E), Color(0xFF5A3A22)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.gold, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: (claimable > 0 ? AppColors.gold : Colors.black).withValues(alpha: 0.35),
                  blurRadius: claimable > 0 ? 16 : 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.flag_rounded, color: AppColors.goldLight, size: 24),
                Text(
                  trIn(l, 'Mission', 'Misi', 'المهام'),
                  maxLines: 1,
                  style: const TextStyle(color: AppColors.goldLight, fontSize: 10.5, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating bottom bar of frosted glass. The selected tab sits under a
/// "liquid glass" lens that glides (and stretches) to the tab you tap, or
/// follows your finger when you slide along the bar. Taps click and buzz.
class _BottomBar extends StatefulWidget {
  const _BottomBar({
    required this.current,
    required this.onSelect,
    required this.badges,
  });

  final AppTab current;
  final ValueChanged<AppTab> onSelect;
  final Map<AppTab, int> badges;

  /// Height of the bar itself, without its outer margin.
  static const height = 70.0;

  @override
  State<_BottomBar> createState() => _BottomBarState();
}

class _BottomBarState extends State<_BottomBar> with SingleTickerProviderStateMixin {
  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );

  /// Lens position, in tabs (0 = first tab), animated from [_from] to [_to].
  late double _from = widget.current.index.toDouble();
  late double _to = _from;

  /// Lens position while a finger slides along the bar.
  double? _drag;
  AppTab? _pressed;

  @override
  void didUpdateWidget(_BottomBar old) {
    super.didUpdateWidget(old);
    if (old.current != widget.current && _drag == null) {
      _glideTo(widget.current.index.toDouble());
    }
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  double get _lens {
    final d = _drag;
    if (d != null) return d;
    final t = Curves.easeOutBack.transform(_move.value);
    return _from + (_to - _from) * t;
  }

  void _glideTo(double target, {double? from}) {
    _from = from ?? _lens;
    _to = target;
    _move.forward(from: 0);
  }

  void _feedback() {
    HapticFeedback.selectionClick();
    if (AppScope.read(context).soundOn) SystemSound.play(SystemSoundType.click);
  }

  void _tap(AppTab t) {
    _feedback();
    if (t == widget.current) {
      // Already here: a little wobble of the lens.
      _glideTo(t.index.toDouble(), from: t.index + 0.12);
      return;
    }
    widget.onSelect(t);
  }

  int _indexAt(double x, double itemW) =>
      (x / itemW).floor().clamp(0, AppTab.values.length - 1);

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final n = AppTab.values.length;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, 10 + bottom),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(34),
          boxShadow: const [
            BoxShadow(color: Color(0x40000000), blurRadius: 22, offset: Offset(0, 10)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(34),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              height: _BottomBar.height,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF8A6A4E).withValues(alpha: 0.78),
                    const Color(0xFF5E422C).withValues(alpha: 0.86),
                  ],
                ),
                borderRadius: BorderRadius.circular(34),
                border: Border.all(color: Colors.white.withValues(alpha: 0.28), width: 1.2),
              ),
              child: LayoutBuilder(
                builder: (context, c) {
                  final itemW = c.maxWidth / n;
                  // Visual x of a pointer, counted from the first tab.
                  double fromStart(double dx) => rtl ? c.maxWidth - dx : dx;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (d) {
                      _move.stop();
                      setState(() => _drag = (fromStart(d.localPosition.dx) / itemW - 0.5).clamp(0.0, n - 1.0));
                    },
                    onHorizontalDragUpdate: (d) {
                      final before = (_drag ?? 0).round();
                      final next = (fromStart(d.localPosition.dx) / itemW - 0.5).clamp(0.0, n - 1.0);
                      setState(() => _drag = next);
                      if (next.round() != before) HapticFeedback.selectionClick();
                    },
                    onHorizontalDragEnd: (_) {
                      final pos = _drag ?? widget.current.index.toDouble();
                      final t = AppTab.values[pos.round().clamp(0, n - 1)];
                      setState(() => _drag = null);
                      _glideTo(t.index.toDouble(), from: pos);
                      _feedback();
                      if (t != widget.current) widget.onSelect(t);
                    },
                    onHorizontalDragCancel: () {
                      final pos = _drag;
                      setState(() => _drag = null);
                      _glideTo(widget.current.index.toDouble(), from: pos);
                    },
                    child: AnimatedBuilder(
                      animation: _move,
                      builder: (context, _) {
                        final lens = _lens;
                        // Stretch while gliding, like a drop of liquid.
                        final travel = _drag != null ? 0.0 : (_to - _from).abs().clamp(0.0, 2.0);
                        final wave = math.sin(_move.value.clamp(0.0, 1.0) * math.pi);
                        final stretch = _drag != null ? 1.12 : 1 + 0.32 * wave * (travel > 0 ? 1 : 0);
                        final squash = _drag != null ? 0.94 : 1 - 0.1 * wave * (travel > 0 ? 1 : 0);
                        final lensW = (itemW - 10) * stretch;
                        final lensH = (_BottomBar.height - 12) * squash;
                        final centre = (lens + 0.5) * itemW;
                        final left = rtl ? c.maxWidth - centre - lensW / 2 : centre - lensW / 2;
                        final active = _drag != null ? _indexAt((lens + 0.5) * itemW, itemW) : widget.current.index;
                        return Stack(
                          children: [
                            Positioned(
                              left: left,
                              top: (_BottomBar.height - lensH) / 2 - 1,
                              width: lensW,
                              height: lensH,
                              child: const _LiquidLens(),
                            ),
                            Row(
                              children: [
                                for (final t in AppTab.values)
                                  Expanded(
                                    child: _NavItem(
                                      tab: t,
                                      active: t.index == active,
                                      pressed: _pressed == t,
                                      badge: widget.badges[t] ?? 0,
                                      onDown: () => setState(() => _pressed = t),
                                      onCancel: () => setState(() => _pressed = null),
                                      onTap: () {
                                        setState(() => _pressed = null);
                                        _tap(t);
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The selected tab's lens: clear glass with a bright rim, a top gloss and
/// a soft golden glow.
class _LiquidLens extends StatelessWidget {
  const _LiquidLens();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.42),
                  Colors.white.withValues(alpha: 0.12),
                  const Color(0xFFF6E6C2).withValues(alpha: 0.28),
                ],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.3),
              boxShadow: [
                BoxShadow(color: AppColors.gold.withValues(alpha: 0.35), blurRadius: 16),
              ],
            ),
            child: Stack(
              children: [
                // Top gloss.
                Positioned(
                  left: 10,
                  right: 10,
                  top: 3,
                  height: 16,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.white.withValues(alpha: 0.55), Colors.white.withValues(alpha: 0)],
                      ),
                    ),
                  ),
                ),
                // Soft caustic light at the bottom edge.
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 3,
                  height: 6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: Colors.white.withValues(alpha: 0.22),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.active,
    required this.pressed,
    required this.badge,
    required this.onDown,
    required this.onCancel,
    required this.onTap,
  });

  final AppTab tab;
  final bool active;
  final bool pressed;
  final int badge;
  final VoidCallback onDown;
  final VoidCallback onCancel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? Colors.white : const Color(0xFFE3CDB2);
    return Semantics(
      selected: active,
      button: true,
      label: tab.label(context.lang),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => onDown(),
        onTapCancel: onCancel,
        onTap: onTap,
        child: AnimatedScale(
          scale: pressed ? 0.86 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: SizedBox(
            height: _BottomBar.height,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Badge(
                  isLabelVisible: badge > 0,
                  label: Text('$badge'),
                  backgroundColor: AppColors.heart,
                  child: AnimatedScale(
                    scale: active ? 1.2 : 1,
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.elasticOut,
                    child: AnimatedSlide(
                      offset: active ? const Offset(0, -0.08) : Offset.zero,
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      child: Icon(
                        tab.icon,
                        color: color,
                        size: 26,
                        shadows: active
                            ? const [Shadow(color: Color(0xAAFFE8B0), blurRadius: 14)]
                            : null,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: TextStyle(
                    color: color,
                    fontSize: active ? 12 : 11.5,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  ),
                  child: Text(
                    tab.label(context.lang),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
