import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Blocks screenshots and screen recording (Android FLAG_SECURE).
/// The native side is in android/app/src/main/kotlin/.../MainActivity.kt.
class SecureScreen {
  static const _channel = MethodChannel('ez_study/secure_screen');
  static int _users = 0; // how many screens currently need protection

  static Future<void> enable() async {
    _users++;
    try {
      await _channel.invokeMethod('enable');
    } catch (_) {
      // The native code is missing (or this is not Android): nothing to block.
    }
  }

  static Future<void> disable() async {
    if (_users > 0) _users--;
    if (_users > 0) return;
    try {
      await _channel.invokeMethod('disable');
    } catch (_) {}
  }
}

/// Wrap a screen with this to block screenshots while it is open.
class SecureScreenGuard extends StatefulWidget {
  final Widget child;
  const SecureScreenGuard({super.key, required this.child});

  @override
  State<SecureScreenGuard> createState() => _SecureScreenGuardState();
}

class _SecureScreenGuardState extends State<SecureScreenGuard> {
  @override
  void initState() {
    super.initState();
    SecureScreen.enable();
  }

  @override
  void dispose() {
    SecureScreen.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}