import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';

import '../../../core/network/api_client.dart';
import 'verification_service.dart';

abstract interface class FaceCameraSession {
  Future<void> initialize();
  Widget buildPreview();
  Future<ApiFile> takePhoto();
  Future<void> dispose();
}

class FaceCaptureException implements Exception {
  const FaceCaptureException(this.message);
  final String message;
  @override
  String toString() => message;
}

String faceCameraErrorMessage(Object error) {
  if (error is FaceCaptureException) return error.message;
  if (error is CameraException) {
    return switch (error.code) {
      'CameraAccessDenied' ||
      'CameraAccessDeniedWithoutPrompt' ||
      'CameraAccessRestricted' ||
      'permissionDenied' => 'Chưa được cấp quyền camera. Vui lòng cho phép sử dụng camera trong trình duyệt hoặc cài đặt thiết bị rồi thử lại.',
      'NotFoundError' ||
      'cameraNotFound' => 'Không tìm thấy camera trên thiết bị này.',
      _ => 'Không thể mở hoặc sử dụng camera. Hãy kiểm tra camera có đang được ứng dụng khác sử dụng không và thử lại.',
    };
  }
  return 'Không thể sử dụng camera lúc này. Vui lòng thử lại.';
}

class DeviceFaceCameraSession implements FaceCameraSession {
  CameraController? _controller;
  bool _disposed = false;

  @override
  Future<void> initialize() async {
    final cameras = await availableCameras();
    if (_disposed) return;
    if (cameras.isEmpty) {
      throw const FaceCaptureException(
        'Không tìm thấy camera trên thiết bị này. Bạn vẫn có thể gửi hồ sơ mà không kèm ảnh khuôn mặt.',
      );
    }
    final front = cameras.where(
      (camera) => camera.lensDirection == CameraLensDirection.front,
    );
    final controller = CameraController(
      front.isEmpty ? cameras.first : front.first,
      ResolutionPreset.high,
      enableAudio: false,
    );
    _controller = controller;
    await controller.initialize();
  }

  @override
  Widget buildPreview() => CameraPreview(_controller!);

  @override
  Future<ApiFile> takePhoto() async {
    final controller = _controller;
    if (_disposed || controller == null || !controller.value.isInitialized) {
      throw const FaceCaptureException(
        'Camera chưa sẵn sàng. Vui lòng mở lại camera.',
      );
    }
    final photo = await controller.takePicture();
    final length = await photo.length();
    if (length <= 0 || length > 5 * 1024 * 1024) {
      throw const FaceCaptureException(
        'Ảnh chụp phải có dung lượng tối đa 5 MB. Vui lòng chụp lại.',
      );
    }
    final bytes = await photo.readAsBytes();
    // Web cameras can return PNG even when the file has no useful extension.
    final png =
        bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A;
    final jpeg =
        bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF;
    if (!png && !jpeg) {
      throw const FaceCaptureException(
        'Camera chưa trả về ảnh JPG hoặc PNG hợp lệ. Vui lòng chụp lại.',
      );
    }
    final filename =
        'face-${DateTime.now().toUtc().millisecondsSinceEpoch}.${png ? 'png' : 'jpg'}';
    final error = validateVerificationFile(
      filename,
      bytes.length,
      facePortraitDocumentType,
    );
    if (error != null) throw FaceCaptureException(error);
    return ApiFile(
      bytes: bytes,
      filename: filename,
      mimeType: png ? 'image/png' : 'image/jpeg',
    );
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }
}
