import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/app_settings.dart';
import '../state/app_state.dart';
import 'screens/agenda_screen.dart';
import 'screens/checklist_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/today_screen.dart';
import 'widgets/mini_briefing_card.dart';

/// Root shell: navigation chrome plus the four main screens.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = AppStrings.of(context);
    final settings = state.settings;

    // The mini window renders only the compact card.
    if (state.miniWindow.isMini) {
      return const MiniBriefingCard();
    }

    final destinations = <_Destination>[
      _Destination(
        icon: Icons.wb_sunny_outlined,
        selectedIcon: Icons.wb_sunny_rounded,
        label: s.navToday,
      ),
      _Destination(
        icon: Icons.event_note_outlined,
        selectedIcon: Icons.event_note_rounded,
        label: s.navAgenda,
      ),
      _Destination(
        icon: Icons.checklist_outlined,
        selectedIcon: Icons.checklist_rounded,
        label: s.navChecklist,
      ),
      _Destination(
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings_rounded,
        label: s.navSettings,
      ),
    ];

    final pages = <Widget>[
      const TodayScreen(),
      const AgendaScreen(),
      const ChecklistScreen(),
      const SettingsScreen(),
    ];

    // A wide window always uses the rail, regardless of the preference.
    final width = MediaQuery.sizeOf(context).width;
    final effective = width >= 840 && settings.navPosition != NavPosition.top
        ? NavPosition.left
        : settings.navPosition;

    return Scaffold(
      body: switch (effective) {
        NavPosition.left => Row(
          children: <Widget>[
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: _select,
              labelType: NavigationRailLabelType.all,
              leading: const SizedBox(height: 8),
              destinations: destinations
                  .map(
                    (d) => NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: Text(d.label),
                    ),
                  )
                  .toList(),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: _IndexedStack(index: _index, pages: pages),
            ),
          ],
        ),
        NavPosition.top => Column(
          children: <Widget>[
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Row(
                  children: <Widget>[
                    for (var i = 0; i < destinations.length; i++)
                      Expanded(
                        child: _TopTab(
                          destination: destinations[i],
                          selected: i == _index,
                          onTap: () => _select(i),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _IndexedStack(index: _index, pages: pages),
            ),
          ],
        ),
        NavPosition.bottom => _IndexedStack(index: _index, pages: pages),
      },
      bottomNavigationBar: effective == NavPosition.bottom
          ? NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _select,
              destinations: destinations
                  .map(
                    (d) => NavigationDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: d.label,
                    ),
                  )
                  .toList(),
            )
          : null,
    );
  }

  void _select(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }
}

class _Destination {
  const _Destination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// A compact tab used by the top navigation layout.
class _TopTab extends StatelessWidget {
  const _TopTab({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _Destination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Material(
        color: selected
            ? scheme.primaryContainer.withValues(alpha: 0.75)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  size: 22,
                  color: selected
                      ? scheme.onPrimaryContainer
                      : scheme.onSurfaceVariant,
                ),
                const SizedBox(height: 4),
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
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

/// Keeps every screen alive so scroll position and in-flight loads survive
/// tab switches.
class _IndexedStack extends StatelessWidget {
  const _IndexedStack({required this.index, required this.pages});

  final int index;
  final List<Widget> pages;

  @override
  Widget build(BuildContext context) {
    return IndexedStack(index: index, children: pages);
  }
}
