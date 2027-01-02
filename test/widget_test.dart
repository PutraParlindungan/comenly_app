import 'package:comenly/core/theme/theme_mode_provider.dart';
import 'package:comenly/data/local/history_database.dart';
import 'package:comenly/data/models/byok_config.dart';
import 'package:comenly/main.dart';
import 'package:comenly/presentation/providers/summarizer_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _pumpAppWithSize(
  WidgetTester tester,
  Size size, {
  Map<String, Object> initialPrefs = const {'has_completed_onboarding': true},
  Map<String, String> initialSecureValues = const {},
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  FlutterSecureStorage.setMockInitialValues(
    Map<String, String>.of(initialSecureValues),
  );
  final prefs = await SharedPreferences.getInstance();

  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        historyRepositoryProvider.overrideWithValue(InMemoryHistoryRepository()),
      ],
      child: const ComenlyApp(),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

void main() {
  group('Phase 1 — Responsive Shell & Theme', () {
    testWidgets('uses AppBar and bottom NavigationBar on mobile width (<600px)', (
      tester,
    ) async {
      await _pumpAppWithSize(tester, const Size(420, 800));

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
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
        expect(find.text('Rangkum komentar YouTube'), findsOneWidget);

        await tester.tap(find.text('Riwayat'));
        await tester.pumpAndSettle();
        expect(find.text('Belum ada riwayat rangkuman'), findsOneWidget);

        await tester.tap(find.text('Panduan'));
        await tester.pumpAndSettle();
        expect(find.text('Cara membuat API Key gratis'), findsOneWidget);

        await tester.tap(find.text('Setelan'));
        await tester.pumpAndSettle();
        expect(find.text('Koneksi & API'), findsOneWidget);
        expect(find.text('Tampilan'), findsOneWidget);
        expect(find.text('Platform & Data'), findsOneWidget);

        // Resize down to mobile and verify Setelan remains active.
        tester.view.physicalSize = const Size(420, 800);
        await tester.pumpAndSettle();
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.text('Koneksi & API'), findsOneWidget);
      },
    );

    testWidgets(
      'switches ThemeMode and persists selection in SharedPreferences',
      (tester) async {
        final prefs = await _pumpAppWithSize(tester, const Size(1100, 800));

        MaterialApp app() =>
            tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(app().themeMode, ThemeMode.system);

        await tester.tap(find.text('Setelan'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('settings_menu_appearance')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Light'));
        await tester.pumpAndSettle();
        expect(app().themeMode, ThemeMode.light);
        expect(prefs.getString('theme_mode'), 'light');

        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();
        expect(app().themeMode, ThemeMode.dark);
        expect(prefs.getString('theme_mode'), 'dark');

        // Navigate back to the Settings hub and confirm summary subtitle updated.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Koneksi & API'), findsOneWidget);

        // Verify dark theme keeps strictly neutral charcoal canvas with Sky Coastal accent.
        final darkTheme = app().darkTheme!;
        expect(darkTheme.scaffoldBackgroundColor, const Color(0xFF0F0F0F));
        expect(darkTheme.colorScheme.surface, const Color(0xFF181818));
        expect(darkTheme.colorScheme.primary, const Color(0xFF38BDF8));
      },
    );
  });

  group('Phase 2 — Onboarding, Soft Gate & Settings BYOK', () {
    testWidgets(
      'shows 3-slide Onboarding on first run and completes to Home when skipped',
      (tester) async {
        final prefs = await _pumpAppWithSize(
          tester,
          const Size(420, 800),
          initialPrefs: const {},
        );

        expect(
          find.text('Baca intinya saja,\nbukan ribuan komentar.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(
          find.text('Gratis & privat\npakai sistem BYOK.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(find.text('Atur API Key Sekarang'), findsOneWidget);
        expect(find.text('Lewati, Lihat Dulu'), findsOneWidget);

        await tester.tap(find.text('Lewati, Lihat Dulu'));
        await tester.pumpAndSettle();

        expect(prefs.getBool('has_completed_onboarding'), isTrue);
        expect(find.text('Rangkum komentar YouTube'), findsOneWidget);
      },
    );

    testWidgets(
      'Onboarding CTA "Atur API Key Sekarang" navigates directly to Settings',
      (tester) async {
        final prefs = await _pumpAppWithSize(
          tester,
          const Size(1100, 800),
          initialPrefs: const {},
        );

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Atur API Key Sekarang'));
        await tester.pumpAndSettle();

        expect(prefs.getBool('has_completed_onboarding'), isTrue);
        expect(find.text('Koneksi & API'), findsOneWidget);
      },
    );

    testWidgets(
      'Soft Gate shows ModalBottomSheet on mobile (<600px) and routes to Settings',
      (tester) async {
        await _pumpAppWithSize(tester, const Size(420, 800));

        await tester.tap(find.byKey(const Key('home_summarize_button')));
        await tester.pumpAndSettle();

        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.text('Perlu API Key dulu'), findsOneWidget);

        await tester.tap(find.text('Atur API Key Sekarang'));
        await tester.pumpAndSettle();

        expect(find.byType(BottomSheet), findsNothing);
        expect(find.text('Koneksi & API'), findsOneWidget);
      },
    );

    testWidgets(
      'Soft Gate shows Dialog on desktop (>=600px) and routes to Settings',
      (tester) async {
        await _pumpAppWithSize(tester, const Size(1100, 800));

        await tester.tap(find.byKey(const Key('home_summarize_button')));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);
        expect(find.text('Perlu API Key dulu'), findsOneWidget);

        await tester.tap(find.text('Atur API Key Sekarang'));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsNothing);
        expect(find.text('Koneksi & API'), findsOneWidget);
      },
    );

    testWidgets(
      'Settings saves BYOK keys via sub-page, omits Onboarding replay in Platform & Data, and persists across restart',
      (tester) async {
        final prefs = await _pumpAppWithSize(tester, const Size(1100, 800));

        await tester.tap(find.text('Setelan'));
        await tester.pumpAndSettle();

        // Open merged Connection & API sub-page and verify Direct mode segment is disabled.
        await tester.tap(find.byKey(const Key('settings_menu_connection_api')));
        await tester.pumpAndSettle();

        final directSegment = tester
            .widget<SegmentedButton<ConnectionMode>>(
              find.byType(SegmentedButton<ConnectionMode>),
            )
            .segments
            .last;
        expect(directSegment.enabled, isFalse);

        // Fill YouTube and AI keys, select Groq, and save.
        await tester.enterText(
          find.byKey(const Key('youtube_api_key_field')),
          'yt-secret-123',
        );
        await tester.tap(find.byKey(const Key('ai_provider_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Groq').last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('ai_api_key_field')),
          'gsk-secret-456',
        );
        final saveButton = find.byKey(const Key('save_byok_button'));
        await tester.ensureVisible(saveButton);
        await tester.pumpAndSettle();
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(find.text('BYOK aktif'), findsOneWidget);

        // Navigate back to Settings hub and verify Platform & Data omits Onboarding replay.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('BYOK aktif'), findsOneWidget);

        await tester.tap(find.byKey(const Key('settings_menu_platform_data')));
        await tester.pumpAndSettle();
        expect(find.text('Platform aktif: YouTube'), findsOneWidget);
        expect(find.byKey(const Key('replay_onboarding_tile')), findsNothing);
        expect(find.text('Buka ulang panduan awal'), findsNothing);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Setelan'), findsWidgets);

        // Simulate app restart with a fresh ProviderScope reading secure storage.
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              historyRepositoryProvider
                  .overrideWithValue(InMemoryHistoryRepository()),
            ],
            child: const ComenlyApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('BYOK aktif (Groq)'), findsOneWidget);
      },
    );
  });

  group('Settings Adaptive Sub-page Navigation (Desktop vs Mobile)', () {
    testWidgets(
      'keeps desktop sidebar visible inside Settings sub-pages and supports Back, re-tapping Setelan, and switching tabs',
      (tester) async {
        await _pumpAppWithSize(tester, const Size(1100, 800));

        await tester.tap(find.text('Setelan'));
        await tester.pumpAndSettle();

        // Open Koneksi & API inline: sidebar stays visible, BackButton returns to hub.
        await tester.tap(find.byKey(const Key('settings_menu_connection_api')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('desktop_sidebar')), findsOneWidget);
        expect(find.text('Mode Koneksi API'), findsOneWidget);
        expect(find.byType(BackButton), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('settings_menu_connection_api')), findsOneWidget);

        // Open Tampilan inline, then tap Setelan in sidebar to return to hub.
        await tester.tap(find.byKey(const Key('settings_menu_appearance')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('desktop_sidebar')), findsOneWidget);
        expect(find.text('Tema Aplikasi'), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('desktop_sidebar')),
            matching: find.text('Setelan'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('settings_menu_appearance')), findsOneWidget);

        // Open Platform & Data inline, then tap Beranda in sidebar to switch tab directly.
        await tester.tap(find.byKey(const Key('settings_menu_platform_data')));
        await tester.pumpAndSettle();
        expect(find.text('Platform aktif: YouTube'), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('desktop_sidebar')),
            matching: find.text('Beranda'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Rangkum komentar YouTube'), findsOneWidget);

        // Returning to Setelan lands cleanly back on the hub.
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('desktop_sidebar')),
            matching: find.text('Setelan'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('settings_menu_connection_api')), findsOneWidget);
      },
    );

    testWidgets(
      'hides mobile bottomNavigationBar inside Settings sub-pages and restores it on Back',
      (tester) async {
        await _pumpAppWithSize(tester, const Size(420, 800));

        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('mobile_bottom_nav')),
            matching: find.text('Setelan'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('mobile_bottom_nav')), findsOneWidget);

        await tester.tap(find.byKey(const Key('settings_menu_appearance')));
        await tester.pumpAndSettle();

        expect(find.text('Tema Aplikasi'), findsOneWidget);
        expect(find.byKey(const Key('mobile_bottom_nav')), findsNothing);
        expect(find.byType(BackButton), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('mobile_bottom_nav')), findsOneWidget);
        expect(find.byKey(const Key('settings_menu_appearance')), findsOneWidget);
      },
    );

    testWidgets(
      'hands off active Settings sub-page smoothly when resizing Desktop <-> Mobile',
      (tester) async {
        await _pumpAppWithSize(tester, const Size(1100, 800));

        await tester.tap(find.text('Setelan'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('settings_menu_appearance')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('desktop_sidebar')), findsOneWidget);
        expect(find.text('Tema Aplikasi'), findsOneWidget);
        expect(find.byType(AppBar), findsOneWidget);

        // Shrink window to mobile (< 600px): promotes to root route with single AppBar & no bottom bar.
        tester.view.physicalSize = const Size(420, 800);
        await tester.pumpAndSettle();

        expect(find.text('Tema Aplikasi'), findsOneWidget);
        expect(find.byKey(const Key('mobile_bottom_nav')), findsNothing);
        expect(find.byType(AppBar), findsOneWidget);

        // Widen window back to desktop (> 900px): hands back inline with desktop sidebar visible.
        tester.view.physicalSize = const Size(1100, 800);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('desktop_sidebar')), findsOneWidget);
        expect(find.text('Tema Aplikasi'), findsOneWidget);
        expect(find.byType(AppBar), findsOneWidget);
      },
    );
  });
}
