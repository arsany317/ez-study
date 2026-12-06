import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

/// A random salt for a new account.
String newSalt() {
  final r = Random.secure();
  return List<int>.generate(16, (_) => r.nextInt(256))
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();
}

/// Salted SHA-256 of a password. Cheap, and much better than plain text,
/// but it is not bcrypt or argon2. Good enough while the app keeps its data
/// on the phone; a real backend must hash passwords properly.
String hashPassword(String password, String salt) =>
    sha256.convert(utf8.encode('$salt:$password')).toString();

class AppUser {
  final String email;
  final String phone;
  String name;
  final String role; // 'professor' or 'student'
  String photoPath; // empty = no photo (the initials are shown instead)

  /// Random text added to the password before hashing.
  String salt;

  /// sha256(salt:password). This is what is saved and compared.
  String passwordHash;

  AppUser({
    required this.email,
    required this.phone,
    required String password,
    required this.name,
    required this.role,
    this.photoPath = '',
  })  : salt = newSalt(),
        passwordHash = '' {
    passwordHash = hashPassword(password, salt);
  }

  /// Builds a user from what was saved on the device.
  AppUser.restored({
    required this.email,
    required this.phone,
    required this.name,
    required this.role,
    required this.salt,
    required this.passwordHash,
    this.photoPath = '',
  });

  bool checkPassword(String candidate) =>
      passwordHash.isNotEmpty && hashPassword(candidate, salt) == passwordHash;

  void setPassword(String newPassword) {
    passwordHash = hashPassword(newPassword, salt);
  }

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

/// Temporary accounts. They are saved on the device for now.
class UserStore extends ChangeNotifier {
  /// The password of the two demo accounts (shown on the login screen).
  static const demoPassword = '12345678';

  final List<AppUser> users = [
    AppUser(
      email: 'professor@ez.com',
      phone: '01012345678',
      password: demoPassword,
      name: 'Prof. Ahmed',
      role: 'professor',
    ),
    AppUser(
      email: 'student@ez.com',
      phone: '01123456789',
      password: demoPassword,
      name: 'Sara Ali',
      role: 'student',
    ),
  ];

  AppUser? current; // the logged-in user

  AppUser? login(String email, String password, String role) {
    final e = email.trim().toLowerCase();
    for (final u in users) {
      if (u.email.toLowerCase() == e && u.role == role && u.checkPassword(password)) {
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

  /// True when any account already uses this email (any role).
  bool emailExists(String email) {
    final e = email.trim().toLowerCase();
    return users.any((u) => u.email.toLowerCase() == e);
  }

  /// True when this phone is already used by an account with the same role.
  /// The reset code finds an account by phone + role, so a duplicate would
  /// send the code to the wrong account.
  bool phoneExists(String phone, String role) {
    final p = normalizePhone(phone);
    if (p.isEmpty) return false;
    return users.any((u) => u.role == role && normalizePhone(u.phone) == p);
  }

  /// Creates an account. Returns null on success, or an error message.
  String? register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String role,
  }) {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanName.isEmpty) return 'Enter your full name';
    if (emailExists(cleanEmail)) return 'This email is already registered';
    final cleanPhone = normalizePhone(phone);
    if (phoneExists(cleanPhone, role)) {
      return 'This phone number is already used by another $role account';
    }
    users.add(AppUser(
      email: cleanEmail,
      phone: cleanPhone,
      password: password,
      name: cleanName,
      role: role,
    ));
    notifyListeners();
    return null;
  }

  /// Returns null on success, or an error message.
  String? changePassword(String currentPassword, String newPassword) {
    final u = current;
    if (u == null) return 'You are not logged in';
    if (!u.checkPassword(currentPassword)) return 'Current password is incorrect';
    u.setPassword(newPassword);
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
    u.setPassword(newPassword);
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
