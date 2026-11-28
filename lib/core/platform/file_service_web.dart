import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../result.dart';
import 'file_service.dart';

FileService createFileService() => const WebFileService();

/// Browser version: downloads through a temporary link, opens files through
/// a hidden file input.
class WebFileService implements FileService {
  const WebFileService();

  @override
  Future<Result<void>> saveTextFile(String fileName, String content) async {
    // The BOM makes Excel read the file as UTF-8 (names with accents).
    final bytes = utf8.encode('﻿$content');
    final blob = web.Blob(
      <JSAny>[bytes.toJS].toJS,
      web.BlobPropertyBag(type: 'text/csv;charset=utf-8'),
    );
    final url = web.URL.createObjectURL(blob);
    final link = web.HTMLAnchorElement()
      ..href = url
      ..download = fileName;
    web.document.body!.append(link);
    link.click();
    link.remove();
    web.URL.revokeObjectURL(url);
    return const Result.ok(null);
  }

  @override
  Future<Result<PickedTextFile?>> pickTextFile({
    required List<String> extensions,
  }) {
    final completer = Completer<Result<PickedTextFile?>>();
    void finish(Result<PickedTextFile?> result) {
      if (!completer.isCompleted) completer.complete(result);
    }

    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = extensions.map((e) => '.$e').join(',');
    input.onchange = (web.Event _) {
      final file = input.files?.item(0);
      if (file == null) return finish(const Result.ok(null));
      final reader = web.FileReader();
      reader.onload = (web.Event _) {
        final text = reader.result.dartify() as String? ?? '';
        finish(Result.ok(PickedTextFile(name: file.name, content: text)));
      }.toJS;
      reader.onerror = (web.Event _) {
        finish(const Result.err(ValidationFailure('File tidak bisa dibaca.')));
      }.toJS;
      reader.readAsText(file);
    }.toJS;
    input.addEventListener(
      'cancel',
      (web.Event _) {
        finish(const Result.ok(null));
      }.toJS,
    );
    input.click();
    return completer.future;
  }
}
