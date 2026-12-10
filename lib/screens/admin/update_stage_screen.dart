import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/files.dart';
import '../../core/order_sync.dart';
import '../../core/order_ui.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

/// Update tahap pesanan, foto progress, dan catatan untuk pelanggan.
class UpdateStageScreen extends StatefulWidget {
  final Order order;
  final int? initial; // tahap yang langsung dipilih
  const UpdateStageScreen(this.order, {this.initial, super.key});
  @override
  State<UpdateStageScreen> createState() => _UpdateStageScreenState();
}

class _UpdateStageScreenState extends State<UpdateStageScreen> {
  Order get o => widget.order;
  late final int cur = o.step; // tahap yang sedang berjalan (indeks)
  late int target = (widget.initial ?? cur).clamp(0, o.stepCount - 1).toInt();
  final Map<int, List<Uint8List>> fresh = {}; // foto baru per tahap
  String note = '';
  bool notify = true;

  Future<void> _addPhoto() async {
    final f = await pickFile(image: true);
    if (f?.bytes != null) setState(() => (fresh[target] ??= []).add(f!.bytes!));
  }

  Future<void> _save() async {
    try {
      await OrderSync.addPhotos(o, fresh, notify: notify);
      final moved = target != cur.clamp(0, o.stepCount - 1);
      if (moved || note.trim().isNotEmpty) await OrderSync.setStage(o, target, note: note, notify: notify);
      if (!mounted) return;
      toast(context, notify ? '${o.customer} menerima update' : 'Update disimpan');
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Widget _row(int i, {required bool last}) {
    final done = i < cur;
    final selected = i == target;
    final isCur = i == cur;
    final canPick = i >= 2; // dua tahap pertama (pesanan, DP) tidak bisa diubah di sini
    final title = o.steps[i];
    final Widget mark = done
        ? Container(
            width: 26,
            height: 26,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(shape: BoxShape.circle, border: selected ? Border.all(color: C.brown, width: 2) : null),
            child: Container(
              decoration: const BoxDecoration(color: C.green, shape: BoxShape.circle),
              child: const Icon(Icons.check, size: 14, color: Colors.white),
            ),
          )
        : Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: selected ? C.brown : const Color(0xFFD9C9A3), width: selected ? 2.2 : 1.8)),
            child: (selected || isCur) ? Center(child: Container(width: 10, height: 10, decoration: BoxDecoration(color: selected ? C.brown : const Color(0xFFB88A3A), shape: BoxShape.circle))) : null,
          );
    return InkWell(
      onTap: canPick ? () => setState(() => target = i) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: C.sand))),
        child: Row(children: [
          mark,
          const SizedBox(width: 14),
          Expanded(child: Text(title, style: t(14.5, w: (done && !selected) ? FontWeight.w600 : FontWeight.w800, color: (done && !selected) ? C.muted : C.ink))),
          if (isCur && o.status != St.diambil)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(color: const Color(0xFFF1DFB5), borderRadius: BorderRadius.circular(12)),
              child: Text('Sekarang', style: t(11.5, color: C.brown, w: FontWeight.w800)),
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final n = o.stepCount;
    final doneAfter = target >= n - 2 ? n - 1 : target;
    final photos = [...(o.photosByStage[target] ?? const <Uint8List>[]), ...(fresh[target] ?? const <Uint8List>[])];
    return Screen(
      title: 'Update tahap',
      back: true,
      action: Text('#${o.id}', style: t(12.5, color: C.muted)),
      bottom: Btn('Simpan & kirim update', _save),
      children: [
        const SectionRow('Pilih tahap baru'),
        Box(child: Column(children: [for (var i = 0; i < n; i++) _row(i, last: i == n - 1)])),
        SectionRow('Foto progress · ${o.steps[target]}'),
        SizedBox(
          height: 96,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final p in photos)
              Container(
                width: 96,
                margin: const EdgeInsets.only(right: 12),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(color: const Color(0xFFE6D5AE), borderRadius: BorderRadius.circular(16)),
                child: Image.memory(p, fit: BoxFit.cover),
              ),
            GestureDetector(
              onTap: _addPhoto,
              child: Container(
                width: 96,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFD8B97A))),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.add, color: C.brown),
                  const SizedBox(height: 4),
                  Text('Tambah', style: t(12.5, color: C.brown, w: FontWeight.w800)),
                ]),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        Text('Foto akan muncul di tahap ${o.steps[target]} pada halaman Lacak pelanggan.', style: t(12.5, color: C.muted).copyWith(height: 1.4)),
        const SectionRow('Catatan untuk pelanggan (opsional)'),
        NoteField('Mis. bordir selesai, silakan dicek', note, (v) => note = v),
        const SizedBox(height: 14),
        ToggleCard('Kirim notifikasi ke pelanggan', '${o.customer} akan menerima pemberitahuan', notify, (v) => setState(() => notify = v)),
        const SectionRow('Tampilan di pelanggan'),
        Box(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(o.title, style: t(16, w: FontWeight.w800))),
              Tag(o.steps[target], target >= n - 2 ? C.green : C.gold),
            ]),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: doneAfter / n, minHeight: 6, color: C.green, backgroundColor: C.sand),
            ),
            const SizedBox(height: 10),
            Text('$doneAfter dari $n tahap selesai', style: t(12.5, color: C.muted)),
          ]),
        ),
      ],
    );
  }
}
