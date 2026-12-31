import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_breakpoints.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../screens/guide_screen.dart';
import '../screens/history_screen.dart';
import '../screens/home_screen.dart';
import '../screens/settings_screen.dart';
import 'app_destination.dart';
import 'navigation_provider.dart';

/// Adapts top-level navigation across Mobile (<600), Tablet (600-900),
/// and Desktop (>900) while preserving page state during window resizes.
class ResponsiveShell extends ConsumerStatefulWidget {
  const ResponsiveShell({super.key});

  @override
  ConsumerState<ResponsiveShell> createState() => _ResponsiveShellState();
}

class _ResponsiveShellState extends ConsumerState<ResponsiveShell> {
  // Keeps the active screen subtree mounted when switching between shell layouts.
  final _contentKey = GlobalKey();

  static const _screens = [
    HomeScreen(),
    HistoryScreen(),
    GuideScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final destination = ref.watch(navigationProvider);
    final notifier = ref.read(navigationProvider.notifier);

    final pages = IndexedStack(
      key: _contentKey,
      index: destination.index,
      children: _screens,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        if (width < AppBreakpoints.mobileMaxWidth) {
          return _MobileShell(
            destination: destination,
            onSelect: notifier.select,
            child: pages,
          );
        }

        if (width <= AppBreakpoints.tabletMaxWidth) {
          return _TabletShell(
            destination: destination,
            onSelectIndex: notifier.selectIndex,
            child: pages,
          );
        }

        return _DesktopShell(
          destination: destination,
          onSelect: notifier.select,
          child: pages,
        );
      },
    );
  }
}

class _MobileShell extends StatelessWidget {
  const _MobileShell({
    required this.destination,
    required this.onSelect,
    required this.child,
  });

  final AppDestination destination;
  final ValueChanged<AppDestination> onSelect;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isHome = destination == AppDestination.home;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: isHome
            ? null
            : IconButton(
                tooltip: 'Kembali ke Beranda',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => onSelect(AppDestination.home),
              ),
        title: Text(isHome ? 'Comenly' : destination.label),
        actions: [
          for (final item in const [
            AppDestination.history,
            AppDestination.guide,
            AppDestination.settings,
          ])
            IconButton(
              tooltip: item.label,
              icon: Icon(
                destination == item ? item.selectedIcon : item.icon,
                color: destination == item
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
              onPressed: () => onSelect(item),
            ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: child,
        ),
      ),
    );
  }
}

class _TabletShell extends StatelessWidget {
  const _TabletShell({
    required this.destination,
    required this.onSelectIndex,
    required this.child,
  });

  final AppDestination destination;
  final ValueChanged<int> onSelectIndex;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              minWidth: AppBreakpoints.tabletRailWidth,
              selectedIndex: destination.index,
              onDestinationSelected: onSelectIndex,
              labelType: NavigationRailLabelType.all,
              leading: const Padding(
                padding: EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.sm),
                child: _BrandMark(),
              ),
              destinations: [
                for (final item in AppDestination.values)
                  NavigationRailDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selectedIcon),
                    label: Text(item.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: _CenteredContent(
                horizontalPadding: AppSpacing.sectionGap,
                verticalPadding: AppSpacing.sectionGap,
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DesktopShell extends StatelessWidget {
  const _DesktopShell({
    required this.destination,
    required this.onSelect,
    required this.child,
  });

  final AppDestination destination;
  final ValueChanged<AppDestination> onSelect;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surface;

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            Container(
              width: AppBreakpoints.desktopSidebarWidth,
              color: surface,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        _BrandMark(),
                        SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Comenly',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sectionGap),
                  for (final item in AppDestination.values) ...[
                    _SidebarNavItem(
                      destination: item,
                      isSelected: destination == item,
                      onTap: () => onSelect(item),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                ],
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: _CenteredContent(
                horizontalPadding: AppSpacing.desktopPadding,
                verticalPadding: AppSpacing.desktopPadding,
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  const _SidebarNavItem({
    required this.destination,
    required this.isSelected,
    required this.onTap,
  });

  final AppDestination destination;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = context.semanticColors;
    final activeBg = colorScheme.primary.withValues(
      alpha: Theme.of(context).brightness == Brightness.light ? 0.10 : 0.18,
    );

    return Material(
      color: isSelected ? activeBg : Colors.transparent,
      borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 10,
          ),
          child: Row(
            children: [
              Icon(
                isSelected ? destination.selectedIcon : destination.icon,
                size: 20,
                color: isSelected ? colorScheme.primary : semantic.textSecondary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  destination.label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: primary,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: const Text(
        'C',
        style: TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CenteredContent extends StatelessWidget {
  const _CenteredContent({
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.child,
  });

  final double horizontalPadding;
  final double verticalPadding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppBreakpoints.contentMaxWidth,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: verticalPadding,
          ),
          child: child,
        ),
      ),
    );
  }
}
