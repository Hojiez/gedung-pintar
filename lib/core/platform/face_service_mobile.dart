import 'package:face_recognition_engine/face_recognition_engine.dart';
import 'package:flutter/widgets.dart';

import 'face_service.dart';

/// Face check on the phone: guided enrollment and a live liveness challenge
/// (blink, head turn or smile, picked at random), then a match against the
/// stored templates.
class MobileFaceService implements FaceService {
  static const _model = 'assets/mobilefacenet.tflite';

  // shortcut: 0.6 is a first guess for this 128-d model, tune it on a real
  // phone (higher = stricter), then keep it here.
  static const _config = RecognitionConfig(
    matchThreshold: 0.6,
    requireBlink: true,
    requireHeadTurn: true,
    requireSmile: true,
    randomizeLiveness: true,
  );

  final _store = FaceProfileStore();

  @override
  bool get supported => true;

  @override
  Future<bool> isEnrolled(String userId) async {
    await _store.load();
    return _store.all.any((p) => p.id == userId);
  }

  @override
  Future<bool> enroll(BuildContext context, String userId) async {
    final result = await FaceRecognitionKit.enroll(
      context,
      config: _config,
      modelAsset: _model,
      title: 'Daftar Wajah',
    );
    if (result == null || result.templates.isEmpty) return false;
    await _store.load();
    await _store.removeById(userId);
    await _store.add(
      FaceProfile(
        id: userId,
        name: userId,
        photoPath: '', // no photo is kept, only the templates
        templates: result.templates,
      ),
    );
    return true;
  }

  @override
  Future<bool> verify(BuildContext context, String userId) async {
    await _store.load();
    final mine = _store.all.where((p) => p.id == userId).toList();
    if (mine.isEmpty || !context.mounted) return false;
    final match = await FaceRecognitionKit.detect(
      context,
      candidates: mine,
      config: _config,
      modelAsset: _model,
      title: 'Verifikasi Wajah',
    );
    return match != null && match.profile.id == userId;
  }

  @override
  Future<void> delete(String userId) async {
    await _store.load();
    await _store.removeById(userId);
  }
}

FaceService createFaceService() => MobileFaceService();
