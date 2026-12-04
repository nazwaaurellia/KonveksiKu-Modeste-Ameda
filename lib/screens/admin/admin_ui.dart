import 'package:flutter/material.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'design_review_screen.dart';
import 'order_detail_screen.dart';

/// Buka halaman pesanan di sisi admin (tinjau desain bila masih menunggu desain).
void openAdminOrder(BuildContext context, Order o) =>
    go(context, o.status == St.menungguDesain ? DesignReviewScreen(order: o) : OrderDetailScreen(order: o));

/// Tombol "Simpan" kecil di kanan bilah atas.
Widget saveAction(VoidCallback onTap) => SizedBox(
      height: 34,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: C.brown,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 34),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: const StadiumBorder(),
        ),
        child: Text('Simpan', style: t(12.5, color: Colors.white, w: FontWeight.w700)),
      ),
    );

const kDayLong = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

/// Tanggal pesanan dibuat (dari teks "10 Nov").
DateTime? orderDate(Order o) {
  final p = o.created.split(' ');
  if (p.length != 2) return null;
  final m = kMonths.indexOf(p[1]);
  final d = int.tryParse(p[0]);
  if (m < 0 || d == null) return null;
  final now = DateTime.now();
  var dt = DateTime(now.year, m + 1, d);
  if (dt.isAfter(DateTime(now.year, now.month, now.day).add(const Duration(days: 1)))) dt = DateTime(now.year - 1, m + 1, d);
  return dt;
}

int? parseNum(String s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), ''));

/// Pelanggan yang pernah memesan, dikelompokkan dari daftar pesanan.
Map<String, List<Order>> customersOf(AppStore s) {
  final m = <String, List<Order>>{};
  for (final o in s.orders) {
    (m[o.customer] ??= []).add(o);
  }
  return m;
}

/// Pesanan dengan pembayaran yang belum lunas (DP sudah masuk, sisa masih ada).
List<Order> unpaidOf(AppStore s) => s.orders.where((o) => o.dpPaid > 0 && o.remaining > 0).toList();

/// Satu baris pengaturan: judul + keterangan di kiri, nilai dan panah di kanan.
class SettingRow extends StatelessWidget {
  final String title;
  final String? sub, value;
  final VoidCallback? onTap;
  final bool last, chevron, dense;
  final Widget? trailing, leading;
  const SettingRow(this.title, {this.sub, this.value, this.onTap, this.last = false, this.chevron = true, this.dense = false, this.trailing, this.leading, super.key});
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: dense ? 8 : 14),
          decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: C.sand))),
          child: Row(children: [
            if (leading != null) ...[leading!, const SizedBox(width: 14)],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: t(14, w: FontWeight.w700)),
                if (sub != null) ...[const SizedBox(height: 2), Text(sub!, style: t(12, color: C.muted))],
              ]),
            ),
            if (value != null) Text(value!, style: t(14, w: FontWeight.w800)),
            if (trailing != null) trailing!,
            if (chevron && onTap != null) ...[const SizedBox(width: 6), const Icon(Icons.chevron_right, color: C.muted, size: 20)],
          ]),
        ),
      );
}

/// Tombol garis tepi selebar kartu, mis. "Lihat semua produk ›".
class WideOutBtn extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const WideOutBtn(this.text, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: SizedBox(
          width: double.infinity,
          height: 44,
          child: OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(side: const BorderSide(color: C.brown), shape: const StadiumBorder()),
            child: Text(text, style: t(13, color: C.brown, w: FontWeight.w700)),
          ),
        ),
      );
}

class MutedNote extends StatelessWidget {
  final String text;
  const MutedNote(this.text, {super.key});
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(text, style: t(12.5, color: C.muted).copyWith(height: 1.45)));
}
