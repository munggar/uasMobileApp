import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/config/touchline_theme.dart';
import '../../shared/widgets/motion.dart';
import 'account_controller.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key, required this.account});
  final AccountController account;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Isi email dan kata sandi terlebih dahulu.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_register) {
        await widget.account.register(_email.text, _password.text);
      } else {
        await widget.account.signIn(_email.text, _password.text);
      }
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error) {
      if (mounted) setState(() => _error = accountErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _continueAsGuest() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.account.continueAsGuest();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.account.isConfigured
                  ? 'Sesi tamu Firebase aktif.'
                  : 'Mode tamu aktif. Data favorit tersimpan di perangkat ini.',
            ),
          ),
        );
      }
    } on Object catch (error) {
      if (mounted) setState(() => _error = accountErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    try {
      await widget.account.signOut();
    } on Object catch (error) {
      if (mounted) setState(() => _error = accountErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TouchlineTheme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Akun TOUCHLINE')),
      body: AnimatedBuilder(
        animation: widget.account,
        builder: (context, _) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Icon(
                  Icons.account_circle_outlined,
                  size: 56,
                  color: tokens.accentSecondary,
                ),
                const SizedBox(height: 12),
                Text(
                  widget.account.email ??
                      (widget.account.isGuest ? 'Akses tamu' : 'Akun'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Guest dapat menjelajah data pertandingan dan menyimpan favorit secara lokal. Favorit tidak disinkronkan ke akun/server.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: tokens.contentSecondary),
                ),
                const SizedBox(height: 24),
                if (!widget.account.isConfigured) ...[
                  const _FirebaseSetupMessage(),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _continueAsGuest,
                    icon: const Icon(Icons.person_outline),
                    label: const Text('Lanjutkan sebagai tamu'),
                  ),
                ] else if (!widget.account.isGuest) ...[
                  FilledButton.tonalIcon(
                    onPressed: _busy ? null : _signOut,
                    icon: const Icon(Icons.logout),
                    label: const Text('Keluar'),
                  ),
                ] else ...[
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Masuk')),
                      ButtonSegment(value: true, label: Text('Daftar')),
                    ],
                    selected: {_register},
                    onSelectionChanged: (value) => setState(() {
                      _register = value.first;
                      _error = null;
                    }),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    autofillHints: [
                      _register
                          ? AutofillHints.newPassword
                          : AutofillHints.password,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Kata sandi',
                      helperText: 'Minimal 6 karakter',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _busy ? null : _submit(),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : AnimatedSwitcher(
                            duration: AppMotion.duration(
                              context,
                              AppMotion.filterChange,
                            ),
                            transitionBuilder: (child, animation) =>
                                AppMotion.fadeSlide(
                                  context,
                                  animation,
                                  child,
                                  offset: const Offset(0, .08),
                                ),
                            child: Text(
                              _register ? 'Buat akun' : 'Masuk',
                              key: ValueKey(_register),
                            ),
                          ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _continueAsGuest,
                    icon: const Icon(Icons.person_outline),
                    label: const Text('Lanjutkan sebagai tamu'),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FirebaseSetupMessage extends StatelessWidget {
  const _FirebaseSetupMessage();

  @override
  Widget build(BuildContext context) => const Card(
    child: Padding(
      padding: EdgeInsets.all(16),
      child: Text(
        'Login dan registrasi belum aktif karena konfigurasi Firebase belum tersedia. Atur Firebase Authentication mengikuti docs/FIREBASE_AUTH_SETUP.md. Mode tamu tetap dapat digunakan.',
      ),
    ),
  );
}

String accountErrorMessage(Object error) {
  if (error is AccountException) return error.message;
  if (error is FirebaseAuthException) {
    return switch (error.code) {
      'invalid-email' => 'Format email tidak valid.',
      'user-disabled' => 'Akun ini dinonaktifkan.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'Email atau kata sandi tidak cocok.',
      'email-already-in-use' => 'Email sudah terdaftar. Silakan masuk.',
      'weak-password' => 'Kata sandi terlalu lemah (minimal 6 karakter).',
      'network-request-failed' => 'Koneksi internet bermasalah. Coba lagi.',
      'operation-not-allowed' =>
        'Aktifkan Email/Kata Sandi dan Anonymous pada Firebase Console.',
      'credential-already-in-use' =>
        'Email ini sudah terhubung ke akun lain. Masuk dengan akun tersebut.',
      'too-many-requests' => 'Terlalu banyak percobaan. Coba lagi nanti.',
      _ => 'Autentikasi gagal. Periksa koneksi dan konfigurasi Firebase.',
    };
  }
  return 'Autentikasi gagal. Periksa koneksi dan coba lagi.';
}
