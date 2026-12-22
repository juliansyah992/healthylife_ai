// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:convert';
import 'dart:html' as html;

Future<({bool success, String message, String? path})> saveReportFile({
  required String filename,
  required String content,
  required String mimeType,
}) async {
  try {
    final bytes = utf8.encode(content);
    final blob = html.Blob([bytes], mimeType);
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', filename)
      ..style.display = 'none';
    html.document.body?.children.add(anchor);
    anchor.click();
    anchor.remove();
    html.Url.revokeObjectUrl(url);
    return (
      success: true,
      message: 'Laporan "$filename" berhasil diunduh.',
      path: filename,
    );
  } catch (e) {
    return (
      success: false,
      message: 'Gagal mengunduh laporan: $e',
      path: null,
    );
  }
}
