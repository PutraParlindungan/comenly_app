import 'package:comenly/core/theme/theme_mode_provider.dart';
import 'package:comenly/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _pumpAppWithSize(
  WidgetTester tester,
  Size size, {
  Map<String, Object> initialPrefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  final prefs = await SharedPreferences.getInstance();

  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const ComenlyApp(),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

void main() {
  testWidgets('uses AppBar layout on mobile width (<600px)', (tester) async {
    await _pumpAppWithSize(tester, const Size(420, 800));

    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Comenly'), findsOneWidget);
  });

  testWidgets('uses NavigationRail layout on tablet width (600-900px)', (
    tester,
  ) async {
    await _pumpAppWithSize(tester, const Size(750, 900));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
  });

  testWidgets(
    'uses desktop sidebar (>900px), navigates destinations, and preserves active page on resize',
    (tester) async {
      await _pumpAppWithSize(tester, const Size(1100, 800));

      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Rangkum komentar\nYouTube'), findsOneWidget);

      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada riwayat rangkuman'), findsOneWidget);

      await tester.tap(find.text('Panduan'));
      await tester.pumpAndSettle();
      expect(find.text('Cara membuat API Key gratis'), findsOneWidget);

      await tester.tap(find.text('Setelan'));
      await tester.pumpAndSettle();
      expect(find.text('Tampilan'), findsOneWidget);

      // Resize down to mobile and verify Setelan remains active.
      tester.view.physicalSize = const Size(420, 800);
      await tester.pumpAndSettle();
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('Tampilan'), findsOneWidget);
    },
  );

  testWidgets('switches ThemeMode and persists selection in SharedPreferences', (
    tester,
  ) async {
    final prefs = await _pumpAppWithSize(tester, const Size(1100, 800));

    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.system);

    await tester.tap(find.text('Setelan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.light);
    expect(prefs.getString('theme_mode'), 'light');

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.dark);
    expect(prefs.getString('theme_mode'), 'dark');
  });
}
