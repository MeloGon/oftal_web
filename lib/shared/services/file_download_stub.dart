import 'dart:typed_data';

void downloadBytes({
  required Uint8List bytes,
  required String filename,
  required String mimeType,
}) {
  throw UnsupportedError(
    'La descarga directa de archivos solo está implementada en Flutter Web.',
  );
}
