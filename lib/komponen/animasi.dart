import 'dart:async';

import 'package:flutter/material.dart';

/// Tinggi header hijau di Beranda.
/// Dipakai juga oleh halaman login supaya animasi peralihan berhenti
/// TEPAT di posisi yang sama dengan header Beranda (tanpa lompatan).
/// Rinciannya: 20 (atas) + 52 (logo) + 20 + 52 (tombol) + 28 (bawah) = 172
double tinggiHeaderBeranda(BuildContext context) =>
    MediaQuery.of(context).padding.top + 172;

/// Membuat isi "muncul" satu per satu: memudar masuk sambil naik pelan.
/// `urutan` makin besar = muncul makin belakangan (efek bertahap).
class MunculBertahap extends StatefulWidget {
  final Widget anak;
  final int urutan;
  final Duration tundaAwal;
  const MunculBertahap({
    super.key,
    required this.anak,
    this.urutan = 0,
    this.tundaAwal = const Duration(milliseconds: 120),
  });

  @override
  State<MunculBertahap> createState() => _MunculBertahapState();
}

class _MunculBertahapState extends State<MunculBertahap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final Animation<double> _kurva =
      CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  late final Animation<Offset> _geser = Tween<Offset>(
    begin: const Offset(0, 0.18),
    end: Offset.zero,
  ).animate(_kurva);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(
      widget.tundaAwal + Duration(milliseconds: 90 * widget.urutan),
      () {
        if (mounted) _c.forward();
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _kurva,
      child: SlideTransition(position: _geser, child: widget.anak),
    );
  }
}

/// Angka yang berhitung naik dari nol (dan beranimasi lagi saat nilainya berubah).
class AngkaBerhitung extends StatelessWidget {
  final int nilai;
  final TextStyle? gaya;
  const AngkaBerhitung({super.key, required this.nilai, this.gaya});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: nilai.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => Text('${v.round()}', style: gaya),
    );
  }
}
