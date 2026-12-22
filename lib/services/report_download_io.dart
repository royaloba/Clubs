import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Saves the report into `<Documents>/Clubes Reports/<filename>`.
Future<String> saveReportFile(String filename, String contents) async {
  final base = await getApplicationDocumentsDirectory();
  final dir = Directory('${base.path}${Platform.pathSeparator}Clubes Reports');
  if (!dir.existsSync()) {
    await dir.create(recursive: true);
  }
  final file = File('${dir.path}${Platform.pathSeparator}$filename');
  await file.writeAsString(contents, flush: true);
  return file.path;
}

/// Saves binary report data (e.g. the PDF work outline) into
/// `<Documents>/Clubes Reports/<filename>` and returns the path.
Future<String> saveReportBytes(String filename, List<int> bytes) async {
  final base = await getApplicationDocumentsDirectory();
  final dir = Directory('${base.path}${Platform.pathSeparator}Clubes Reports');
  if (!dir.existsSync()) {
    await dir.create(recursive: true);
  }
  final file = File('${dir.path}${Platform.pathSeparator}$filename');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
