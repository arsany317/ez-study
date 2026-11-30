import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'user_store.dart';

/// Three steps: 1) phone number  2) 4-digit code  3) new password.
/// Pops with the account's email when the password was updated.
class ForgotPasswordScreen extends StatefulWidget {
  final String role; // 'professor' or 'student'
  const ForgotPasswordScreen({super.key, required this.role});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _phoneForm = GlobalKey<FormState>();
  final _codeForm = GlobalKey<FormState>();
  final _passForm = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _code = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  int _step = 0; // 0 = phone, 1 = code, 2 = new password
  bool _loading = false;
  bool _showPass = false;
  bool _canRequestNew = false; // true when the code expired or was locked
  String? _error;
  AppUser? _user;
  int _seconds = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _code.dispose();
    _new.dispose();
    _confirm.dispose();
    userStore.cancelReset();
    super.dispose();
  }

  // ---------------------------------------------------------------- helpers

  void _startTimer() {
    _timer?.cancel();
    setState(() => _seconds = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        if (_seconds > 0) _seconds--;
        if (_seconds == 0) t.cancel();
      });
    });
  }

  /// Fake SMS. In the real app the code arrives on the phone.
  Future<void> _showFakeSms(String code) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.sms_outlined, size: 36),
        title: const Text('Simulated SMS'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Your EZ-Study verification code is'),
            const SizedBox(height: 12),
            Text(
              code,
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                letterSpacing: 8,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Demo only. In the real app this code is sent by SMS.',
              textAlign: TextAlign.center,
              style: Theme.of(dialogContext).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- actions

  Future<void> _sendCode() async {
    if (!_phoneForm.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    await Future.delayed(const Duration(milliseconds: 800)); // fake network
    if (!mounted) return;

    final user = userStore.findByPhone(_phone.text, widget.role);
    if (user == null) {
      setState(() {
        _loading = false;
        _error = 'No ${widget.role} account uses this phone number.';
      });
      return;
    }

    final code = userStore.sendResetCode(user);
    setState(() {
      _user = user;
      _loading = false;
      _step = 1;
      _canRequestNew = false;
      _code.clear();
    });
    _startTimer();
    await _showFakeSms(code);
  }

  Future<void> _resend() async {
    final code = userStore.sendResetCode(_user!);
    setState(() {
      _error = null;
      _canRequestNew = false;
      _code.clear();
    });
    _startTimer();
    await _showFakeSms(code);
  }

  void _verify() {
    if (!_codeForm.currentState!.validate()) return;

    switch (userStore.verifyResetCode(_code.text)) {
      case CodeResult.ok:
        _timer?.cancel();
        setState(() {
          _step = 2;
          _error = null;
        });
      case CodeResult.wrong:
        setState(() => _error = 'Wrong code. ${userStore.attemptsLeft} attempt(s) left.');
        _code.clear();
      case CodeResult.expired:
        setState(() {
          _error = 'This code has expired. Request a new one.';
          _canRequestNew = true;
        });
      case CodeResult.locked:
        setState(() {
          _error = 'Too many wrong attempts. Request a new code.';
          _canRequestNew = true;
        });
        _code.clear();
    }
  }

  Future<void> _savePassword() async {
    if (!_passForm.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    await Future.delayed(const Duration(milliseconds: 600)); // fake network
    final error = userStore.resetPassword(_new.text);
    if (!mounted) return;

    if (error != null) {
      setState(() {
        _loading = false;
        _error = error;
      });
      return;
    }
    Navigator.pop(context, _user!.email);
  }

  // ---------------------------------------------------------------- widgets

  Widget _errorText() => _error == null
      ? const SizedBox.shrink()
      : Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(
      _error!,
      textAlign: TextAlign.center,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );

  Widget _loadingOrText(String text) => _loading
      ? const SizedBox(
    width: 22,
    height: 22,
    child: CircularProgressIndicator(strokeWidth: 2),
  )
      : Text(text);

  Widget _header(IconData icon, String title, String subtitle) => Column(
    children: [
      Icon(icon, size: 64, color: Theme.of(context).colorScheme.primary),
      const SizedBox(height: 16),
      Text(
        title,
        textAlign: TextAlign.center,
        style: Theme.of(context)
            .textTheme
            .headlineSmall
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      Text(subtitle, textAlign: TextAlign.center),
      const SizedBox(height: 28),
    ],
  );

  Widget _phoneStep() {
    return Form(
      key: _phoneForm,
      child: Column(
        children: [
          _header(
            Icons.lock_reset,
            'Forgot your password?',
            'Enter the phone number linked to your account. '
                "We'll send you a 4-digit code.",
          ),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            autofocus: true,
            onFieldSubmitted: (_) => _sendCode(),
            decoration: const InputDecoration(
              labelText: 'Phone number',
              hintText: '01xxxxxxxxx',
              prefixIcon: Icon(Icons.phone_outlined),
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              final t = (v ?? '').replaceAll(RegExp(r'[\s\-()]'), '');
              if (t.isEmpty) return 'Enter your phone number';
              if (!RegExp(r'^\+?\d{9,15}$').hasMatch(t)) return 'Enter a valid phone number';
              return null;
            },
          ),
          _errorText(),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _loading ? null : _sendCode,
              child: _loadingOrText('Send code'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _codeStep() {
    final canResend = _seconds == 0 || _canRequestNew;
    return Form(
      key: _codeForm,
      child: Column(
        children: [
          _header(
            Icons.sms_outlined,
            'Enter the code',
            'We sent a 4-digit code to ${maskPhone(_user!.phone)}',
          ),
          TextFormField(
            controller: _code,
            autofocus: true,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 12),
            onFieldSubmitted: (_) => _verify(),
            decoration: const InputDecoration(
              hintText: '----',
              border: OutlineInputBorder(),
            ),
            validator: (v) =>
            (v == null || v.length != 4) ? 'Enter the 4-digit code' : null,
          ),
          _errorText(),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _canRequestNew ? null : _verify,
              child: const Text('Verify'),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: canResend ? _resend : null,
            child: Text(canResend ? 'Resend code' : 'Resend code in ${_seconds}s'),
          ),
          TextButton(
            onPressed: () {
              _timer?.cancel();
              setState(() {
                _step = 0;
                _error = null;
              });
            },
            child: const Text('Wrong number? Change it'),
          ),
        ],
      ),
    );
  }

  InputDecoration _passDecoration(String label, {String? helper}) => InputDecoration(
    labelText: label,
    helperText: helper,
    prefixIcon: const Icon(Icons.lock_outline),
    border: const OutlineInputBorder(),
    suffixIcon: IconButton(
      tooltip: _showPass ? 'Hide' : 'Show',
      icon: Icon(_showPass ? Icons.visibility : Icons.visibility_off),
      onPressed: () => setState(() => _showPass = !_showPass),
    ),
  );

  Widget _passwordStep() {
    return Form(
      key: _passForm,
      child: Column(
        children: [
          _header(
            Icons.password,
            'Create a new password',
            'Your phone number is verified. '
                'Choose a new password for your account.',
          ),
          TextFormField(
            controller: _new,
            obscureText: !_showPass,
            autofocus: true,
            decoration: _passDecoration('New password', helper: 'At least 8 characters'),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Enter a new password';
              if (v.length < 8) return 'At least 8 characters';
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _confirm,
            obscureText: !_showPass,
            onFieldSubmitted: (_) => _savePassword(),
            decoration: _passDecoration('Confirm new password'),
            validator: (v) => v != _new.text ? 'Passwords do not match' : null,
          ),
          _errorText(),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _loading ? null : _savePassword,
              child: _loadingOrText('Update password'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forgot password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(
                value: (_step + 1) / 3,
                minHeight: 6,
                borderRadius: BorderRadius.circular(6),
              ),
              const SizedBox(height: 8),
              Text(
                'Step ${_step + 1} of 3',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              if (_step == 0) _phoneStep(),
              if (_step == 1) _codeStep(),
              if (_step == 2) _passwordStep(),
            ],
          ),
        ),
      ),
    );
  }
}