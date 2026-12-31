import 'dart:async';

import 'package:flutter/material.dart';


/// Menampilkan identitas NOCT sebentar sambil halaman autentikasi disiapkan.
/// Konten utama tetap dibangun di belakang splash agar sesi tidak terlambat.
class NoctSplashGate extends StatefulWidget {
  const NoctSplashGate({super.key, required this.child});

  final Widget child;

  @override
  State<NoctSplashGate> createState() => _NoctSplashGateState();
}

class _NoctSplashGateState extends State<NoctSplashGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  Timer? _timer;
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.88, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _controller.forward();
    _timer = Timer(const Duration(milliseconds: 1250), () {
      if (mounted) setState(() => _showSplash = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(offstage: _showSplash, child: TickerMode(enabled: !_showSplash, child: widget.child)),
        if (_showSplash)
          Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            body: SafeArea(
              child: Center(
                child: FadeTransition(
                  opacity: _opacity,
                  child: ScaleTransition(
                    scale: _scale,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Icon(Icons.bolt_rounded, color: Theme.of(context).colorScheme.onPrimary, size: 58),
                        ),
                        const SizedBox(height: 18),
                        Text('NOCT', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 5, color: Theme.of(context).colorScheme.onSurface)),
                        const SizedBox(height: 5),
                        Text('BELAJAR  •  OLAHRAGA', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
