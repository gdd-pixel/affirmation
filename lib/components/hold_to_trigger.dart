import 'dart:async';

import 'package:flutter/material.dart';

/// Déclenche [onTrigger] quand le doigt reste posé sur [child] pendant
/// [duration] (gestes secrets). Ne gêne pas les gestes de [child] : un
/// simple toucher reste un toucher.
class HoldToTrigger extends StatefulWidget {
  const HoldToTrigger({
    super.key,
    this.duration = const Duration(seconds: 3),
    required this.onTrigger,
    required this.child,
  });

  final Duration duration;
  final VoidCallback onTrigger;
  final Widget child;

  @override
  State<HoldToTrigger> createState() => _HoldToTriggerState();
}

class _HoldToTriggerState extends State<HoldToTrigger> {
  Timer? _timer;

  void _cancel() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) {
          _cancel();
          _timer = Timer(widget.duration, widget.onTrigger);
        },
        onPointerUp: (_) => _cancel(),
        onPointerCancel: (_) => _cancel(),
        child: widget.child,
      );
}
