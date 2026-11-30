import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'widgets.dart' show rp;

/// PDF Laporan pemasukan.
Future<Uint8List> buildReportPdf({
  required String period,
  required String range,
  required int total,
  required int dp,
  required int payoff,
  required String bucketTitle,
  required List<(String, int)> buckets,
  required List<(String, int)> services,
}) async {
  const brown = PdfColor.fromInt(0xFFA0680F);
  const ink = PdfColor.fromInt(0xFF2B1D0E);
  const muted = PdfColor.fromInt(0xFF7A6A55);
  const line = PdfColor.fromInt(0xFFE6D7B5);
  final doc = pw.Document(title: 'Laporan Pemasukan', author: 'Modeste Ameda');

  pw.Widget head(String x) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 18, bottom: 6),
        child: pw.Text(x.toUpperCase(), style: pw.TextStyle(fontSize: 9, color: brown, fontWeight: pw.FontWeight.bold, letterSpacing: 1.2)),
      );
  pw.Widget row(String a, String b, {bool bold = false}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 3),
        child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text(a, style: pw.TextStyle(fontSize: 11, color: bold ? ink : muted)),
          pw.Text(b, style: pw.TextStyle(fontSize: 11, color: ink, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        ]),
      );

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text('Modeste Ameda', style: pw.TextStyle(fontSize: 18, color: ink, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 2),
        pw.Text('Laporan Pemasukan · $period', style: const pw.TextStyle(fontSize: 11, color: muted)),
        pw.Text(range, style: const pw.TextStyle(fontSize: 10, color: muted)),
        pw.SizedBox(height: 10),
        pw.Divider(color: line, height: 1),
        head('Ringkasan'),
        row('Total pemasukan', rp(total), bold: true),
        row('DP', rp(dp)),
        row('Pelunasan', rp(payoff)),
        head(bucketTitle),
        for (final b in buckets) row(b.$1, rp(b.$2)),
        head('Pemasukan per layanan'),
        if (services.isEmpty) pw.Text('Belum ada pemasukan.', style: const pw.TextStyle(fontSize: 10, color: muted)),
        for (final s in services) row(s.$1, rp(s.$2)),
      ]),
    ),
  );
  return doc.save();
}
