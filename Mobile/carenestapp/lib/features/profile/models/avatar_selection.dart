import 'dart:typed_data';

import '../../../core/network/api_client.dart';

class AvatarSelection {
  const AvatarSelection(this.filename, this.bytes);
  static const maxBytes = 5 * 1024 * 1024;
  final String filename;
  final Uint8List bytes;
  String get extension => filename.split('.').last.toLowerCase();
  String get mimeType => switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };
  String? validate() {
    if (!['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
      return 'Chỉ chấp nhận ảnh JPG, JPEG, PNG hoặc WebP.';
    }
    if (bytes.isEmpty) return 'File ảnh đang trống.';
    if (bytes.length > maxBytes) {
      return 'Ảnh đại diện không được vượt quá 5 MB.';
    }
    final jpeg =
        bytes.length >= 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255;
    final png =
        bytes.length >= 8 &&
        List.generate(8, (i) => bytes[i]).join(',') ==
            '137,80,78,71,13,10,26,10';
    final webp =
        bytes.length >= 16 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP' &&
        [
          'VP8 ',
          'VP8L',
          'VP8X',
        ].contains(String.fromCharCodes(bytes.sublist(12, 16)));
    if ((extension == 'png' && !png) ||
        (extension == 'webp' && !webp) ||
        (['jpg', 'jpeg'].contains(extension) && !jpeg)) {
      return 'Nội dung file không khớp với định dạng ảnh.';
    }
    return null;
  }

  ApiFile toFile() =>
      ApiFile(bytes: bytes, filename: filename, mimeType: mimeType);
}
