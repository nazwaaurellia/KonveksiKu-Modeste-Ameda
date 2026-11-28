import 'package:flutter/material.dart';
import '../../core/shop_info.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

/// Kartu ringkas alamat toko (dipakai di beranda).
class ShopCard extends StatelessWidget {
  const ShopCard({super.key});
  @override
  Widget build(BuildContext context) {
    final open = shopOpenNow();
    return GestureDetector(
      onTap: () => go(context, const ShopScreen()),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFDF6),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: C.ink.withOpacity(.07)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          const _RoundIcon(Icons.location_on_outlined, 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text(kShopName, style: t(15.5, w: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 8),
                Tag(open ? 'Buka' : 'Tutup', open ? C.green : C.gold),
              ]),
              const SizedBox(height: 4),
              Text(kShopAddress, style: t(12.5).copyWith(height: 1.4)),
              const SizedBox(height: 4),
              Text('Setiap hari, $kShopHours', style: t(12, color: C.muted)),
            ]),
          ),
          const Icon(Icons.chevron_right, color: C.muted),
        ]),
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  const _RoundIcon(this.icon, this.size);
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(color: Color(0xFFF1E4C8), shape: BoxShape.circle),
        child: Icon(icon, size: size * .46, color: C.brown),
      );
}

/// Peta sederhana (gambar), ketuk untuk membuka Google Maps.
class _MapPreview extends StatelessWidget {
  final VoidCallback onTap;
  const _MapPreview(this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: 190,
            width: double.infinity,
            child: Stack(children: [
              Positioned.fill(child: CustomPaint(painter: _MapPainter())),
              Center(
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(color: C.brown, shape: BoxShape.circle),
                  child: const Icon(Icons.location_on_outlined, color: Colors.white, size: 24),
                ),
              ),
              Positioned(
                left: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                  child: Text(kShopStreet, style: t(11.5, w: FontWeight.w700)),
                ),
              ),
            ]),
          ),
        ),
      );
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFEDE3CC));
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    final thin = Paint()
      ..color = const Color(0xFFF8F2E2)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    c.drawLine(Offset(0, s.height * .72), Offset(s.width, s.height * .28), road);
    c.drawLine(Offset(s.width * .18, 0), Offset(s.width * .42, s.height), road);
    c.drawLine(Offset(s.width * .62, 0), Offset(s.width * .86, s.height), thin);
    c.drawLine(Offset(0, s.height * .18), Offset(s.width, s.height * .46), thin);
    c.drawLine(Offset(s.width * .5, s.height * .55), Offset(s.width, s.height * .9), thin);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  Future<void> _maps(BuildContext context) async {
    final ok = await openShopInMaps();
    if (!ok && context.mounted) toast(context, 'Tidak bisa membuka Google Maps');
  }

  Future<void> _copy(BuildContext context) async {
    await copyShopAddress();
    if (context.mounted) toast(context, 'Alamat disalin');
  }

  @override
  Widget build(BuildContext context) {
    final open = shopOpenNow();
    return Screen(title: 'Alamat dan jam buka', back: true, children: [
      _MapPreview(() => _maps(context)),
      const SizedBox(height: 16),
      Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const _RoundIcon(Icons.location_on_outlined, 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(kShopName, style: t(16, w: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(kShopAddress, style: t(13).copyWith(height: 1.4)),
              ]),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _maps(context),
                icon: const Icon(Icons.near_me_outlined, size: 18),
                label: Text('Buka di Maps', style: t(13, color: Colors.white, w: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: C.brown,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(0, 44),
                  shape: const StadiumBorder(),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _copy(context),
                icon: const Icon(Icons.copy_outlined, size: 17, color: C.brown),
                label: Text('Salin alamat', style: t(13, color: C.brown, w: FontWeight.w700)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: C.brown),
                  minimumSize: const Size(0, 44),
                  shape: const StadiumBorder(),
                ),
              ),
            ),
          ]),
        ]),
      ),
      Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const _RoundIcon(Icons.schedule, 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Jam buka', style: t(15, w: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('Setiap hari', style: t(12.5, color: C.muted)),
                Text(kShopHours, style: t(12.5, color: C.muted)),
              ]),
            ),
            Tag(open ? 'Buka sekarang' : 'Tutup', open ? C.green : C.gold),
          ]),
          const SizedBox(height: 12),
          Text(shopStatusNote(), style: t(12.5, color: C.brown)),
        ]),
      ),
    ]);
  }
}
