import 'package:material_ui/material_ui.dart';

/// Top-level shell destinations shared across mobile, tablet, and desktop layouts.
enum AppDestination {
  home(
    label: 'Beranda',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
  ),
  history(
    label: 'Riwayat',
    icon: Icons.history_outlined,
    selectedIcon: Icons.history_rounded,
  ),
  guide(
    label: 'Panduan',
    icon: Icons.menu_book_outlined,
    selectedIcon: Icons.menu_book_rounded,
  ),
  settings(
    label: 'Setelan',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings_rounded,
  );

  const AppDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
