import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_motion.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';

/// Flat Material 3 collapsible card matching Comenly's borderless aesthetic
/// (avoiding ExpansionTile's hard top/bottom borders) with smooth size & chevron transitions.
class CollapsibleCard extends StatefulWidget {
  const CollapsibleCard({
    super.key,
    required this.title,
    required this.child,
    this.headerKey,
    this.subtitle,
    this.leadingIcon,
    this.trailing,
    this.initiallyExpanded = false,
    this.isExpanded,
    this.onChanged,
  });

  final Key? headerKey;
  final String title;
  final String? subtitle;
  final IconData? leadingIcon;
  final Widget? trailing;
  final Widget child;
  final bool initiallyExpanded;

  /// Optional controlled expansion state; when null, managed internally.
  final bool? isExpanded;
  final ValueChanged<bool>? onChanged;

  @override
  State<CollapsibleCard> createState() => _CollapsibleCardState();
}

class _CollapsibleCardState extends State<CollapsibleCard> {
  late bool _internalExpanded;

  @override
  void initState() {
    super.initState();
    _internalExpanded = widget.isExpanded ?? widget.initiallyExpanded;
  }

  bool get _expanded => widget.isExpanded ?? _internalExpanded;

  void _toggle() {
    final next = !_expanded;
    if (widget.isExpanded == null) {
      setState(() => _internalExpanded = next);
    }
    widget.onChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final expanded = _expanded;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            key: widget.headerKey,
            onTap: _toggle,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (widget.leadingIcon != null) ...[
                    Icon(
                      widget.leadingIcon,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              widget.title,
                              style: theme.textTheme.titleMedium,
                            ),
                            if (widget.trailing != null) widget.trailing!,
                          ],
                        ),
                        if (widget.subtitle != null &&
                            widget.subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            widget.subtitle!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0.0,
                    duration: AppMotion.of(context, AppMotion.medium),
                    curve: AppMotion.standard,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 22,
                      color: semantic.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ClipRect(
            child: AnimatedSize(
              duration: AppMotion.of(context, AppMotion.medium),
              reverseDuration: AppMotion.of(context, AppMotion.exit),
              curve: AppMotion.standard,
              alignment: Alignment.topCenter,
              child: expanded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Divider(
                          indent: AppSpacing.cardPadding,
                          endIndent: AppSpacing.cardPadding,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.cardPadding,
                            AppSpacing.lg,
                            AppSpacing.cardPadding,
                            AppSpacing.cardPadding,
                          ),
                          child: widget.child,
                        ),
                      ],
                    )
                  : const SizedBox(width: double.infinity, height: 0),
            ),
          ),
        ],
      ),
    );
  }
}
