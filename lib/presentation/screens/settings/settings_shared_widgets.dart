import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_breakpoints.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../layout/navigation_provider.dart';

/// Shared scaffold for Settings sub-pages.
/// When [onBack] is null (mobile root push), the AppBar uses Navigator's default
/// back button and Android predictive back; when [onBack] is provided (desktop /
/// tablet inline view), it invokes [onBack] while keeping the shell sidebar visible.
class SettingsSubPageScaffold extends StatelessWidget {
  const SettingsSubPageScaffold({
    super.key,
    required this.title,
    required this.children,
    this.onBack,
  });

  final String title;
  final List<Widget> children;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: onBack == null,
        leading: onBack != null ? BackButton(onPressed: onBack) : null,
        title: Text(title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: semantic.subtleDivider),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: AppSpacing.subPagePadding(context),
          children: children,
        ),
      ),
    );
  }
}

/// Hosts a Settings sub-page pushed on mobile (< 600px) and seamlessly hands it
/// back to the inline Settings pane if the window is widened to >= 600px.
class MobileSettingsSubPageHost extends ConsumerStatefulWidget {
  const MobileSettingsSubPageHost({
    super.key,
    required this.subPage,
    required this.child,
  });

  final SettingsSubPage subPage;
  final Widget child;

  @override
  ConsumerState<MobileSettingsSubPageHost> createState() =>
      _MobileSettingsSubPageHostState();
}

class _MobileSettingsSubPageHostState
    extends ConsumerState<MobileSettingsSubPageHost> {
  bool _didHandOff = false;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (!_didHandOff && width >= AppBreakpoints.mobileMaxWidth) {
      _didHandOff = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(settingsSubPageProvider.notifier).open(widget.subPage);
        Navigator.of(context).pop();
      });
    }
    return widget.child;
  }
}

/// Compact neutral pill displaying whether local BYOK credentials are ready.
class ConnectionStatusPill extends StatelessWidget {
  const ConnectionStatusPill({
    super.key,
    required this.isConfigured,
    required this.isLoading,
  });

  final bool isConfigured;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final dotColor = isLoading
        ? semantic.neutral
        : (isConfigured ? semantic.positive : semantic.warning);
    final label = isLoading
        ? 'Memuat...'
        : (isConfigured ? 'BYOK aktif' : 'Belum ada key');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: semantic.surfaceMuted,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
        ],
      ),
    );
  }
}
