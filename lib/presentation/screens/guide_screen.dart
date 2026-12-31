import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_links.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../data/models/summary_result.dart';
import '../layout/app_destination.dart';
import '../layout/navigation_provider.dart';
import '../widgets/collapsible_card.dart';
import '../widgets/sentiment_bar.dart';
import 'onboarding_screen.dart';

/// Complete in-app guide with clean collapsible cards (all collapsed initially
/// so users can scan every topic at a glance).
class GuideScreen extends ConsumerWidget {
  const GuideScreen({super.key});

  Future<void> _openExternalLink(BuildContext context, Uri url) async {
    try {
      final launched = await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Tidak dapat membuka browser untuk tautan panduan.'),
            ),
          );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Tidak dapat membuka browser untuk tautan panduan.'),
            ),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final apiKeyCard = CollapsibleCard(
      headerKey: const Key('guide_api_key_header'),
      leadingIcon: Icons.key_outlined,
      title: 'Cara membuat API Key gratis',
      subtitle: 'Langkah YouTube Data API v3, Gemini AI Studio & Groq.',
      initiallyExpanded: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _GuideStepBlock(
            number: '1',
            title: 'YouTube Data API v3 (Google Cloud)',
            steps: const [
              'Buka Google Cloud Console lalu buat project baru.',
              'Aktifkan layanan YouTube Data API v3.',
              'Masuk ke Credentials → Create Credentials → API Key, lalu salin.',
            ],
            linkLabel: 'Buka Google Cloud Console',
            onOpenLink: () =>
                _openExternalLink(context, AppLinks.youtubeApiGuide),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Divider(),
          ),
          _GuideStepBlock(
            number: '2',
            title: 'Gemini API Key (Google AI Studio)',
            steps: const [
              'Login ke Google AI Studio dengan akun Google.',
              'Klik Create API Key lalu salin ke halaman Setelan.',
              'Tips: Gunakan model bawaan Gemini 3.5 Flash-Lite agar proses paling cepat dan kuota harian lebih lega.',
            ],
            linkLabel: 'Buka Google AI Studio',
            onOpenLink: () =>
                _openExternalLink(context, AppLinks.geminiApiKey),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Divider(),
          ),
          _GuideStepBlock(
            number: '3',
            title: 'Groq API Key (Alternatif Cepat)',
            steps: const [
              'Login ke Groq Console dan pilih menu API Keys.',
              'Klik Create API Key lalu tempel di Setelan dengan provider Groq.',
              'Cocok sebagai cadangan cepat saat kuota gratis Gemini penuh.',
            ],
            linkLabel: 'Buka Groq Console',
            onOpenLink: () =>
                _openExternalLink(context, AppLinks.groqApiKey),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => ref
                  .read(navigationProvider.notifier)
                  .select(AppDestination.settings),
              child: const Text('Buka Setelan API Key'),
            ),
          ),
        ],
      ),
    );

    final sentimentGuideCard = CollapsibleCard(
      headerKey: const Key('guide_sentiment_header'),
      leadingIcon: Icons.insights_outlined,
      title: 'Arti Sentimen 2 Lapisan',
      subtitle: 'Beda Polaritas Utama (100%) dan Nuansa komentar.',
      initiallyExpanded: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Komentar netizen sering penuh candaan atau sindiran. Comenly memisahkan polaritas utama dan nuansa agar hasil baca tidak keliru:',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Lapisan 1 — Polaritas Utama (Total 100%)',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Mengukur proporsi dukungan, sikap netral, dan ketidakpuasan penonton secara keseluruhan.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          const SentimentBar(
            polarity: SentimentPolarity(
              positif: 60,
              netral: 25,
              negatif: 15,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Lapisan 2 — Nuansa Komentar (Independen)',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Menangkap gaya bicara penonton secara terpisah — persentasenya tidak harus berjumlah 100% karena satu komentar bisa sekaligus bercanda dan memberi saran.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final label in const [
                'Bercanda / Humor',
                'Sarkas / Sindiran',
                'Kritik & Saran',
                'Tanya / Info',
              ])
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: semantic.surfaceMuted,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );

    final privacyCard = CollapsibleCard(
      headerKey: const Key('guide_privacy_header'),
      leadingIcon: Icons.lock_outline_rounded,
      title: 'Privasi & Penyimpanan Lokal',
      subtitle: 'Enkripsi API Key, SQLite lokal & mode tanpa simpan server.',
      initiallyExpanded: false,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PrivacyBullet(
            text:
                'API Key disimpan terenkripsi hanya di perangkatmu (Android KeyStore / Windows Credential Manager).',
          ),
          SizedBox(height: AppSpacing.sm),
          _PrivacyBullet(
            text:
                'Riwayat rangkuman disimpan lokal di perangkat (SQLite) dan tidak diunggah ke server Comenly.',
          ),
          SizedBox(height: AppSpacing.sm),
          _PrivacyBullet(
            text:
                'Panggilan ke Gemini memakai mode tanpa penyimpanan riwayat di server (store: false) serta kunci dikirim lewat header HTTPS aman.',
          ),
          SizedBox(height: AppSpacing.sm),
          _PrivacyBullet(
            text:
                'Mode Langsung Pakai (server opsional tanpa setup key) disiapkan untuk versi mendatang.',
          ),
        ],
      ),
    );

    final replayCard = Card(
      child: ListTile(
        key: const Key('guide_replay_onboarding_button'),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.cardPadding,
          vertical: AppSpacing.sm,
        ),
        leading: const Icon(Icons.slideshow_outlined),
        title: const Text('Putar Ulang Onboarding'),
        subtitle: const Text('Lihat kembali 3 slide pengenalan awal Comenly.'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const OnboardingScreen(isReplay: true),
            ),
          );
        },
      ),
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.desktopPadding),
      children: [
        const SizedBox(height: AppSpacing.sm),
        Text('Panduan', style: theme.textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Ketuk bagian yang ingin dibaca untuk melihat panduan lengkap.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        apiKeyCard,
        const SizedBox(height: AppSpacing.md),
        sentimentGuideCard,
        const SizedBox(height: AppSpacing.md),
        privacyCard,
        const SizedBox(height: AppSpacing.md),
        replayCard,
      ],
    );
  }
}

class _GuideStepBlock extends StatelessWidget {
  const _GuideStepBlock({
    required this.number,
    required this.title,
    required this.steps,
    required this.linkLabel,
    required this.onOpenLink,
  });

  final String number;
  final String title;
  final List<String> steps;
  final String linkLabel;
  final VoidCallback onOpenLink;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: semantic.surfaceMuted,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                number,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(title, style: theme.textTheme.labelLarge),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final step in steps) ...[
          Padding(
            padding: const EdgeInsets.only(left: 32, bottom: 4),
            child: Text('• $step', style: theme.textTheme.bodyMedium),
          ),
        ],
        Padding(
          padding: const EdgeInsets.only(left: 22, top: 4),
          child: TextButton.icon(
            onPressed: onOpenLink,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
            icon: const Icon(Icons.open_in_new_rounded, size: 15),
            label: Text(linkLabel),
          ),
        ),
      ],
    );
  }
}

class _PrivacyBullet extends StatelessWidget {
  const _PrivacyBullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurfaceVariant,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(text, style: theme.textTheme.bodyMedium),
        ),
      ],
    );
  }
}
