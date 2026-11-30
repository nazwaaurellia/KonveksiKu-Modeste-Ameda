import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Jam buka satu hari (dalam menit sejak 00.00).
class DayHours {
  bool open;
  int openMin, closeMin;
  DayHours({this.open = true, this.openMin = 420, this.closeMin = 1020});
  DayHours copy() => DayHours(open: open, openMin: openMin, closeMin: closeMin);
}

/// Data toko yang diatur admin dan dilihat pelanggan.
class ShopSettings {
  String name = 'Modeste Ameda';
  String address = 'Jl. Yos Sudarso No. 79A, Marengan Daya, Sumenep';
  bool sameEveryDay = true;
  int openMin = 420; // 07.00
  int closeMin = 1020; // 17.00
  /// Senin (indeks 0) sampai Minggu (indeks 6), dipakai jika "Sama setiap hari" mati.
  final List<DayHours> days = List.generate(7, (_) => DayHours());
  bool tempClosed = false;

  DayHours hoursFor(DateTime d) =>
      sameEveryDay ? DayHours(open: true, openMin: openMin, closeMin: closeMin) : days[d.weekday - 1];
}

final kShop = ShopSettings();

const kDayNames = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

String fmtMin(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}.${(m % 60).toString().padLeft(2, '0')}';

String get kShopName => kShop.name;
String get kShopAddress => kShop.address;

/// Teks jam buka untuk hari ini, mis. "07.00 – 17.00" atau "Tutup".
String shopHoursToday({DateTime? now, ShopSettings? s}) {
  final h = (s ?? kShop).hoursFor(now ?? DateTime.now());
  return h.open ? '${fmtMin(h.openMin)} – ${fmtMin(h.closeMin)}' : 'Tutup';
}

/// Baris jam di kartu pelanggan, mis. "Setiap hari, 07.00 – 17.00".
String shopHoursLine({DateTime? now, ShopSettings? s}) =>
    (s ?? kShop).sameEveryDay ? 'Setiap hari, ${shopHoursToday(now: now, s: s)}' : 'Hari ini, ${shopHoursToday(now: now, s: s)}';

bool shopOpenNow({DateTime? now, ShopSettings? s}) {
  final st = s ?? kShop;
  if (st.tempClosed) return false;
  final n = now ?? DateTime.now();
  final h = st.hoursFor(n);
  final m = n.hour * 60 + n.minute;
  return h.open && m >= h.openMin && m < h.closeMin;
}

/// Label status: Buka / Tutup sementara / Tutup.
String shopStatusLabel({DateTime? now, ShopSettings? s}) =>
    (s ?? kShop).tempClosed ? 'Tutup sementara' : (shopOpenNow(now: now, s: s) ? 'Buka' : 'Tutup');

/// Keterangan di bawah status buka/tutup.
String shopStatusNote({DateTime? now, ShopSettings? s}) {
  final st = s ?? kShop;
  if (st.tempClosed) return 'Toko sedang tutup sementara. Mohon tunda antar barang.';
  final n = now ?? DateTime.now();
  final h = st.hoursFor(n);
  final m = n.hour * 60 + n.minute;
  if (h.open && m >= h.openMin && m < h.closeMin) return 'Tutup pukul ${fmtMin(h.closeMin)} hari ini.';
  if (h.open && m < h.openMin) return 'Buka pukul ${fmtMin(h.openMin)} hari ini.';
  return 'Buka kembali besok.';
}

Future<void> copyShopAddress() => Clipboard.setData(ClipboardData(text: kShop.address));

/// Buka lokasi toko di Google Maps (aplikasi atau peramban).
Future<bool> openShopInMaps() async {
  final uri = Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '${kShop.name}, ${kShop.address}'});
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
