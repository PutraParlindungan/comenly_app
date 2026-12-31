/// Base class for user-safe application errors.
/// Never include raw URLs, headers, API keys, or stack traces in [userMessage].
sealed class AppException implements Exception {
  const AppException(this.userMessage);

  final String userMessage;

  @override
  String toString() => userMessage;
}

class ApiKeyRejectedException extends AppException {
  const ApiKeyRejectedException([
    super.userMessage =
        'API Key ditolak atau belum aktif. Periksa kembali key di Setelan.',
  ]);
}

class QuotaExceededException extends AppException {
  const QuotaExceededException([
    super.userMessage = 'Kuota API habis atau batas permintaan tercapai (429).',
  ]);
}

class NetworkTimeoutException extends AppException {
  const NetworkTimeoutException([
    super.userMessage = 'Koneksi timeout. Periksa jaringan lalu coba lagi.',
  ]);
}

class OfflineException extends AppException {
  const OfflineException([
    super.userMessage = 'Tidak ada koneksi internet. Pastikan perangkat online.',
  ]);
}

class RequestCancelledException extends AppException {
  const RequestCancelledException([
    super.userMessage = 'Permintaan dibatalkan.',
  ]);
}

class UnexpectedApiException extends AppException {
  const UnexpectedApiException([
    super.userMessage = 'Terjadi gangguan saat menghubungi layanan API.',
  ]);
}

class InvalidUrlException extends AppException {
  const InvalidUrlException([
    super.userMessage =
        'Link tidak valid. Gunakan link video dari youtube.com atau youtu.be.',
  ]);
}

class VideoNotFoundException extends AppException {
  const VideoNotFoundException([
    super.userMessage = 'Video tidak ditemukan atau bersifat pribadi.',
  ]);
}

class CommentsDisabledException extends AppException {
  const CommentsDisabledException([
    super.userMessage = 'Komentar dinonaktifkan pada video ini.',
  ]);
}

class NoCommentsException extends AppException {
  const NoCommentsException([
    super.userMessage = 'Video ini belum memiliki komentar untuk dirangkum.',
  ]);
}

class InvalidAiResponseException extends AppException {
  const InvalidAiResponseException([
    super.userMessage = 'Respons AI tidak sesuai format. Silakan coba lagi.',
  ]);
}
