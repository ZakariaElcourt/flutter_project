import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

const workspaceRailBreakpoint = 768.0;
const workspaceExpandedRailBreakpoint = 1100.0;

typedef _Destination = ({IconData icon, IconData activeIcon, String label});

List<_Destination> _destinations(BuildContext context) {
  final l10n = context.l10n;
  return [
    (
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: l10n.navHome,
    ),
    (
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
      label: l10n.navModules,
    ),
    (
      icon: Icons.timer_outlined,
      activeIcon: Icons.timer_rounded,
      label: l10n.navSessions,
    ),
    (
      icon: Icons.bar_chart_outlined,
      activeIcon: Icons.bar_chart_rounded,
      label: l10n.navStatistics,
    ),
    (
      icon: Icons.auto_awesome_outlined,
      activeIcon: Icons.auto_awesome_rounded,
      label: l10n.navAi,
    ),
    (
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: l10n.navProfile,
    ),
  ];
}

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final largeLabels = MediaQuery.textScalerOf(context).scale(12) >= 14.5;
    final tight = MediaQuery.sizeOf(context).width < 480;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 1),
        child: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: onDestinationSelected,
          animationDuration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 170),
          labelBehavior:
              (largeLabels && tight) || MediaQuery.sizeOf(context).width < 350
              ? NavigationDestinationLabelBehavior.onlyShowSelected
              : NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            for (final item in _destinations(context))
              NavigationDestination(
                icon: Icon(item.icon),
                selectedIcon: Icon(item.activeIcon),
                label: item.label,
              ),
          ],
        ),
      ),
    );
  }
}

class WorkspaceNavigationRail extends StatelessWidget {
  const WorkspaceNavigationRail({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.extended,
    required this.assistant,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final bool extended;
  final Widget assistant;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ColoredBox(
      color: colors.surfaceContainerLow,
      child: SafeArea(
        left: false,
        right: false,
        child: NavigationRail(
          key: const ValueKey('workspace-navigation-rail'),
          backgroundColor: Colors.transparent,
          minWidth: 76,
          minExtendedWidth: 218,
          extended: extended,
          labelType: extended
              ? NavigationRailLabelType.none
              : NavigationRailLabelType.selected,
          groupAlignment: -1,
          scrollable: true,
          leading: _WorkspaceMark(extended: extended),
          trailing: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: assistant,
          ),
          trailingAtBottom: true,
          selectedIndex: currentIndex,
          onDestinationSelected: onDestinationSelected,
          destinations: [
            for (final item in _destinations(context))
              NavigationRailDestination(
                icon: Tooltip(message: item.label, child: Icon(item.icon)),
                selectedIcon: Icon(item.activeIcon),
                label: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: extended ? 146 : 68),
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WorkspaceMark extends StatelessWidget {
  const _WorkspaceMark({required this.extended});
  final bool extended;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      header: true,
      label: 'AI Learning Dashboard',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(6, 12, 6, 23),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 40,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.auto_stories_outlined,
                    color: colors.onPrimaryContainer,
                    size: 21,
                  ),
                ),
              ),
              if (extended) ...[
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AI Learning', style: theme.textTheme.titleSmall),
                    Text('Dashboard', style: theme.textTheme.bodySmall),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
