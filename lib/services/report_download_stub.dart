/// Fallback for platforms with neither `dart:io` nor `dart:html` support.
Future<String> saveReportFile(String filename, String contents) async {
  return 'Saving is not supported on this platform — use the in-app preview '
      'to copy the report instead.';
}

/// Binary fallback: same guidance, nothing is written anywhere.
Future<String> saveReportBytes(String filename, List<int> bytes) async {
  return 'Saving is not supported on this platform — use the in-app preview '
      'to view the work outline instead.';
}
