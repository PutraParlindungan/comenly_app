import 'package:comenly/core/errors/app_exception.dart';
import 'package:comenly/core/utils/youtube_url_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('YoutubeUrlValidator', () {
    test('extracts 11-char videoId from valid YouTube URL formats', () {
      const expectedId = 'dQw4w9WgXcQ';

      final validUrls = [
        'https://www.youtube.com/watch?v=$expectedId',
        'https://youtube.com/watch?v=$expectedId&t=42s&list=PL12345',
        'http://m.youtube.com/watch?v=$expectedId',
        'https://music.youtube.com/watch?v=$expectedId&feature=share',
        'https://youtu.be/$expectedId',
        'https://youtu.be/$expectedId?si=abc123xyz',
        'https://www.youtube.com/shorts/$expectedId',
        'https://www.youtube.com/live/$expectedId?feature=share',
        'https://www.youtube.com/embed/$expectedId',
        'youtu.be/$expectedId',
        '  https://www.youtube.com/watch?v=$expectedId  ',
      ];

      for (final url in validUrls) {
        expect(
          YoutubeUrlValidator.extractVideoId(url),
          expectedId,
          reason: 'Failed to parse valid URL: $url',
        );
        expect(YoutubeUrlValidator.isValidUrl(url), isTrue);
      }
    });

    test('supports underscores and hyphens in videoId', () {
      expect(
        YoutubeUrlValidator.extractVideoId('https://youtu.be/aB_1-2cD_3E'),
        'aB_1-2cD_3E',
      );
    });

    test('rejects invalid, non-YouTube, spoofed, and dangerous URLs', () {
      final invalidUrls = [
        '',
        '   ',
        'not a url at all',
        'https://vimeo.com/123456789',
        'https://notyoutube.com/watch?v=dQw4w9WgXcQ',
        'https://youtube.com.evil.com/watch?v=dQw4w9WgXcQ',
        'https://evil-youtu.be/dQw4w9WgXcQ',
        'javascript:alert(1)//youtube.com/watch?v=dQw4w9WgXcQ',
        'file:///youtube.com/watch?v=dQw4w9WgXcQ',
        'ftp://youtube.com/watch?v=dQw4w9WgXcQ',
        'https://www.youtube.com/@somechannel',
        'https://www.youtube.com/playlist?list=PL1234567890',
        'https://www.youtube.com/watch?v=short123',
        'https://www.youtube.com/watch?v=toolong123456',
        'https://www.youtube.com/watch?v=bad!char#11',
        'https://youtu.be/dQw4w9WgXcQ/extra',
      ];

      for (final url in invalidUrls) {
        expect(
          YoutubeUrlValidator.isValidUrl(url),
          isFalse,
          reason: 'Should reject invalid URL: $url',
        );
        expect(
          () => YoutubeUrlValidator.extractVideoId(url),
          throwsA(isA<InvalidUrlException>()),
          reason: 'Should throw InvalidUrlException for: $url',
        );
      }
    });
  });
}
