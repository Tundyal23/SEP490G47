import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

Future<bool> saveCareAgreementDocument({
  required List<int> bytes,
  required String filename,
  required String mimeType,
}) async {
  final location = await getSaveLocation(suggestedName: filename);
  if (location == null) return false;
  final file = XFile.fromData(
    Uint8List.fromList(bytes),
    name: filename,
    mimeType: mimeType,
  );
  await file.saveTo(location.path);
  return true;
}
