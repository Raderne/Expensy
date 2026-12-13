import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// Gets a receipt photo from the camera or the gallery. Both return null when
/// the user backs out. Nothing is kept on the phone.
class ReceiptPhotos {
  const ReceiptPhotos();

  /// Android's document scanner, which finds the edges and crops. Phones without
  /// it get their normal camera app.
  Future<Uint8List?> take() async {
    final scanner = DocumentScanner(
      options: DocumentScannerOptions(mode: ScannerMode.base),
    );
    try {
      final result = await scanner.scanDocument();
      final path = result.images?.firstOrNull;
      return path == null ? null : await _consume(File(path));
    } on PlatformException catch (e) {
      if (e.message == 'Operation cancelled') return null;
      return _pick(ImageSource.camera);
    } on MissingPluginException {
      return _pick(ImageSource.camera); // iOS
    } finally {
      scanner.close().ignore();
    }
  }

  Future<Uint8List?> choose() => _pick(ImageSource.gallery);

  Future<Uint8List?> _pick(ImageSource source) async {
    final file = await ImagePicker().pickImage(source: source);
    return file == null ? null : _consume(File(file.path));
  }

  /// Both plugins hand over a copy in the app's cache.
  Future<Uint8List> _consume(File copy) async {
    final bytes = await copy.readAsBytes();
    copy.delete().ignore();
    return bytes;
  }

  /// A JPEG of at most 3 megapixels: plenty to read, and far less to upload
  /// than a camera photo.
  Future<Uint8List> shrink(Uint8List photo) async {
    const maxPixels = 3000000;
    final codec = await ui.instantiateImageCodecWithSize(
      await ui.ImmutableBuffer.fromUint8List(photo),
      getTargetSize: (w, h) {
        final scale = math.min(1.0, math.sqrt(maxPixels / (w * h)));
        return ui.TargetImageSize(
          width: math.max(1, (w * scale).round()),
          height: math.max(1, (h * scale).round()),
        );
      },
    );
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    final pixels = (await image.toByteData())!;
    final (width, height) = (image.width, image.height);
    image.dispose();
    return compute(_encode, (pixels, width, height));
  }
}

Uint8List _encode((ByteData, int, int) raw) => img.encodeJpg(
  img.Image.fromBytes(
    width: raw.$2,
    height: raw.$3,
    bytes: raw.$1.buffer,
    numChannels: 4,
  ),
  quality: 80,
);

final receiptPhotosProvider = Provider<ReceiptPhotos>(
  (_) => const ReceiptPhotos(),
);
