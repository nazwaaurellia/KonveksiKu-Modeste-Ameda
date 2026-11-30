import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'price_ui.dart';
import 'store.dart';
import 'widgets.dart' show rp;

/// Rekening utama untuk pelunasan (diambil dari pengaturan metode pembayaran admin).
String get kBankLine => kPay.mainBankLine;
String get kBankHolder => kPay.holder;

String _sentence(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();

/// Isi invoice yang dipakai layar dan PDF.
class InvoiceInfo {
  final String number, date, orderNo, customer, email, item, detail, qtyLine, status;
  final int qty;
  final List<({String label, String sub, String perPcs, int amount})> lines;
  final int total, dpPaid, remaining;
  InvoiceInfo._(this.number, this.date, this.orderNo, this.customer, this.email, this.item, this.detail, this.qtyLine,
      this.status, this.total, this.dpPaid, this.remaining, this.qty, this.lines);

  factory InvoiceInfo.of(Order o, String email) => InvoiceInfo._(
        'TRX-${o.id}',
        '${o.created} ${DateTime.now().year}',
        '#${o.id}',
        o.customer,
        email,
        '${o.title} · ${_sentence(o.service)}',
        o.detail.isNotEmpty ? o.detail : '${o.fabric} · ${o.colors}',
        '${o.qty} pcs × ${rp(o.unit)}',
        o.dpPaid == 0 ? 'Menunggu DP' : (o.remaining == 0 ? 'Lunas' : 'DP diterima'),
        o.total,
        o.dpPaid,
        o.remaining,
        o.qty,
        [
          for (final l in orderLines(o)) (label: l.label, sub: l.sub, perPcs: l.note ?? '${rp(l.unit)} / pcs', amount: l.unit * (l.qty ?? o.qty)),
        ],
      );

  String get dpLabel => 'DP dibayar';
}

/// Buat berkas PDF invoice.
Future<Uint8List> buildInvoicePdf(Order o, String email) async {
  final i = InvoiceInfo.of(o, email);
  const brown = PdfColor.fromInt(0xFFA0680F);
  const ink = PdfColor.fromInt(0xFF2B1D0E);
  const muted = PdfColor.fromInt(0xFF7A6A55);
  const line = PdfColor.fromInt(0xFFE6D7B5);
  pw.MemoryImage? logo;
  try {
    logo = pw.MemoryImage((await rootBundle.load('assets/images/logo_mark.png')).buffer.asUint8List());
  } catch (_) {}
  final okStatus = i.status == 'Lunas';
  final stampColor = okStatus ? const PdfColor.fromInt(0xFF2E7D5B) : brown;
  final doc = pw.Document(title: i.number, author: 'Modeste Ameda');

  pw.Widget row(String a, String b, {bool bold = false, PdfColor? color}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 3),
        child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text(a, style: pw.TextStyle(fontSize: 11, color: color ?? muted)),
          pw.Text(b, style: pw.TextStyle(fontSize: 11, color: ink, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        ]),
      );
  pw.Widget label(String x) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 4),
        child: pw.Text(x, style: pw.TextStyle(fontSize: 8.5, color: brown, fontWeight: pw.FontWeight.bold, letterSpacing: 1.2)),
      );
  pw.Widget div() => pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 12), child: pw.Divider(color: line, height: 1));

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Row(children: [
            if (logo != null) pw.Image(logo, width: 52, height: 52),
            if (logo != null) pw.SizedBox(width: 10),
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('Modeste Ameda', style: pw.TextStyle(fontSize: 18, color: ink, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 3),
              pw.Text('Bordir, jahit, dan perlengkapan seragam', style: const pw.TextStyle(fontSize: 10, color: muted)),
            ]),
          ]),
          pw.Text('BUKTI TRANSAKSI', style: pw.TextStyle(fontSize: 12, color: brown, fontWeight: pw.FontWeight.bold, letterSpacing: 1.5)),
        ]),
        div(),
        row('No. transaksi', i.number, bold: true),
        row('Tanggal', i.date),
        row('No. pesanan', i.orderNo),
        div(),
        label('PELANGGAN'),
        pw.Text(i.customer, style: pw.TextStyle(fontSize: 12, color: ink, fontWeight: pw.FontWeight.bold)),
        if (i.email.isNotEmpty) pw.Text(i.email, style: const pw.TextStyle(fontSize: 10, color: muted)),
        div(),
        label('RINCIAN PESANAN'),
        pw.Text(i.item, style: pw.TextStyle(fontSize: 12, color: ink, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 2),
        pw.Text(i.detail, style: const pw.TextStyle(fontSize: 10, color: muted)),
        pw.SizedBox(height: 6),
        div(),
        label('RINCIAN HARGA · ${i.qty} PCS'),
        pw.SizedBox(height: 2),
        for (var k = 0; k < i.lines.length; k++) ...[
          if (k > 0) pw.Divider(color: line, height: 10),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 4),
            child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text(i.lines[k].label, style: pw.TextStyle(fontSize: 11.5, color: ink, fontWeight: pw.FontWeight.bold)),
                pw.Text(i.lines[k].sub, style: pw.TextStyle(fontSize: 9.5, color: i.lines[k].amount == 0 ? const PdfColor.fromInt(0xFF2E7D5B) : muted)),
              ]),
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Text(rp(i.lines[k].amount), style: pw.TextStyle(fontSize: 11.5, color: ink, fontWeight: pw.FontWeight.bold)),
                pw.Text(i.lines[k].perPcs, style: const pw.TextStyle(fontSize: 9.5, color: muted)),
              ]),
            ]),
          ),
        ],
        div(),
        row('Total pesanan', rp(i.total), bold: true, color: ink),
        if (i.dpPaid > 0) row('DP dibayar', '- ${rp(i.dpPaid)}'),
        pw.SizedBox(height: 6),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Text('Sisa pembayaran', style: pw.TextStyle(fontSize: 12, color: ink, fontWeight: pw.FontWeight.bold)),
          pw.Text(rp(i.remaining), style: pw.TextStyle(fontSize: 20, color: ink, fontWeight: pw.FontWeight.bold)),
        ]),
        pw.SizedBox(height: 14),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(color: const PdfColor.fromInt(0xFFFBEFD5), borderRadius: pw.BorderRadius.circular(8)),
          child: i.remaining == 0
              ? pw.Text('Pembayaran sudah lunas. Terima kasih.', style: const pw.TextStyle(fontSize: 10, color: ink))
              : kBankLine.isEmpty
                  ? pw.Text('Sisa pembayaran dilunasi saat pesanan selesai.', style: const pw.TextStyle(fontSize: 10, color: ink))
                  : pw.RichText(
                      text: pw.TextSpan(style: const pw.TextStyle(fontSize: 10, color: ink), children: [
                        const pw.TextSpan(text: 'Sisa pembayaran dilunasi saat pesanan selesai, bisa lewat transfer ke '),
                        pw.TextSpan(text: kBankLine, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                        pw.TextSpan(text: ' a.n. $kBankHolder.'),
                      ]),
                    ),
        ),
        pw.SizedBox(height: 16),
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
          pw.Expanded(child: pw.Center(child: pw.Text('Terima kasih telah memesan.', style: const pw.TextStyle(fontSize: 9, color: muted)))),
          pw.Transform.rotate(
            angle: -0.2,
            child: pw.Container(
              width: 104,
              height: 104,
              decoration: pw.BoxDecoration(shape: pw.BoxShape.circle, border: pw.Border.all(color: stampColor, width: 2.2)),
              child: pw.Container(
                margin: const pw.EdgeInsets.all(5),
                decoration: pw.BoxDecoration(shape: pw.BoxShape.circle, border: pw.Border.all(color: stampColor, width: 0.8)),
                child: pw.Center(
                  child: pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
                    pw.Text('MODESTE AMEDA', style: pw.TextStyle(fontSize: 7, color: stampColor, fontWeight: pw.FontWeight.bold, letterSpacing: 0.6)),
                    pw.SizedBox(height: 4),
                    pw.Text(i.status.toUpperCase(), style: pw.TextStyle(fontSize: 13, color: stampColor, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    pw.Text(i.date, style: pw.TextStyle(fontSize: 7, color: stampColor)),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ]),
    ),
  );
  return doc.save();
}
