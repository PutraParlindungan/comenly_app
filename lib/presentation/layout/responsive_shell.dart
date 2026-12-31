import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_breakpoints.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../data/models/summary_result.dart';
import '../providers/app_settings_providers.dart';
import '../providers/summarizer_provider.dart';
import '../screens/guide_screen.dart';
import '../screens/history_screen.dart';
import '../screens/home_screen.dart';
import '../screens/result_screen.dart';
import '../screens/settings_screen.dart';
import '../widgets/comenly_logo.dart';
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
  bool _isSidebarCollapsed = false;

  static const _screens = [
    HomeScreen(),
    HistoryScreen(),
    GuideScreen(),
    SettingsScreen(),
  ];

  void _toggleSidebar() {
    setState(() => _isSidebarCollapsed = !_isSidebarCollapsed);
  }

  void _openSidebarResult(SummaryResult result) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(initialResult: result),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final destination = ref.watch(navigationProvider);
    final notifier = ref.read(navigationProvider.notifier);
    final onReload = ref.read(appReloadProvider);
    final recentItems =
        ref.watch(recentSummariesProvider).value?.take(3).toList() ?? const [];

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
            onSelectIndex: notifier.selectIndex,
            onReload: onReload,
            child: pages,
          );
        }

        if (width <= AppBreakpoints.tabletMaxWidth) {
          return _TabletShell(
            destination: destination,
            onSelectIndex: notifier.selectIndex,
            onReload: onReload,
            child: pages,
          );
        }

        return _DesktopShell(
          destination: destination,
          isCollapsed: _isSidebarCollapsed,
          onToggleCollapse: _toggleSidebar,
          onSelect: notifier.select,
          onReload: onReload,
          recentItems: recentItems,
          onOpenResult: _openSidebarResult,
          child: pages,
        );
      },
    );
  }
}

class _MobileShell extends StatelessWidget {
  const _MobileShell({
    required this.destination,
    required this.onSelectIndex,
    required this.onReload,
    required this.child,
  });

  final AppDestination destination;
  final ValueChanged<int> onSelectIndex;
  final VoidCallback onReload;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isHome = destination == AppDestination.home;
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = context.semanticColors;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.lg,
        title: Row(
          children: [
            const ComenlyLogo(size: 26),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                isHome ? 'Comenly' : destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('app_reload_button'),
            tooltip: 'Muat ulang aplikasi',
            icon: Icon(
              Icons.refresh_rounded,
              color: colorScheme.onSurfaceVariant,
            ),
            onPressed: onReload,
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: semantic.subtleDivider),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: child,
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: semantic.subtleDivider, width: 1),
          ),
        ),
        child: NavigationBar(
          key: const Key('mobile_bottom_nav'),
          selectedIndex: destination.index,
          onDestinationSelected: onSelectIndex,
          destinations: [
            for (final item in AppDestination.values)
              NavigationDestination(
                icon: Icon(item.icon),
                selectedIcon: Icon(item.selectedIcon),
                label: item.label,
              ),
          ],
        ),
      ),
    );
  }
}

class _TabletShell extends StatelessWidget {
  const _TabletShell({
    required this.destination,
    required this.onSelectIndex,
    required this.onReload,
    required this.child,
  });

  final AppDestination destination;
  final ValueChanged<int> onSelectIndex;
  final VoidCallback onReload;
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
                child: ComenlyLogo(size: 30),
              ),
              destinations: [
                for (final item in AppDestination.values)
                  NavigationRailDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selectedIcon),
                    label: Text(item.label),
                  ),
              ],
              trailing: Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: IconButton(
                      key: const Key('app_reload_button'),
                      tooltip: 'Muat ulang aplikasi',
                      onPressed: onReload,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ),
                ),
              ),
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
    required this.isCollapsed,
    required this.onToggleCollapse,
    required this.onSelect,
    required this.onReload,
    required this.recentItems,
    required this.onOpenResult,
    required this.child,
  });

  final AppDestination destination;
  final bool isCollapsed;
  final VoidCallback onToggleCollapse;
  final ValueChanged<AppDestination> onSelect;
  final VoidCallback onReload;
  final List<SummaryResult> recentItems;
  final ValueChanged<SummaryResult> onOpenResult;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surface;
    final semantic = context.semanticColors;

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            AnimatedContainer(
              key: const Key('desktop_sidebar'),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: isCollapsed
                  ? AppBreakpoints.tabletRailWidth
                  : AppBreakpoints.desktopSidebarWidth,
              color: surface,
              child: LayoutBuilder(
                builder: (context, sidebarConstraints) {
                  // Switch inner layout cleanly at midpoint so intermediate
                  // animation frames never trigger RenderFlex overflows.
                  final compact = sidebarConstraints.maxWidth < 130;

                  return Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? AppSpacing.sm : AppSpacing.md,
                      vertical: AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: compact
                          ? CrossAxisAlignment.center
                          : CrossAxisAlignment.start,
                      children: [
                        // Fixed header height prevents nav icons from jumping during collapse.
                        SizedBox(
                          height: 40,
                          child: compact
                              ? Center(
                                  child: _CollapsedBrandToggle(
                                    key: const Key('toggle_sidebar_button'),
                                    onTap: onToggleCollapse,
                                  ),
                                )
                              : Row(
                                  children: [
                                    const SizedBox(width: AppSpacing.xs),
                                    const ComenlyLogo(size: 30),
                                    const SizedBox(width: AppSpacing.sm),
                                    const Expanded(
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
                                    Tooltip(
                                      message: 'Tutup sidebar',
                                      child: Material(
                                        color: Colors.transparent,
                                        borderRadius: BorderRadius.circular(8),
                                        child: InkWell(
                                          key: const Key('toggle_sidebar_button'),
                                          onTap: onToggleCollapse,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: SizedBox(
                                            width: 30,
                                            height: 30,
                                            child: Icon(
                                              Icons.view_sidebar_outlined,
                                              size: 18,
                                              color: semantic.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                        const SizedBox(height: AppSpacing.sectionGap),
                        for (final item in AppDestination.values) ...[
                          if (compact)
                            _SidebarCompactItem(
                              tooltip: item.label,
                              icon: destination == item
                                  ? item.selectedIcon
                                  : item.icon,
                              isSelected: destination == item,
                              onTap: () => onSelect(item),
                            )
                          else
                            _SidebarNavItem(
                              destination: item,
                              isSelected: destination == item,
                              onTap: () => onSelect(item),
                            ),
                          const SizedBox(height: AppSpacing.xs),
                        ],
                        if (!compact && recentItems.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          const Divider(),
                          const SizedBox(height: AppSpacing.md),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                            child: Text(
                              'TERAKHIR',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Expanded(
                            child: ListView(
                              padding: EdgeInsets.zero,
                              children: [
                                for (final item in recentItems)
                                  _SidebarRecentItem(
                                    result: item,
                                    onTap: () => onOpenResult(item),
                                  ),
                              ],
                            ),
                          ),
                        ] else
                          const Spacer(),
                        const Divider(),
                        const SizedBox(height: AppSpacing.xs),
                        if (compact)
                          _SidebarCompactItem(
                            key: const Key('app_reload_button'),
                            tooltip: 'Muat ulang aplikasi',
                            icon: Icons.refresh_rounded,
                            isSelected: false,
                            onTap: onReload,
                          )
                        else
                          _SidebarActionItem(
                            key: const Key('app_reload_button'),
                            icon: Icons.refresh_rounded,
                            label: 'Muat ulang',
                            onTap: onReload,
                          ),
                      ],
                    ),
                  );
                },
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

class _SidebarRecentItem extends StatelessWidget {
  const _SidebarRecentItem({
    required this.result,
    required this.onTap,
  });

  final SummaryResult result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final dominant = result.sentiment.dominantLabel;
    final dotColor = switch (dominant) {
      'Positif' => semantic.positive,
      'Negatif' => semantic.negative,
      _ => semantic.neutral,
    };

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        key: Key('sidebar_recent_${result.videoMetadata.videoId}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 7,
          ),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  result.videoMetadata.title.isEmpty
                      ? 'Video YouTube'
                      : result.videoMetadata.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 12.5,
                    color: theme.colorScheme.onSurface,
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

class _SidebarCompactItem extends StatelessWidget {
  const _SidebarCompactItem({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = context.semanticColors;
    final activeBg = colorScheme.primary.withValues(
      alpha: Theme.of(context).brightness == Brightness.light ? 0.12 : 0.16,
    );

    return Tooltip(
      message: tooltip,
      child: Material(
        color: isSelected ? activeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
          child: SizedBox(
            width: 44,
            height: 40,
            child: Icon(
              icon,
              size: 20,
              color: isSelected ? colorScheme.primary : semantic.textSecondary,
            ),
          ),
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
      alpha: Theme.of(context).brightness == Brightness.light ? 0.12 : 0.16,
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

class _SidebarActionItem extends StatelessWidget {
  const _SidebarActionItem({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;

    return Tooltip(
      message: 'Muat ulang aplikasi',
      child: Material(
        color: Colors.transparent,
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
                Icon(icon, size: 20, color: semantic.textSecondary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: semantic.textSecondary,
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

/// Shows the Comenly 1B-2 brand mark when idle in the collapsed sidebar and
/// morphs into an expand panel icon on hover or keyboard focus (Gemini-style).
class _CollapsedBrandToggle extends StatefulWidget {
  const _CollapsedBrandToggle({
    super.key,
    required this.onTap,
  });

  final VoidCallback onTap;

  @override
  State<_CollapsedBrandToggle> createState() => _CollapsedBrandToggleState();
}

class _CollapsedBrandToggleState extends State<_CollapsedBrandToggle> {
  bool _isHovered = false;
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final showExpand = _isHovered || _isFocused;
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Tooltip(
      message: 'Buka sidebar',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: widget.onTap,
            onFocusChange: (focused) => setState(() => _isFocused = focused),
            borderRadius: BorderRadius.circular(8),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.88, end: 1.0).animate(animation),
                  child: child,
                ),
              ),
              child: showExpand
                  ? Container(
                      key: const ValueKey('collapsed_expand_icon'),
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: semantic.surfaceMuted,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.view_sidebar_outlined,
                        size: 18,
                        color: theme.colorScheme.onSurface,
                      ),
                    )
                  : const ComenlyLogo(
                      key: ValueKey('collapsed_brand_mark'),
                      size: 30,
                    ),
            ),
          ),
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
    return SizedBox.expand(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: verticalPadding,
        ),
        child: child,
      ),
    );
  }
}
