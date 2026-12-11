import 'package:flutter/widgets.dart';

import 'face_service.dart';

/// Web: no camera attendance.
class StubFaceService implements FaceService {
  @override
  bool get supported => false;

  @override
  Future<bool> isEnrolled(String userId) async => false;

  @override
  Future<bool> enroll(BuildContext context, String userId) async => false;

  @override
  Future<bool> verify(BuildContext context, String userId) async => false;

  @override
  Future<void> delete(String userId) async {}
}

FaceService createFaceService() => StubFaceService();
