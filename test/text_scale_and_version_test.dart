import 'package:comenly/data/local/history_database.dart';
import 'package:comenly/main.dart';
import 'package:comenly/presentation/providers/summarizer_provider.dart';
import 'package:comenly/presentation/screens/settings_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _pumpApp(
  WidgetTester tester, {
  required Size size,
  Map<String, Object> initialPrefs = const {'has_completed_onboarding': true},
  String version = '1.0.0',
  String buildNumber = '1',
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  FlutterSecureStorage.setMockInitialValues({});
  PackageInfo.setMockInitialValues(
    appName: 'Comenly',
    packageName: 'com.example.comenly',
    version: version,
    buildNumber: buildNumber,
    buildSignature: '',
  );
  final prefs = await SharedPreferences.getInstance();

  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ComenlyAppRoot(
      prefs: prefs,
      extraOverrides: [
        historyRepositoryProvider
            .overrideWithValue(InMemoryHistoryRepository()),
      ],
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

void main() {
  testWidgets(
    'adjusts text scale in Settings, persists to SharedPreferences, and shows dynamic version from PackageInfo',
    (tester) async {
      final prefs = await _pumpApp(
        tester,
        size: const Size(1100, 900),
        version: '2.3.4',
        buildNumber: '12',
      );

      await tester.tap(find.text('Setelan'));
      await tester.pumpAndSettle();

      final settingsScrollable = find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first;

      final appearanceHeader = find.byKey(
        const Key('appearance_collapsible_header'),
      );
      await tester.scrollUntilVisible(
        appearanceHeader,
        200,
        scrollable: settingsScrollable,
      );
      await tester.ensureVisible(appearanceHeader);
      await tester.pumpAndSettle();
      await tester.tap(appearanceHeader);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('text_scale_increase_button')),
        200,
        scrollable: settingsScrollable,
      );
      await tester.ensureVisible(
        find.byKey(const Key('text_scale_increase_button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('100%'), findsOneWidget);

      await tester.tap(find.byKey(const Key('text_scale_increase_button')));
      await tester.pumpAndSettle();
      expect(find.text('105%'), findsOneWidget);
      expect(prefs.getDouble('text_scale_factor'), closeTo(1.05, 0.001));

      await tester.tap(find.byKey(const Key('text_scale_reset_button')));
      await tester.pumpAndSettle();
      expect(find.text('100%'), findsOneWidget);
      expect(prefs.getDouble('text_scale_factor'), closeTo(1.0, 0.001));

      // Verify dynamic version card at bottom of Settings.
      await tester.scrollUntilVisible(
        find.byKey(const Key('app_version_text')),
        250,
        scrollable: settingsScrollable,
      );
      expect(find.text('Versi 2.3.4 (Build 12)'), findsOneWidget);
    },
  );

  testWidgets(
    'supports desktop keyboard zoom shortcuts Ctrl + =, Ctrl + -, and Ctrl + 0 with safe clamping',
    (tester) async {
      final prefs = await _pumpApp(
        tester,
        size: const Size(1100, 900),
        initialPrefs: const {
          'has_completed_onboarding': true,
          'text_scale_factor': 1.25,
        },
      );

      // Ctrl + = zooms in 1.25 -> 1.30, and another Ctrl + = stays clamped at 1.30.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(prefs.getDouble('text_scale_factor'), closeTo(1.30, 0.001));

      // Ctrl + - zooms out 1.30 -> 1.25.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.minus);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(prefs.getDouble('text_scale_factor'), closeTo(1.25, 0.001));

      // Ctrl + 0 resets back to 1.00.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(prefs.getDouble('text_scale_factor'), closeTo(1.0, 0.001));
    },
  );

  testWidgets(
    'renders all primary screens at 130% text scale on narrow 360px mobile without overflow',
    (tester) async {
      await _pumpApp(
        tester,
        size: const Size(360, 800),
        initialPrefs: const {
          'has_completed_onboarding': true,
          'text_scale_factor': 1.30,
        },
      );
      expect(tester.takeException(), isNull);

      for (final label in const ['Riwayat', 'Panduan', 'Setelan', 'Beranda']) {
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('mobile_bottom_nav')),
            matching: find.text(label),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    },
  );
}
