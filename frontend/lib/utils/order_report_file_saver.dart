import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Saves to Downloads on Windows to avoid file_saver 0.4.0's native dialog
/// crash. Other platforms use the save dialog when available.
Future<String?> saveOrderReportFile({
  required String name,
  required Uint8List bytes,
  required bool pdf,
}) async {
  final saver = FileSaver.instance;
  final extension = pdf ? 'pdf' : 'xlsx';
  final mimeType = pdf ? MimeType.pdf : MimeType.microsoftExcel;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
    return saver.saveFile(
      name: '${name}_${DateTime.now().microsecondsSinceEpoch}',
      bytes: bytes,
      fileExtension: extension,
      mimeType: mimeType,
    );
  }
  try {
    return await saver.saveAs(
      name: name,
      bytes: bytes,
      fileExtension: extension,
      mimeType: mimeType,
    );
  } on MissingPluginException {
    return saver.saveFile(
      name: '${name}_${DateTime.now().microsecondsSinceEpoch}',
      bytes: bytes,
      fileExtension: extension,
      mimeType: mimeType,
    );
  } on UnimplementedError {
    return saver.saveFile(
      name: '${name}_${DateTime.now().microsecondsSinceEpoch}',
      bytes: bytes,
      fileExtension: extension,
      mimeType: mimeType,
    );
  }
}
