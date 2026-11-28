import '../result.dart';

/// A text file the user picked.
class PickedTextFile {
  const PickedTextFile({required this.name, required this.content});

  final String name;
  final String content;
}

/// Saving and opening files. Browsers and Android do this very differently,
/// so screens only use this interface. The web version is in
/// `file_service_web.dart`; other platforms get `file_service_stub.dart`
/// until a native version is written.
abstract interface class FileService {
  /// Offers [content] to the user as a download named [fileName].
  Future<Result<void>> saveTextFile(String fileName, String content);

  /// Lets the user choose a file. Ok(null) means they cancelled.
  Future<Result<PickedTextFile?>> pickTextFile({
    required List<String> extensions,
  });
}
