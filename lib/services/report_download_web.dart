import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Web implementations of the report savers, built on package:web — the
/// sanctioned replacement for the deprecated `dart:html`. This file is
/// reachable only through the conditional import in
/// learning_report_service.dart, so it compiles exclusively for Flutter web.

/// A browser cannot write to a real file path — the caller offers the
/// report HTML/Markdown for copy or Print → Save as PDF instead.
Future<String> saveReportFile(String filename, String contents) async {
  return 'File saving is unavailable on web — the report HTML was copied to '
      'your clipboard. Paste it into a document, or use Print → Save as PDF.';
}

/// Real browser download for binary reports (the PDF work outline): a Blob
/// object URL handed to a hidden anchor with a `download` attribute.
Future<String> saveReportBytes(String filename, List<int> bytes) async {
  final blob = web.Blob(<web.BlobPart>[Uint8List.fromList(bytes).toJS].toJS);
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename;
  web.document.body!.appendChild(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
  return 'Downloading $filename — check your browser downloads.';
}
