import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/chat_sync.dart';
import '../../core/files.dart';
import '../../core/shop_info.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

/// Tautan "Butuh bantuan? Chat admin".
class HelpLink extends StatelessWidget {
  final Order? order;
  const HelpLink({this.order, super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: InkWell(
          onTap: () => go(context, ChatScreen(order: order)),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const ChatIcon(size: 18),
              const SizedBox(width: 8),
              Text('Butuh bantuan? ', style: t(13, color: C.brown, w: FontWeight.w600)),
              Text('Chat admin',
                  style: t(13, color: C.brown, w: FontWeight.w800).copyWith(decoration: TextDecoration.underline)),
            ]),
          ),
        ),
      );
}

/// Chat pelanggan <-> admin. Pelanggan memakai ChatScreen(); admin memakai
/// ChatScreen(asAdmin: true, customer: nama). Pesan tersimpan di AppStore dan dilihat kedua sisi.
class ChatScreen extends StatefulWidget {
  final Order? order;
  final bool asAdmin;
  final String? customer;
  const ChatScreen({this.order, this.asAdmin = false, this.customer, super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final input = TextEditingController();
  final scroll = ScrollController();
  Timer? _poll;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _reload();
    // Pesan baru dari lawan bicara muncul tanpa membuka ulang halaman.
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _reload());
  }

  void _reload() => ChatSync.refreshThread(_who, asAdmin: widget.asAdmin).catchError((_) {});

  String get _who => widget.asAdmin ? widget.customer! : AppStore.I.userName;

  String _hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';

  void _toEnd() => Future.delayed(const Duration(milliseconds: 100), () {
        if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent + 80, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      });

  Future<void> _post({String text = '', String? fileName, Uint8List? bytes}) async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      await ChatSync.send(_who, asAdmin: widget.asAdmin, text: text, order: widget.order, fileName: fileName, fileBytes: bytes);
      _toEnd();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _send([String? text]) async {
    final v = (text ?? input.text).trim();
    if (v.isEmpty) return;
    input.clear();
    await _post(text: v);
  }

  Future<void> _attach() async {
    final f = await pickFile();
    if (f == null || f.bytes == null) return;
    await _post(fileName: f.name, bytes: f.bytes);
  }

  @override
  void dispose() {
    _poll?.cancel();
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  Widget _header() => Container(
        padding: const EdgeInsets.fromLTRB(4, 6, 16, 6),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: C.ink.withOpacity(.08)))),
        child: Row(children: [
          IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_ios_new, size: 22)),
          if (widget.asAdmin)
            CircleAvatar(
              radius: 22,
              backgroundColor: const Color(0xFFF1E4C8),
              child: Text(_who[0].toUpperCase(), style: t(17, color: C.brown, w: FontWeight.w800)),
            )
          else
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: const Color(0xFFE6D7B5))),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/logo_mark.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Center(child: Text('MA', style: TextStyle(color: C.brown, fontWeight: FontWeight.w800))),
                ),
              ),
            ),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.asAdmin ? _who : kShopName, style: t(16, w: FontWeight.w800)),
            Text(widget.asAdmin ? 'Pelanggan' : 'Online', style: t(12, color: widget.asAdmin ? C.muted : C.green, w: FontWeight.w700)),
          ]),
        ]),
      );

  @override
  Widget build(BuildContext context) => Live((context, s) {
        final msgs = s.threadOf(_who);
        // Pesan dari lawan bicara dianggap terbaca saat halaman ini terbuka.
        if (s.unreadChat(_who, asAdmin: widget.asAdmin) > 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) => ChatSync.markRead(_who, asAdmin: widget.asAdmin));
        }
        final o = widget.order;
        final quick = widget.asAdmin
            ? ['Pesanan sedang diproses', 'Silakan kirim ulang bukti', 'Pesanan siap diambil']
            : ['Kapan selesai?', 'Ubah desain', 'Masalah pembayaran'];
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(children: [
                  _header(),
                  Expanded(
                    child: ListView(
                      controller: scroll,
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      children: [
                        if (o != null)
                          Box(
                            child: Row(children: [
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(o.title, style: t(14, w: FontWeight.w800)),
                                  Text('#${o.id} · ${o.qty} pcs', style: t(11, color: C.muted)),
                                ]),
                              ),
                              Tag(o.label),
                              const SizedBox(width: 6),
                              const Icon(Icons.chevron_right, color: C.ink),
                            ]),
                          ),
                        if (msgs.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 60),
                            child: Text(
                              widget.asAdmin ? 'Belum ada pesan dengan $_who.\nTulis pesan atau pilih balasan cepat di bawah.' : 'Belum ada pesan.\nTulis pesan atau pilih pertanyaan cepat di bawah.',
                              textAlign: TextAlign.center,
                              style: t(13, color: C.muted).copyWith(height: 1.5),
                            ),
                          )
                        else
                          Center(
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 10),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(color: C.sand, borderRadius: BorderRadius.circular(12)),
                              child: Text('Hari ini', style: t(11, w: FontWeight.w700)),
                            ),
                          ),
                        for (final m in msgs) _Bubble(m, me: widget.asAdmin ? m.fromAdmin : !m.fromAdmin, time: _hm(m.at)),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 54,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      children: [
                        for (final x in quick)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: OutlinedButton(
                              onPressed: () => _send(x),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: C.brown),
                                shape: const StadiumBorder(),
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                              ),
                              child: Text(x, style: t(12, color: C.brown, w: FontWeight.w700)),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Row(children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(color: C.sand, shape: BoxShape.circle),
                        child: IconButton(onPressed: _attach, icon: const Icon(Icons.attach_file, color: C.brown, size: 22)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: input,
                          onSubmitted: (_) => _send(),
                          style: t(13),
                          decoration: InputDecoration(
                            hintText: 'Tulis pesan...',
                            hintStyle: t(13, color: C.muted),
                            filled: true,
                            fillColor: Colors.white,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: Color(0xFFE6D7B5))),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: C.brown)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(color: C.brown, shape: BoxShape.circle),
                        child: IconButton(onPressed: _send, icon: const Icon(Icons.send_outlined, color: Colors.white, size: 20)),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        );
      });
}

class _Bubble extends StatelessWidget {
  final ChatMsg m;
  final bool me;
  final String time;
  const _Bubble(this.m, {required this.me, required this.time});
  @override
  Widget build(BuildContext context) => Align(
        alignment: me ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.72),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(color: me ? C.brown : Colors.white, borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (m.fileName != null)
              m.isImage
                  ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(m.fileBytes!, width: 200, fit: BoxFit.cover))
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.insert_drive_file_outlined, size: 20, color: me ? Colors.white : C.brown),
                      const SizedBox(width: 8),
                      Flexible(child: Text(m.fileName!, style: t(13, color: me ? Colors.white : C.ink, w: FontWeight.w600))),
                    ]),
            if (m.text.isNotEmpty) Text(m.text, style: t(14, color: me ? Colors.white : C.ink, w: me ? FontWeight.w600 : FontWeight.w500)),
            const SizedBox(height: 4),
            Text(time, style: t(11, color: me ? Colors.white70 : C.muted)),
          ]),
        ),
      );
}
