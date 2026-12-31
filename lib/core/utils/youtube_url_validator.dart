import '../errors/app_exception.dart';

/// Validates YouTube video URLs against a strict host allowlist and extracts
/// the 11-character video ID before any external API request is made.
abstract final class YoutubeUrlValidator {
  static const Set<String> _allowedHosts = {
    'youtube.com',
    'www.youtube.com',
    'm.youtube.com',
    'music.youtube.com',
    'youtu.be',
    'www.youtu.be',
  };

  static const Set<String> _shortHosts = {
    'youtu.be',
    'www.youtu.be',
  };

  static const Set<String> _pathVideoPrefixes = {
    'shorts',
    'live',
    'embed',
  };

  static final RegExp _videoIdRegex = RegExp(r'^[a-zA-Z0-9_-]{11}$');
  static final RegExp _explicitSchemeRegex = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*:');

  static bool isValidUrl(String rawInput) => tryExtractVideoId(rawInput) != null;

  static String extractVideoId(String rawInput) {
    final videoId = tryExtractVideoId(rawInput);
    if (videoId == null) {
      throw const InvalidUrlException();
    }
    return videoId;
  }

  static String? tryExtractVideoId(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty || trimmed.contains(RegExp(r'\s'))) {
      return null;
    }

    // Add https:// only when the user omitted the scheme; reject non-HTTP schemes.
    final normalized = _explicitSchemeRegex.hasMatch(trimmed)
        ? trimmed
        : 'https://$trimmed';

    final uri = Uri.tryParse(normalized);
    if (uri == null) return null;

    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'https' && scheme != 'http') return null;

    final host = uri.host.toLowerCase();
    if (!_allowedHosts.contains(host)) return null;

    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    String? candidate;

    if (_shortHosts.contains(host)) {
      if (segments.length == 1) {
        candidate = segments.first;
      }
    } else if (segments.isNotEmpty && segments.first == 'watch') {
      candidate = uri.queryParameters['v'];
    } else if (segments.length >= 2 &&
        _pathVideoPrefixes.contains(segments.first)) {
      candidate = segments[1];
    }

    if (candidate == null || !_videoIdRegex.hasMatch(candidate)) {
      return null;
    }

    return candidate;
  }
}
