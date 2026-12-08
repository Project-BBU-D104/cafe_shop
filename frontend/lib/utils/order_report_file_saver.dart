import 'package:file_saver/file_saver.dart';
import 'package:flutter/services.dart';

/// Uses the save dialog when available, or Downloads on desktop builds that
/// have not yet loaded the native save-dialog plugin after a hot reload.
Future<String?> saveOrderReportFile({
  required String name,
  required Uint8List bytes,
  required bool pdf,
}) async {
  final saver = FileSaver.instance;
  final extension = pdf ? 'pdf' : 'xlsx';
  final mimeType = pdf ? MimeType.pdf : MimeType.microsoftExcel;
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
