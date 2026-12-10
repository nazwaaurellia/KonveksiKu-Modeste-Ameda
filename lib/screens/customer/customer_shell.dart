import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/chat_sync.dart';
import '../../core/notif_sync.dart';
import '../../core/order_sync.dart';
import '../../core/shell.dart';
import 'choose_service_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'track_screen.dart';

class CustomerShell extends StatefulWidget {
  final int initial;
  const CustomerShell({this.initial = 0, super.key});
  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Notifikasi, balasan admin, dan perubahan status pesanan muncul tanpa masuk ulang.
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      NotifSync.load().catchError((_) {});
      ChatSync.loadMine().catchError((_) {});
      OrderSync.loadMine().catchError((_) {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Shell(
        const [HomeScreen(), ChooseServiceScreen(), TrackScreen(), ProfileScreen()],
        const [
          (Icons.home_outlined, 'Beranda'),
          (Icons.receipt_long_outlined, 'Pesan'),
          (Icons.place_outlined, 'Lacak'),
          (Icons.person_outline, 'Akun'),
        ],
        initial: widget.initial,
      );
}
