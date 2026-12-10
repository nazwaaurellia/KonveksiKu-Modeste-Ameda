import 'package:flutter/material.dart';
import '../../core/api.dart';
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
  static String _ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  static int _n(dynamic v) => v is num ? v.toInt() : 0;

  Map<String, dynamic>? data; // hasil GET /admin/reports
  bool loading = true;
  int _req = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final my = ++_req;
    setState(() => loading = true);
    try {
      final q = <String, String>{'period': period.name};
      if (period == _P.custom && custom != null) {
        q['from'] = _ymd(custom!.start);
        q['to'] = _ymd(custom!.end);
      }
      final j = await Api.I.get('/admin/reports', query: q);
      if (!mounted || my != _req) return;
      setState(() {
        data = Map<String, dynamic>.from(j as Map);
        loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || my != _req) return;
      setState(() => loading = false);
      toast(context, e.message);
    }
  }

  void _setPeriod(_P p) {
    setState(() => period = p);
    _load();
  }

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
    if (r != null) {
      setState(() {
        custom = r;
        period = _P.custom;
      });
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget chips() => Wrap(spacing: 8, runSpacing: 6, children: [
          Choice('Minggu ini', period == _P.week, () => _setPeriod(_P.week)),
          Choice('Bulan ini', period == _P.month, () => _setPeriod(_P.month)),
          Choice('Tahun ini', period == _P.year, () => _setPeriod(_P.year)),
          Choice('Pilih tanggal', period == _P.custom, _pickRange),
        ]);
    final d = data;
    if (d == null) {
      return Screen(title: 'Laporan pemasukan', back: true, children: [
        chips(),
        const SizedBox(height: 40),
        if (loading)
          const Center(child: CircularProgressIndicator())
        else
          Center(child: TextButton(onPressed: _load, child: Text('Gagal memuat. Coba lagi', style: t(13, color: C.brown, w: FontWeight.w700)))),
      ]);
    }
    final start = DateTime.parse('${d['start']}');
    final end = DateTime.parse('${d['end']}');
    final pStart = DateTime.parse('${d['prev_start']}');
    final total = _n(d['total']);
    final dp = _n(d['dp']);
    final payoff = _n(d['payoff']);
    final change = d['change'] is num ? _n(d['change']) : null;
    final bTitle = period == _P.week ? 'Per hari' : (period == _P.year ? 'Per bulan' : 'Per minggu');
    final buckets = <(String, int)>[
      for (final b in (d['buckets'] as List).whereType<Map>()) ('${b['label']}', _n(b['income'])),
    ];
    final maxB = buckets.fold<int>(1, (a, b) => b.$2 > a ? b.$2 : a);
    final services = <(String, int)>[
      for (final k in (d['by_kind'] as List).whereType<Map>())
        if (_n(k['income']) > 0) (_kindLabel('${k['kind']}'), _n(k['income'])),
    ];
    final maxS = services.isEmpty ? 1 : services.first.$2;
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
          action: IconButton(
            onPressed: download,
            tooltip: 'Unduh',
            visualDensity: VisualDensity.compact,
            style: IconButton.styleFrom(side: const BorderSide(color: C.brown)),
            icon: const Icon(Icons.file_download_outlined, size: 20, color: C.brown),
          ),
          children: [
            chips(),
            if (loading) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator(minHeight: 2)),
            Padding(padding: const EdgeInsets.fromLTRB(2, 4, 0, 12), child: Text(rangeText, style: t(12.5, color: C.muted))),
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
  }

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
