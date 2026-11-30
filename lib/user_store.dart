import 'dart:math';
import 'package:flutter/material.dart';

class AppUser {
  final String email;
  final String phone;
  String password;
  String name;
  final String role; // 'professor' or 'student'
  String photoPath; // empty = no photo (the initials are shown instead)

  AppUser({
    required this.email,
    required this.phone,
    required this.password,
    required this.name,
    required this.role,
    this.photoPath = '',
  });

  String get initials {
    final parts = name.replaceAll('Prof. ', '').trim().split(' ');
    return parts.take(2).map((p) => p.isEmpty ? '' : p[0].toUpperCase()).join();
  }
}

/// Removes spaces and dashes, and turns +20 / 0020 into a leading 0
/// so that +201012345678 and 01012345678 are the same number.
String normalizePhone(String raw) {
  var p = raw.replaceAll(RegExp(r'[\s\-()]'), '');
  if (p.startsWith('+20')) {
    p = '0${p.substring(3)}';
  } else if (p.startsWith('0020')) {
    p = '0${p.substring(4)}';
  }
  return p;
}

/// 01012345678 -> 010*****678
String maskPhone(String phone) {
  final p = normalizePhone(phone);
  if (p.length <= 6) return p;
  return p.substring(0, 3) + '*' * (p.length - 6) + p.substring(p.length - 3);
}

enum CodeResult { ok, wrong, expired, locked }

/// Temporary fake accounts. They will be replaced by Firebase later.
class UserStore extends ChangeNotifier {
  final List<AppUser> users = [
    AppUser(
      email: 'professor@ez.com',
      phone: '01012345678',
      password: '12345678',
      name: 'Prof. Ahmed',
      role: 'professor',
    ),
    AppUser(
      email: 'student@ez.com',
      phone: '01123456789',
      password: '12345678',
      name: 'Sara Ali',
      role: 'student',
    ),
  ];

  AppUser? current; // the logged-in user

  AppUser? login(String email, String password, String role) {
    for (final u in users) {
      if (u.email == email && u.password == password && u.role == role) {
        current = u;
        notifyListeners();
        return u;
      }
    }
    return null;
  }

  void logout() {
    current = null;
    notifyListeners();
  }

  void setPhoto(String path) {
    current?.photoPath = path;
    notifyListeners();
  }

  /// Returns null on success, or an error message.
  String? changePassword(String currentPassword, String newPassword) {
    final u = current;
    if (u == null) return 'You are not logged in';
    if (u.password != currentPassword) return 'Current password is incorrect';
    u.password = newPassword;
    notifyListeners();
    return null;
  }

  // ------------------------------------------------------------------
  // Forgot password (phone verification)
  // ------------------------------------------------------------------

  static const _maxAttempts = 3;
  static const _codeLifetime = Duration(minutes: 5);

  AppUser? _resetUser;
  String? _code;
  DateTime? _expires;
  int _attempts = 0;
  bool _verified = false;

  int get attemptsLeft => _maxAttempts - _attempts;

  AppUser? findByPhone(String phone, String role) {
    final p = normalizePhone(phone);
    for (final u in users) {
      if (u.role == role && normalizePhone(u.phone) == p) return u;
    }
    return null;
  }

  /// Creates a new 4-digit code. In the real app it is sent by SMS.
  /// For now it is returned so the screen can show it as a "fake SMS".
  String sendResetCode(AppUser user) {
    _resetUser = user;
    _code = Random.secure().nextInt(10000).toString().padLeft(4, '0');
    _expires = DateTime.now().add(_codeLifetime);
    _attempts = 0;
    _verified = false;
    return _code!;
  }

  CodeResult verifyResetCode(String code) {
    if (_resetUser == null || _code == null) return CodeResult.expired;
    if (_expires != null && DateTime.now().isAfter(_expires!)) {
      return CodeResult.expired;
    }
    if (_attempts >= _maxAttempts) return CodeResult.locked;
    if (code == _code) {
      _verified = true;
      return CodeResult.ok;
    }
    _attempts++;
    return _attempts >= _maxAttempts ? CodeResult.locked : CodeResult.wrong;
  }

  /// Returns null on success, or an error message.
  String? resetPassword(String newPassword) {
    final u = _resetUser;
    if (u == null || !_verified) return 'Please verify your phone number first.';
    u.password = newPassword;
    cancelReset();
    notifyListeners();
    return null;
  }

  void cancelReset() {
    _resetUser = null;
    _code = null;
    _expires = null;
    _attempts = 0;
    _verified = false;
  }
}

final userStore = UserStore();