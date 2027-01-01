import 'package:comenly/core/constants/app_motion.dart';
import 'package:comenly/data/local/history_database.dart';
import 'package:comenly/main.dart';
import 'package:comenly/presentation/providers/summarizer_provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'AppMotion.of returns Duration.zero when MediaQuery.disableAnimations is true',
    (tester) async {
      Duration? resolvedNormal;
      Duration? resolvedReduced;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: false),
          child: Builder(
            builder: (context) {
              resolvedNormal = AppMotion.of(context, AppMotion.medium);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) {
              resolvedReduced = AppMotion.of(context, AppMotion.medium);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(resolvedNormal, AppMotion.medium);
      expect(resolvedReduced, Duration.zero);
    },
  );

  testWidgets(
    'ResponsiveShell tab fade preserves Home state and excludes focus on hidden tabs',
    (tester) async {
      SharedPreferences.setMockInitialValues({'has_completed_onboarding': true});
      FlutterSecureStorage.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1100, 900);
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

      // Enter text on Home, switch to Riwayat, then switch back to Home.
      const draftUrl = 'https://youtu.be/dQw4w9WgXcQ';
      await tester.enterText(
        find.byKey(const Key('youtube_url_field')),
        draftUrl,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();

      // Hidden Home tab must be wrapped with ExcludeFocus(excluding: true).
      final homeExcludeFocus = tester.widgetList<ExcludeFocus>(
        find.ancestor(
          of: find.byKey(const Key('youtube_url_field'), skipOffstage: false),
          matching: find.byType(ExcludeFocus, skipOffstage: false),
        ),
      );
      expect(homeExcludeFocus.any((w) => w.excluding), isTrue);

      // Return to Home -> typed URL state is preserved cleanly.
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(
        find.byKey(const Key('youtube_url_field')),
      );
      expect(field.controller?.text, draftUrl);
    },
  );
}
