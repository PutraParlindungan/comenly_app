import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens an HTTPS guide link in the system browser with consistent user feedback.
Future<void> openExternalLink(BuildContext context, Uri url) async {
  try {
    final launched = await launchUrl(
      url,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      _showLinkError(context);
    }
  } catch (_) {
    if (context.mounted) {
      _showLinkError(context);
    }
  }
}

void _showLinkError(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        content: Text('Tidak dapat membuka browser untuk tautan panduan.'),
      ),
    );
}
