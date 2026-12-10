import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/chat_sync.dart';
import '../../core/notif_sync.dart';
import '../../core/order_sync.dart';
import '../../core/report_sync.dart';
import '../../core/shell.dart';
import '../../core/stock_sync.dart';
import 'admin_profile_screen.dart';
import 'dashboard_screen.dart';
import 'order_list_screen.dart';
import 'stock_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Ambil pesanan terbaru dari server tiap 20 detik (pesanan dan bukti bayar baru dari pelanggan).
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      OrderSync.loadAll().catchError((_) {});
      StockSync.load().catchError((_) {});
      ChatSync.loadAdmin().catchError((_) {});
      NotifSync.load().catchError((_) {});
      ReportSync.loadDashboard().catchError((_) {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Shell(
        const [DashboardScreen(), OrderListScreen(), StockScreen(), AdminProfileScreen()],
        const [
          (Icons.home_outlined, 'Beranda'),
          (Icons.receipt_long_outlined, 'Pesanan'),
          (Icons.inventory_2_outlined, 'Stok'),
          (Icons.person_outline, 'Akun'),
        ],
      );
}
