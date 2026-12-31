import 'package:comenly/data/models/comment_item.dart';
import 'package:comenly/domain/services/comment_preprocessor.dart';
import 'package:flutter_test/flutter_test.dart';

CommentItem _comment(String id, String text, {int likes = 0}) {
  return CommentItem(
    id: id,
    text: text,
    authorName: 'User $id',
    likeCount: likes,
  );
}

void main() {
  const preprocessor = CommentPreprocessor();

  group('CommentPreprocessor', () {
    test('removes empty, whitespace-only, zero-width, and emoji-only noise', () {
      final result = preprocessor.process([
        _comment('1', ''),
        _comment('2', '   \n\t  '),
        _comment('3', '\u200B\uFEFF'),
        _comment('4', '🔥🔥🔥!!!'),
        _comment('5', '..'),
        _comment('6', 'Mantap banget penjelasannya!'),
        _comment('7', 'Gas'),
      ]);

      expect(result.comments.map((c) => c.id), ['6', '7']);
      expect(result.removedEmptyCount, 5);
      expect(result.filteredSpamCount, 5);
    });

    test('filters promotional spam, repeated batch URLs, and char-flood spam', () {
      final result = preprocessor.process([
        _comment('1', 'Info slot gacor maxwin hari ini bosku!'),
        _comment('2', 'Cek bio aku ya kak ada promo menarik'),
        _comment('3', 'Sub4sub yuk gan, pasti amanah'),
        _comment('4', 'Hubungi wa.me/628123456789 untuk daftar'),
        _comment('5', 'Kunjungi https://spam-promo.example/deal sekarang'),
        _comment('6', 'Buruan klik https://spam-promo.example/deal gratis'),
        _comment('7', 'aaaaaaaaaaaaaaaaaaaa'),
        _comment('8', 'Audio videonya jernih, tapi teksnya agak kecil.'),
        _comment('9', 'Referensi dokumentasi: https://flutter.dev/docs mantap'),
      ]);

      expect(result.comments.map((c) => c.id), ['8', '9']);
      expect(result.removedSpamCount, 7);
      expect(result.filteredSpamCount, 7);
    });

    test('deduplicates normalized identical comments keeping highest likeCount', () {
      final result = preprocessor.process([
        _comment('1', 'Penjelasannya rapi banget!', likes: 5),
        _comment('2', '  penjelasannya   rapi banget  ', likes: 42),
        _comment('3', 'PENJELASANNYA RAPI BANGET!!!', likes: 12),
        _comment('4', 'Terima kasih bang tutorialnya.'),
      ]);

      expect(result.comments, hasLength(2));
      expect(result.comments.first.id, '2');
      expect(result.comments.first.likeCount, 42);
      expect(result.comments.last.id, '4');
      expect(result.removedDuplicateCount, 2);
      expect(result.filteredSpamCount, 2);
    });

    test('normalizes whitespace and caps overly long comments safely', () {
      final longText = 'Ini komentar sangat panjang. ' * 30;
      final result = preprocessor.process(
        [
          _comment('1', 'Halo   dunia\r\n\r\n\r\nsemua'),
          _comment('2', longText),
        ],
        maxCommentLength: 120,
      );

      expect(result.comments.first.text, 'Halo dunia\nsemua');
      expect(result.comments.last.text.length, lessThanOrEqualTo(120));
      expect(result.comments.last.text.endsWith('…'), isTrue);
      expect(result.originalCount, 2);
      expect(result.filteredSpamCount, 0);
    });
  });
}
