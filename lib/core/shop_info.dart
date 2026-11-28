import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Data toko. Ubah di sini jika alamat atau jam buka berganti.
const kShopName = 'Modeste Ameda';
const kShopAddress = 'Jl. Yos Sudarso No. 79A, Marengan Daya, Sumenep';
const kShopStreet = 'Jl. Yos Sudarso';
const kShopHours = '07.00 – 17.00';
const kOpenHour = 7;
const kCloseHour = 17;

bool shopOpenNow([DateTime? now]) {
  final h = (now ?? DateTime.now()).hour;
  return h >= kOpenHour && h < kCloseHour;
}

/// Keterangan di bawah status buka/tutup.
String shopStatusNote([DateTime? now]) {
  final h = (now ?? DateTime.now()).hour;
  if (h >= kOpenHour && h < kCloseHour) return 'Tutup pukul 17.00 hari ini.';
  if (h < kOpenHour) return 'Buka pukul 07.00 hari ini.';
  return 'Buka kembali besok pukul 07.00.';
}

Future<void> copyShopAddress() => Clipboard.setData(const ClipboardData(text: kShopAddress));

/// Buka lokasi toko di Google Maps (aplikasi atau peramban).
Future<bool> openShopInMaps() async {
  final uri = Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '$kShopName, $kShopAddress'});
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
