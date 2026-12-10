import 'package:flutter/material.dart';
import '../../core/files.dart';
import '../../core/api.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/login_screen.dart';
import 'admin_chat_screen.dart';
import 'admin_ui.dart';
import 'customers_screen.dart';
import 'fabric_need_screen.dart';
import 'payment_settings_screen.dart';
import 'price_settings_screen.dart';
import 'receivable_screen.dart';
import 'report_screen.dart';
import 'shop_settings_screen.dart';

class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({super.key});

  Widget _item(IconData icon, String title, String sub, VoidCallback onTap, {int badge = 0, bool last = false, Widget? lead}) => SettingRow(
        title,
        sub: sub,
        onTap: onTap,
        last: last,
        leading: lead ?? Icon(icon, size: 22, color: C.brown),
        trailing: badge > 0
            ? Container(
                margin: const EdgeInsets.only(right: 2),
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: C.red, shape: BoxShape.circle),
                child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
              )
            : null,
      );

  @override
  Widget build(BuildContext context) => Live((context, s) {
        final unpaid = unpaidOf(s).length;
        return Screen(title: 'Admin', back: true, children: [
          Box(
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: const Color(0xFFE6D7B5))),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/logo_mark.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Center(child: Text('MA', style: TextStyle(color: C.brown, fontWeight: FontWeight.w800))),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Admin', style: t(15, w: FontWeight.w800)),
                  Text('Pemilik', style: t(12, color: C.muted)),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: const Color(0xFFF1DFB5), borderRadius: BorderRadius.circular(8)),
                child: const Text('ADMIN', style: TextStyle(color: C.brown, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: .8)),
              ),
            ]),
          ),
          const _Cap('Kelola'),
          Box(
            child: Column(children: [
              _item(Icons.groups_outlined, 'Pelanggan', 'Daftar dan riwayat pesanan', () => go(context, const CustomersScreen())),
              _item(Icons.bar_chart_rounded, 'Laporan', 'Pendapatan dan jumlah pesanan', () => go(context, const ReportScreen())),
              _item(Icons.account_balance_wallet_outlined, 'Tagihan belum lunas', 'Sisa tagihan yang masih terbuka',
                  () => go(context, const ReceivableScreen()), badge: unpaid, last: true),
            ]),
          ),
          const _Cap('Pengaturan toko'),
          Box(
            child: Column(children: [
              _item(Icons.sell_outlined, 'Atur harga', 'Ongkos jahit, bahan, dan bordir', () => go(context, const PriceSettingsScreen())),
              _item(Icons.straighten, 'Kebutuhan ukuran', 'Berapa meter kain tiap ukuran', () => go(context, const FabricNeedScreen())),
              _item(Icons.credit_card_outlined, 'Metode pembayaran', 'BRI, QRIS, dan e-wallet', () => go(context, const PaymentSettingsScreen())),
              _item(Icons.storefront_outlined, 'Alamat dan jam buka', 'Untuk antar barang dan jadwal', () => go(context, const ShopSettingsScreen()),
                  last: true),
            ]),
          ),
          const _Cap('Tim'),
          Box(
            child: _item(Icons.chat_bubble_outline, 'Chat', 'Chat dengan pelanggan', () => go(context, const AdminChatListScreen()),
                badge: s.adminChatUnread, last: true, lead: const ChatIcon(size: 22)),
          ),
          const SizedBox(height: 4),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: () async {
                  await Api.I.logout();
                  if (context.mounted) goReplaceAll(context, const LoginScreen());
                },
                  icon: const Icon(Icons.logout, size: 19, color: C.red),
                  label: Text('Keluar', style: t(13.5, color: C.red, w: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: C.red, width: 1.2), shape: const StadiumBorder()),
                ),
              ),
            ),
          ),
        ]);
      });
}

/// Judul kelompok menu yang rapat dengan kartu di bawahnya.
class _Cap extends StatelessWidget {
  final String text;
  const _Cap(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 12, 0, 8),
        child: Text(text.toUpperCase(), style: t(11, color: C.brown, w: FontWeight.w800).copyWith(letterSpacing: 1.2)),
      );
}
