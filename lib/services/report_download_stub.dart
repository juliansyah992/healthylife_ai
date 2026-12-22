import 'dart:io';

Future<({bool success, String message, String? path})> saveReportFile({
  required String filename,
  required String content,
  required String mimeType,
}) async {
  try {
    Directory targetDir = Directory.systemTemp;
    if (Platform.isAndroid) {
      final downloadDir = Directory('/storage/emulated/0/Download');
      if (await downloadDir.exists()) {
        targetDir = downloadDir;
      }
    } else if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      final home =
          Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
      if (home != null && home.isNotEmpty) {
        final sep = Platform.pathSeparator;
        final downloads = Directory('$home${sep}Downloads');
        if (await downloads.exists()) {
          targetDir = downloads;
        }
      }
    }

    final file = File('${targetDir.path}${Platform.pathSeparator}$filename');
    await file.writeAsString(content);
    return (
      success: true,
      message: 'Laporan berhasil disimpan ke ${file.path}',
      path: file.path,
    );
  } catch (e) {
    try {
      final fallback = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}$filename',
      );
      await fallback.writeAsString(content);
      return (
        success: true,
        message: 'Laporan disimpan ke ${fallback.path}',
        path: fallback.path,
      );
    } catch (err) {
      return (
        success: false,
        message: 'Gagal menyimpan laporan: $err',
        path: null,
      );
    }
  }
}
