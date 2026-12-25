import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/touchline_theme.dart';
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
  final _displayName = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _displayName.text = widget.account.displayName ?? '';
    widget.account.addListener(_accountChanged);
  }

  void _accountChanged() {
    if (!mounted) return;
    if (_displayName.text.isEmpty && widget.account.displayName != null) {
      _displayName.text = widget.account.displayName!;
    }
    setState(() {});
  }

  @override
  void dispose() {
    widget.account.removeListener(_accountChanged);
    _email.dispose();
    _password.dispose();
    _displayName.dispose();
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
        final needsConfirmation = await widget.account.register(
          _email.text,
          _password.text,
          displayName: _displayName.text,
        );
        _password.clear();
        if (needsConfirmation) return;
      } else {
        await widget.account.signIn(_email.text, _password.text);
        _password.clear();
      }
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error) {
      if (mounted) setState(() => _error = accountErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestPasswordReset() async {
    if (_email.text.trim().isEmpty) {
      setState(() => _error = 'Isi email akun yang ingin dipulihkan.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.account.requestPasswordReset(_email.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tautan reset password dikirim jika email terdaftar.'),
          ),
        );
      }
    } on Object catch (error) {
      if (mounted) setState(() => _error = accountErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _completePasswordRecovery() async {
    if (_password.text.length < 8) {
      setState(() => _error = 'Gunakan kata sandi minimal 8 karakter.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.account.completePasswordRecovery(_password.text);
      _password.clear();
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error) {
      if (mounted) setState(() => _error = accountErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _completeGuestUpgrade() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Refresh first so the screen can reveal the password field after the
      // confirmation link has been opened outside the currently active app.
      await widget.account.refreshIdentity();
      if (!widget.account.emailVerified) {
        throw const AccountException(
          'Email belum terkonfirmasi. Buka email TOUCHLINE dan tekan tautan konfirmasinya terlebih dahulu.',
        );
      }
      if (_password.text.isEmpty) {
        throw const AccountException(
          'Email sudah terkonfirmasi. Masukkan kata sandi baru untuk akunmu.',
        );
      }
      await widget.account.completeGuestUpgrade(_password.text);
      _password.clear();
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error) {
      if (mounted) setState(() => _error = accountErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkConfirmation() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.account.refreshIdentity();
      if (widget.account.emailConfirmationPending) {
        throw const AccountException(
          'Konfirmasi belum terdeteksi. Buka tautan dari email TOUCHLINE di perangkat ini, lalu periksa kembali.',
        );
      }
      if (mounted && !widget.account.isGuest) Navigator.of(context).pop();
    } on Object catch (error) {
      if (mounted) setState(() => _error = accountErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveProfile() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.account.updateProfile(_displayName.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil TOUCHLINE berhasil diperbarui.')),
        );
      }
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
              widget.account.hasSession
                  ? 'Sesi tamu Supabase aktif. Favorit akan tersinkron.'
                  : 'Mode tamu lokal aktif. Hubungkan Supabase untuk sinkronisasi cloud.',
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
      _displayName.clear();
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
                Icon(Icons.sports_soccer, size: 56, color: tokens.pitch),
                const SizedBox(height: 12),
                Text(
                  widget.account.displayName ??
                      widget.account.email ??
                      (widget.account.isGuest ? 'Akses tamu' : 'Akun TOUCHLINE'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.account.hasSession
                      ? 'Akun dan daftar favoritmu terhubung dengan TOUCHLINE.'
                      : 'Masuk atau buat akun agar profil dan klub favorit tersimpan lintas perangkat.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: tokens.contentSecondary),
                ),
                if (widget.account.profileSyncError != null) ...[
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        widget.account.profileSyncError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 24),
                if (!widget.account.isConfigured) ...[
                  const _SupabaseSetupMessage(),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _continueAsGuest,
                    icon: const Icon(Icons.person_outline),
                    label: const Text('Lanjutkan sebagai tamu'),
                  ),
                ] else if (widget.account.passwordRecoveryPending) ...[
                  _PasswordRecoveryPanel(
                    password: _password,
                    busy: _busy,
                    onSave: _completePasswordRecovery,
                  ),
                ] else if (widget.account.emailConfirmationPending ||
                    widget.account.guestUpgradePasswordPending) ...[
                  _ConfirmationPanel(
                    email: widget.account.email ?? '',
                    guestUpgrade: widget.account.guestUpgradePasswordPending,
                    emailVerified: widget.account.emailVerified,
                    password: _password,
                    busy: _busy,
                    onConfirm: widget.account.guestUpgradePasswordPending
                        ? _completeGuestUpgrade
                        : _checkConfirmation,
                  ),
                ] else if (widget.account.hasSession &&
                    !widget.account.isGuest) ...[
                  TextField(
                    controller: _displayName,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nama tampilan',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: _busy ? null : _saveProfile,
                    child: const Text('Simpan profil'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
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
                  if (_register) ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: _displayName,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nama tampilan (opsional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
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
                      helperText: 'Minimal 8 karakter',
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
                        : Text(_register ? 'Buat akun' : 'Masuk'),
                  ),
                  if (!_register)
                    TextButton(
                      onPressed: _busy ? null : _requestPasswordReset,
                      child: const Text('Lupa kata sandi?'),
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

class _PasswordRecoveryPanel extends StatelessWidget {
  const _PasswordRecoveryPanel({
    required this.password,
    required this.busy,
    required this.onSave,
  });

  final TextEditingController password;
  final bool busy;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lock_reset_outlined, size: 34),
          const SizedBox(height: 12),
          Text(
            'Buat kata sandi baru',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'Tautan pemulihan berhasil dibuka. Atur kata sandi baru untuk akun TOUCHLINE kamu.',
          ),
          const SizedBox(height: 14),
          TextField(
            controller: password,
            obscureText: true,
            autofillHints: const [AutofillHints.newPassword],
            decoration: const InputDecoration(
              labelText: 'Kata sandi baru',
              helperText: 'Minimal 8 karakter',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy ? null : onSave,
            child: const Text('Simpan kata sandi baru'),
          ),
        ],
      ),
    ),
  );
}

class _ConfirmationPanel extends StatelessWidget {
  const _ConfirmationPanel({
    required this.email,
    required this.guestUpgrade,
    required this.emailVerified,
    required this.password,
    required this.busy,
    required this.onConfirm,
  });

  final String email;
  final bool guestUpgrade;
  final bool emailVerified;
  final TextEditingController password;
  final bool busy;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.mark_email_read_outlined, size: 34),
          const SizedBox(height: 12),
          Text(
            'Periksa kotak masukmu',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            emailVerified
                ? 'Email $email berhasil dikonfirmasi. Buat kata sandi untuk menyelesaikan upgrade akun tamu.'
                : 'Tautan konfirmasi TOUCHLINE telah diminta untuk $email. Buka email tersebut dan tekan tombol konfirmasi.',
          ),
          if (guestUpgrade && emailVerified) ...[
            const SizedBox(height: 12),
            const Text(
              'Setelah email terkonfirmasi, kembali ke aplikasi dan buat kata sandi. Data tamu dan favorit tetap menggunakan UID yang sama.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Buat kata sandi',
                helperText: 'Masukkan kata sandi yang ingin digunakan',
                border: OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy ? null : onConfirm,
            child: Text(
              guestUpgrade && emailVerified
                  ? 'Aktifkan akun TOUCHLINE'
                  : guestUpgrade
                      ? 'Saya sudah konfirmasi email'
                      : 'Saya sudah konfirmasi',
            ),
          ),
        ],
      ),
    ),
  );
}

class _SupabaseSetupMessage extends StatelessWidget {
  const _SupabaseSetupMessage();

  @override
  Widget build(BuildContext context) => const Card(
    child: Padding(
      padding: EdgeInsets.all(16),
      child: Text(
        'Login Supabase belum dikonfigurasi. Isi URL dan publishable key TOUCHLINE terlebih dahulu. Mode tamu lokal tetap bisa digunakan.',
      ),
    ),
  );
}

String accountErrorMessage(Object error) {
  if (error is AccountException) return error.message;
  if (error is AuthException) {
    final message = error.message.toLowerCase();
    if (message.contains('email_not_confirmed') ||
        message.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi. Buka tautan konfirmasi dari TOUCHLINE.';
    }
    if (message.contains('invalid_credentials') ||
        message.contains('invalid login credentials')) {
      return 'Email atau kata sandi tidak cocok.';
    }
    if (message.contains('user_already_exists') ||
        message.contains('already registered')) {
      return 'Email sudah terdaftar. Silakan masuk.';
    }
    if (message.contains('weak_password') ||
        message.contains('password should be at least')) {
      return 'Kata sandi terlalu lemah. Gunakan minimal 8 karakter.';
    }
    if (message.contains('rate limit') ||
        message.contains('too many requests')) {
      return 'Terlalu banyak percobaan. Coba lagi nanti.';
    }
    return error.message;
  }
  if (error is PostgrestException) {
    return 'Data akun belum dapat disimpan. Periksa koneksi dan akses database.';
  }
  return 'Autentikasi gagal. Periksa koneksi dan coba lagi.';
}
