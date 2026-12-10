import 'api.dart';
import 'store.dart';

/// Angka ringkasan beranda admin dari server (pemasukan bulan ini, perubahan, per minggu, sisa tagihan).
class ReportSync {
  static Future<void> loadDashboard() async {
    final j = await Api.I.get('/admin/dashboard');
    if (j is Map) {
      AppStore.I.dash = Map<String, dynamic>.from(j);
      AppStore.I.refresh();
    }
  }
}
