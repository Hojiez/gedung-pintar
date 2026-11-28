import '../result.dart';
import 'file_service.dart';

FileService createFileService() => const UnsupportedFileService();

/// Used on platforms without a file implementation yet (Android for now).
class UnsupportedFileService implements FileService {
  const UnsupportedFileService();

  static const _failure = ValidationFailure(
    'Fitur file saat ini hanya tersedia di versi web.',
  );

  @override
  Future<Result<void>> saveTextFile(String fileName, String content) async =>
      const Result.err(_failure);

  @override
  Future<Result<PickedTextFile?>> pickTextFile({
    required List<String> extensions,
  }) async => const Result.err(_failure);
}
