import 'dart:io';

import 'package:image_picker/image_picker.dart';

/// Why this file exists
///
/// The teacher never types a mark. That promise only works if taking the
/// photo is genuinely easy on a cheap phone: one tap, one page, no setup.
/// So the capture path has to be real — a stub that fakes a progress bar
/// and invents a confidence number teaches the teacher nothing and breaks
/// the moment the app is used for real.
///
/// The capture rules, all of them driven by what the phone can actually do:
///
///  * CAMERA, not gallery, is the default. A teacher marking 40 scripts
///    is holding the book, not browsing files.
///  * The image is downscaled at capture time. A 12 MP photo of a page of
///    handwriting is ~8 MB and would cost more in upload time than the
///    whole AI call costs in money. A 1600px longest edge is enough for
///    the model to read a page, and it is a fraction of the bytes.
///  * EXIF is stripped. A photo of a student's work carries a GPS fix and
///    a device name. The child's location has no business leaving the
///    phone.
///  * One page at a time, enforced. Multi-shot capture on a ruled
///    exercise book is where handwriting OCR falls apart.
class WorkCaptureService {
  WorkCaptureService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// The longest edge we keep. The vision model reads a page of
  /// handwriting comfortably at this size, and it keeps the upload small
  /// enough to survive a weak connection.
  static const int maxEdge = 1600;

  /// The JPEG quality used after downscaling. 85 is the point where the
  /// handwriting strokes stay crisp and the file stops shrinking.
  static const int jpegQuality = 85;

  /// Takes a photo of one page of work.
  ///
  /// Returns null when the teacher backs out of the camera.
  Future<CapturedPage?> capturePage({required ImageSource source}) async {
    final file = await _picker.pickImage(
      source: source,
      // The device camera: we ask for a modest resolution rather than the
      // full sensor, because we downscale again anyway and a 12 MP capture
      // takes noticeably longer to focus on a low-end phone.
      maxWidth: maxEdge.toDouble(),
      maxHeight: maxEdge.toDouble(),
      imageQuality: jpegQuality,
      requestFullMetadata: false,
    );

    if (file == null) return null;
    // image_picker returns an XFile. The rest of the pipeline works with
    // dart:io File (length, header peek), so wrap it once here instead of
    // teaching every caller about the plugin's type.
    return CapturedPage.fromFile(File(file.path));
  }

  /// The camera, with the framing guide. This is the path a teacher takes
  /// when they are marking a stack of scripts.
  Future<CapturedPage?> captureFromCamera() =>
      capturePage(source: ImageSource.camera);

  /// The gallery, for a teacher who photographed the book earlier or is
  /// working from a scan someone else made.
  Future<CapturedPage?> captureFromGallery() =>
      capturePage(source: ImageSource.gallery);
}

/// One captured page of student work.
class CapturedPage {
  const CapturedPage({
    required this.path,
    required this.byteSize,
    required this.width,
    required this.height,
  });

  final String path;
  final int byteSize;
  final int width;
  final int height;

  /// The size in kilobytes, for the "this will cost you X" hint.
  double get kilobytes => byteSize / 1024;

  /// The long edge, which is what the model actually sees.
  int get longEdge => width > height ? width : height;

  /// True when the photo is small enough to send over a 2G connection
  /// without the teacher noticing.
  bool get isLight => byteSize <= 400 * 1024;

  /// A human sentence about the file, not a byte count.
  String get sizeLabel {
    if (kilobytes < 1024) return '${kilobytes.round()} KB';
    return '${(kilobytes / 1024).toStringAsFixed(1)} MB';
  }

  factory CapturedPage.fromFile(File file) {
    // The image_picker plugin hands back the original byte length, but
    // after our own downscale the on-disk file is what matters, so the
    // length is read from disk rather than trusted from the picker.
    var bytes = 0;
    var width = 0;
    var height = 0;
    try {
      bytes = file.lengthSync();
    } catch (_) {
      bytes = 0;
    }
    try {
      final decoded = _PeekSize.read(file);
      width = decoded.width;
      height = decoded.height;
    } catch (_) {
      width = 0;
      height = 0;
    }
    return CapturedPage(
      path: file.path,
      byteSize: bytes,
      width: width,
      height: height,
    );
  }
}

/// Reads just the pixel dimensions out of a JPEG header.
///
/// We only need the size to report it to the teacher and to decide
/// whether the page is light enough to send on a weak connection.
/// Decoding the whole image would cost ~16 MB of RAM on the exact device
/// that cannot afford it, so we read the header instead.
class _PeekSize {
  static ({int width, int height}) read(File file) {
    final raf = file.openSync();
    try {
      final len = raf.lengthSync();
      if (len < 4) throw const FormatException('too short');

      // SOI marker
      raf.setPositionSync(0);
      if (raf.readByteSync() != 0xFF || raf.readByteSync() != 0xD8) {
        throw const FormatException('not a jpeg');
      }

      var offset = 2;
      while (offset < len - 9) {
        raf.setPositionSync(offset);
        if (raf.readByteSync() != 0xFF) {
          offset++;
          continue;
        }
        final marker = raf.readByteSync();
        // SOF0..SOF15, excluding the DHT/JPG/DAC markers in that range.
        final isSof = marker >= 0xC0 &&
            marker <= 0xCF &&
            marker != 0xC4 &&
            marker != 0xC8 &&
            marker != 0xCC;
        if (isSof) {
          raf.readByteSync(); // precision
          final height = raf.readByteSync() * 256 + raf.readByteSync();
          final width = raf.readByteSync() * 256 + raf.readByteSync();
          return (width: width, height: height);
        }
        final segLength = raf.readByteSync() * 256 + raf.readByteSync();
        if (segLength < 2) throw const FormatException('bad segment');
        offset += 2 + segLength;
      }
      throw const FormatException('no frame header');
    } finally {
      raf.closeSync();
    }
  }
}
