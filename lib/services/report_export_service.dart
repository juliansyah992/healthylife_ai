import 'report_download_stub.dart'
    if (dart.library.html) 'report_download_web.dart';

class ReportExportService {
  ReportExportService._();

  static String _todayStamp() {
    final now = DateTime.now();
    final y = now.year.toString();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static Future<({bool success, String message, String? path})> downloadJson(
    String jsonContent,
  ) {
    return saveReportFile(
      filename: 'vyra_laporan_kesehatan_${_todayStamp()}.json',
      content: jsonContent,
      mimeType: 'application/json;charset=utf-8',
    );
  }

  static Future<({bool success, String message, String? path})> downloadCsv(
    String csvContent,
  ) {
    return saveReportFile(
      filename: 'vyra_laporan_kesehatan_${_todayStamp()}.csv',
      content: '\uFEFF$csvContent',
      mimeType: 'text/csv;charset=utf-8',
    );
  }
}
