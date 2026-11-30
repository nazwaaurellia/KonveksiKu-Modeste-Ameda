import 'package:flutter/material.dart';
import '../../core/files.dart';
import '../../core/report_pdf.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

enum _P { week, month, year, custom }

const _fullMonths = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
const _dayShort = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

/// Laporan pemasukan: total, DP/pelunasan, grafik per periode, dan per layanan.
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  _P period = _P.month;
  DateTimeRange? custom;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime? _dateOf(Order o) {
    final p = o.created.split(' ');
    if (p.length != 2) return null;
    final m = kMonths.indexOf(p[1]);
    final d = int.tryParse(p[0]);
    if (m < 0 || d == null) return null;
    final now = DateTime.now();
    var dt = DateTime(now.year, m + 1, d);
    if (dt.isAfter(_day(now).add(const Duration(days: 1)))) dt = DateTime(now.year - 1, m + 1, d);
    return dt;
  }

  (DateTime, DateTime) _range(_P p, {bool previous = false}) {
    final now = _day(DateTime.now());
    switch (p) {
      case _P.week:
        final s = now.subtract(Duration(days: now.weekday - 1 + (previous ? 7 : 0)));
        return (s, s.add(const Duration(days: 6)));
      case _P.month:
        final m = previous ? now.month - 1 : now.month;
        return (DateTime(now.year, m, 1), DateTime(now.year, m + 1, 0));
      case _P.year:
        final y = previous ? now.year - 1 : now.year;
        return (DateTime(y, 1, 1), DateTime(y, 12, 31));
      case _P.custom:
        final r = custom ?? DateTimeRange(start: DateTime(now.year, now.month, 1), end: now);
        if (!previous) return (_day(r.start), _day(r.end));
        final len = r.end.difference(r.start).inDays + 1;
        return (_day(r.start).subtract(Duration(days: len)), _day(r.start).subtract(const Duration(days: 1)));
    }
  }

  List<Order> _inRange(AppStore s, (DateTime, DateTime) r) => s.orders.where((o) {
        final d = _dateOf(o);
        return d != null && !d.isBefore(r.$1) && !d.isAfter(r.$2);
      }).toList();

  static int _dpPart(Order o) => o.dpPaid < o.dp ? o.dpPaid : o.dp;
  static int _payoff(Order o) => o.dpPaid > o.dp ? o.dpPaid - o.dp : 0;

  static String _short(int v) {
    if (v >= 1000000) {
      var x = (v / 1000000).toStringAsFixed(2);
      if (x.endsWith('0')) x = x.substring(0, x.length - 1);
      return '${x.replaceAll('.', ',')} jt';
    }
    return v == 0 ? '0' : '${(v / 1000).round()} rb';
  }

  static String _rangeText(DateTime a, DateTime b) {
    final end = b.isAfter(_day(DateTime.now())) && a.year == b.year && a.month == b.month ? _day(DateTime.now()) : b;
    if (a.year == end.year && a.month == end.month) return '${a.day} – ${end.day} ${_fullMonths[a.month - 1]} ${a.year}';
    return '${a.day} ${kMonths[a.month - 1]} ${a.year} – ${end.day} ${kMonths[end.month - 1]} ${end.year}';
  }

  String get _name => const {_P.week: 'Minggu ini', _P.month: 'Bulan ini', _P.year: 'Tahun ini', _P.custom: 'Periode pilihan'}[period]!;

  String _prevLabel(DateTime prevStart) {
    switch (period) {
      case _P.week:
        return 'minggu lalu';
      case _P.month:
        return _fullMonths[prevStart.month - 1];
      case _P.year:
        return '${prevStart.year}';
      case _P.custom:
        return 'periode sebelumnya';
    }
  }

  /// (judul grafik, daftar label dan nilai)
  (String, List<(String, int)>) _buckets(List<Order> orders, DateTime start, DateTime end) {
    List<(String, int)> mk(int n, String Function(int) label, int Function(DateTime) idx) {
      final v = List<int>.filled(n, 0);
      for (final o in orders) {
        final d = _dateOf(o)!;
        final i = idx(d);
        if (i >= 0 && i < n) v[i] += o.dpPaid;
      }
      return [for (var i = 0; i < n; i++) (label(i), v[i])];
    }

    switch (period) {
      case _P.week:
        return ('Per hari', mk(7, (i) => _dayShort[i], (d) => d.difference(start).inDays));
      case _P.year:
        return ('Per bulan', mk(12, (i) => kMonths[i], (d) => d.month - 1));
      case _P.month:
        final n = ((end.day - 1) ~/ 7) + 1;
        return ('Per minggu', mk(n, (i) => 'Mgg ${i + 1}', (d) => (d.day - 1) ~/ 7));
      case _P.custom:
        final n = (end.difference(start).inDays ~/ 7) + 1;
        return ('Per minggu', mk(n, (i) => 'Mgg ${i + 1}', (d) => d.difference(start).inDays ~/ 7));
    }
  }

  static String _kindLabel(String k) =>
      const {'jahit': 'Jahit baju', 'topi': 'Topi', 'dasi': 'Dasi', 'hijab': 'Hijab', 'kaoskaki': 'Kaos kaki', 'bordir': 'Bordir saja'}[k] ?? k;

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      initialDateRange: custom,
    );
    if (r != null) setState(() {
      custom = r;
      period = _P.custom;
    });
  }

  @override
  Widget build(BuildContext context) => Live((context, s) {
        final (start, end) = _range(period);
        final (pStart, _) = _range(period, previous: true);
        final orders = _inRange(s, (start, end));
        final prevOrders = _inRange(s, _range(period, previous: true));
        final total = orders.fold<int>(0, (a, o) => a + o.dpPaid);
        final prevTotal = prevOrders.fold<int>(0, (a, o) => a + o.dpPaid);
        final dp = orders.fold<int>(0, (a, o) => a + _dpPart(o));
        final payoff = orders.fold<int>(0, (a, o) => a + _payoff(o));
        final (bTitle, buckets) = _buckets(orders, start, end);
        final maxB = buckets.fold<int>(1, (a, b) => b.$2 > a ? b.$2 : a);
        final byKind = <String, int>{};
        for (final o in orders) {
          if (o.dpPaid > 0) byKind[_kindLabel(o.kind)] = (byKind[_kindLabel(o.kind)] ?? 0) + o.dpPaid;
        }
        final services = byKind.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => b.$2.compareTo(a.$2));
        final maxS = services.isEmpty ? 1 : services.first.$2;
        final change = prevTotal == 0 ? null : ((total - prevTotal) / prevTotal * 100).round();
        final rangeText = _rangeText(start, end);

        Future<void> download() async {
          final bytes = await buildReportPdf(
            period: _name,
            range: rangeText,
            total: total,
            dp: dp,
            payoff: payoff,
            bucketTitle: bTitle,
            buckets: buckets,
            services: services,
          );
          final ok = await saveBytes('Laporan-Pemasukan.pdf', bytes, mime: 'application/pdf');
          if (context.mounted) toast(context, ok ? 'Laporan diunduh' : 'Laporan gagal disimpan');
        }

        return Screen(
          title: 'Laporan pemasukan',
          back: true,
          action: OutlinedButton.icon(
            onPressed: download,
            icon: const Icon(Icons.file_download_outlined, size: 17, color: C.brown),
            label: Text('Unduh', style: t(12.5, color: C.brown, w: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: C.brown),
              shape: const StadiumBorder(),
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
          ),
          children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              Choice('Minggu ini', period == _P.week, () => setState(() => period = _P.week)),
              Choice('Bulan ini', period == _P.month, () => setState(() => period = _P.month)),
              Choice('Tahun ini', period == _P.year, () => setState(() => period = _P.year)),
              Choice('Pilih tanggal', period == _P.custom, _pickRange),
            ]),
            Padding(padding: const EdgeInsets.fromLTRB(2, 12, 0, 12), child: Text(rangeText, style: t(12.5, color: C.muted))),
            Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Total pemasukan', style: t(12.5, color: C.muted)),
                const SizedBox(height: 4),
                Text(rp(total), style: h(30)),
                if (change != null) ...[
                  const SizedBox(height: 8),
                  Tag('${change >= 0 ? '+' : ''}$change% dari ${_prevLabel(pStart)}', change >= 0 ? C.green : C.red),
                ],
                Divider(height: 26, color: C.sand),
                Row(children: [
                  Expanded(child: _kv('DP', rp(dp))),
                  Expanded(child: _kv('Pelunasan', rp(payoff))),
                ]),
              ]),
            ),
            Label(bTitle),
            Box(
              child: SizedBox(
                height: 150,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  for (final b in buckets)
                    Expanded(
                      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Text(_short(b.$2), style: t(10.5, w: FontWeight.w800), maxLines: 1),
                        const SizedBox(height: 4),
                        Container(
                          height: b.$2 == 0 ? 3 : 8 + 84 * b.$2 / maxB,
                          margin: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: BoxDecoration(
                            color: b.$2 == maxB && maxB > 1 ? C.green : C.green.withOpacity(.4),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(b.$1, style: t(10.5, color: C.muted), maxLines: 1),
                      ]),
                    ),
                ]),
              ),
            ),
            const Label('DP dan pelunasan'),
            Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: Row(children: [
                    Expanded(flex: dp <= 0 && payoff <= 0 ? 1 : dp, child: Container(height: 10, color: dp <= 0 && payoff <= 0 ? C.sand : C.green)),
                    if (payoff > 0) Expanded(flex: payoff, child: Container(height: 10, color: C.green.withOpacity(.4))),
                  ]),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  _dot(C.green, 'DP'),
                  const SizedBox(width: 16),
                  _dot(C.green.withOpacity(.4), 'Pelunasan'),
                ]),
              ]),
            ),
            const Label('Pemasukan per layanan'),
            Box(
              child: services.isEmpty
                  ? Text('Belum ada pemasukan di periode ini.', style: t(13, color: C.muted))
                  : Column(children: [
                      for (var i = 0; i < services.length; i++)
                        Padding(
                          padding: EdgeInsets.only(bottom: i == services.length - 1 ? 0 : 14),
                          child: Column(children: [
                            Row(children: [
                              Expanded(child: Text(services[i].$1, style: t(14, w: FontWeight.w800))),
                              Text(rp(services[i].$2), style: t(14, w: FontWeight.w800)),
                            ]),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(value: services[i].$2 / maxS, minHeight: 6, color: C.green, backgroundColor: C.sand),
                            ),
                          ]),
                        ),
                    ]),
            ),
          ],
        );
      });

  Widget _kv(String a, String b) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(a, style: t(12.5, color: C.muted)),
        const SizedBox(height: 2),
        Text(b, style: t(15, w: FontWeight.w800)),
      ]);

  Widget _dot(Color c, String x) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(x, style: t(12, color: C.muted)),
      ]);
}
