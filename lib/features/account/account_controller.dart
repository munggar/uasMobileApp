import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AccountIdentity {
  const AccountIdentity({
    required this.uid,
    this.email,
    this.displayName,
    this.isAnonymous = false,
    this.emailVerified = false,
  });

  final String uid;
  final String? email;
  final String? displayName;
  final bool isAnonymous;
  final bool emailVerified;
}

abstract interface class AuthGateway {
  AccountIdentity? get currentIdentity;
  SupabaseClient? get client;
  Future<void> continueAsGuest();
  Future<bool> register(String email, String password, {String? displayName});
  Future<void> signIn(String email, String password);
  Future<bool> upgradeGuest(String email, String password, {String? displayName});
  Future<void> completeGuestUpgrade(String password);
  Future<void> refreshIdentity();
  Future<void> updateProfile(String displayName);
  Future<void> requestPasswordReset(String email);
  Future<void> updatePassword(String password);
  Future<void> signOut();
}

class AccountController extends ChangeNotifier {
  // ignore: prefer_initializing_formals
  AccountController({AuthGateway? gateway}) : _gateway = gateway;

  AuthGateway? _gateway;
  AccountIdentity? _identity;
  String? _profileDisplayName;
  String? _configurationError;
  String? _pendingEmail;
  bool _guestUpgradePasswordPending = false;
  bool _passwordRecoveryPending = false;
  String? _profileSyncError;
  bool _initialized = false;
  Future<void>? _initialization;
  StreamSubscription<AuthState>? _authSubscription;

  bool get initialized => _initialized;
  bool get isConfigured => _gateway != null;
  bool get hasSession => _identity != null;
  bool get isGuest => _identity == null || _identity!.isAnonymous;
  String? get userId => _identity?.uid;
  String? get email => _identity?.email ?? _pendingEmail;
  String? get displayName => _identity?.displayName ?? _profileDisplayName;
  bool get emailVerified => _identity?.emailVerified ?? false;
  bool get emailConfirmationPending => _pendingEmail != null;
  bool get guestUpgradePasswordPending => _guestUpgradePasswordPending;
  bool get passwordRecoveryPending => _passwordRecoveryPending;
  String? get configurationError => _configurationError;
  String? get profileSyncError => _profileSyncError;
  SupabaseClient? get client => _gateway?.client;

  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    if (_initialized) return;

    if (_gateway != null) {
      _identity = _gateway!.currentIdentity;
      _initialized = true;
      notifyListeners();
      return;
    }

    const url = String.fromEnvironment('TOUCHLINE_SUPABASE_URL');
    const publishableKey = String.fromEnvironment(
      'TOUCHLINE_SUPABASE_PUBLISHABLE_KEY',
    );

    if (url.isEmpty || publishableKey.isEmpty) {
      _configurationError =
          'Lengkapi TOUCHLINE_SUPABASE_URL dan TOUCHLINE_SUPABASE_PUBLISHABLE_KEY.';
      _initialized = true;
      notifyListeners();
      return;
    }

    try {
      await Supabase.initialize(url: url, publishableKey: publishableKey);
      final supabase = Supabase.instance.client;
      _gateway = SupabaseAuthGateway(supabase);
      _identity = _gateway!.currentIdentity;

      _authSubscription = supabase.auth.onAuthStateChange.listen((state) {
        if (state.event == AuthChangeEvent.passwordRecovery) {
          _passwordRecoveryPending = true;
        }
        _identity = _gateway?.currentIdentity;
        if (_identity != null &&
            !_identity!.isAnonymous &&
            _identity!.emailVerified) {
          _pendingEmail = null;
        }
        notifyListeners();

        final identity = _identity;
        if (identity == null) return;
        if (identity.isAnonymous && identity.emailVerified) {
          unawaited(refreshIdentity());
        } else {
          unawaited(_syncProfile());
        }
      });

      _initialized = true;
      await _syncProfile();
    } on Object {
      _configurationError =
          'Supabase belum dapat diinisialisasi. Periksa URL dan publishable key project TOUCHLINE.';
      _initialized = true;
    } finally {
      notifyListeners();
    }
  }

  Future<void> continueAsGuest() async {
    final gateway = _gateway;
    if (gateway == null) return;
    await gateway.continueAsGuest();
    _identity = gateway.currentIdentity;
    await _syncProfile();
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    final gateway = _requireGateway();
    await gateway.signIn(email.trim(), password);
    _identity = gateway.currentIdentity;
    _profileDisplayName = null;
    _pendingEmail = null;
    _guestUpgradePasswordPending = false;
    await _syncProfile();
    notifyListeners();
  }

  /// Returns true when the user must confirm their email before continuing.
  Future<bool> register(
    String email,
    String password, {
    String? displayName,
  }) async {
    if (password.length < 8) {
      throw const AccountException('Gunakan kata sandi minimal 8 karakter.');
    }
    final gateway = _requireGateway();
    final normalizedEmail = email.trim();
    final current = gateway.currentIdentity;
    final needsConfirmation = current?.isAnonymous == true
        ? await gateway.upgradeGuest(
            normalizedEmail,
            password,
            displayName: displayName,
          )
        : await gateway.register(
            normalizedEmail,
            password,
            displayName: displayName,
          );

    _identity = gateway.currentIdentity;
    _pendingEmail = needsConfirmation ? normalizedEmail : null;
    _guestUpgradePasswordPending = current?.isAnonymous == true;
    if (!needsConfirmation) {
      _guestUpgradePasswordPending = false;
      await _syncProfile();
    }
    notifyListeners();
    return needsConfirmation;
  }

  Future<void> completeGuestUpgrade(String password) async {
    if (password.length < 8) {
      throw const AccountException('Gunakan kata sandi minimal 8 karakter.');
    }
    final gateway = _requireGateway();
    await gateway.completeGuestUpgrade(password);
    _identity = gateway.currentIdentity;
    if (_identity == null || _identity!.isAnonymous) {
      throw const AccountException(
        'Akun belum aktif. Buka tautan konfirmasi email TOUCHLINE terlebih dahulu.',
      );
    }
    _pendingEmail = null;
    _guestUpgradePasswordPending = false;
    await _syncProfile();
    notifyListeners();
  }

  Future<void> refreshIdentity() async {
    final gateway = _gateway;
    if (gateway == null) return;
    await gateway.refreshIdentity();
    _identity = gateway.currentIdentity;
    if (_identity != null &&
        !_identity!.isAnonymous &&
        _identity!.emailVerified) {
      _pendingEmail = null;
      await _syncProfile();
    }
    notifyListeners();
  }

  Future<void> updateProfile(String displayName) async {
    final gateway = _requireGateway();
    if (_identity == null || _identity!.isAnonymous) {
      throw const AccountException('Masuk dengan akun email terlebih dahulu.');
    }
    final normalizedName = displayName.trim();
    await gateway.updateProfile(normalizedName);
    _identity = gateway.currentIdentity;
    final supabase = client;
    final userId = _identity?.uid;
    if (supabase == null || userId == null) {
      throw const AccountException('Koneksi database profil belum tersedia.');
    }
    await supabase.from('profiles').upsert({
      'id': userId,
      'email': _identity?.email,
      'display_name': normalizedName.isEmpty ? null : normalizedName,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
    _profileDisplayName = normalizedName.isEmpty ? null : normalizedName;
    await _syncProfile();
    notifyListeners();
  }

  Future<void> signOut() async {
    final gateway = _gateway;
    if (gateway != null) await gateway.signOut();
    _identity = null;
    _profileDisplayName = null;
    _pendingEmail = null;
    _guestUpgradePasswordPending = false;
    _passwordRecoveryPending = false;
    notifyListeners();
  }

  Future<void> requestPasswordReset(String email) async {
    final normalizedEmail = email.trim();
    if (normalizedEmail.isEmpty) {
      throw const AccountException('Masukkan email akun terlebih dahulu.');
    }
    await _requireGateway().requestPasswordReset(normalizedEmail);
  }

  Future<void> completePasswordRecovery(String password) async {
    if (password.length < 8) {
      throw const AccountException('Gunakan kata sandi minimal 8 karakter.');
    }
    await _requireGateway().updatePassword(password);
    _identity = _gateway?.currentIdentity;
    _passwordRecoveryPending = false;
    _pendingEmail = null;
    await _syncProfile();
    notifyListeners();
  }

  Future<void> _syncProfile() async {
    final current = _identity;
    final supabase = client;
    if (current == null || supabase == null) return;

    try {
      await supabase.from('profiles').upsert({
        'id': current.uid,
        'email': current.email,
        if (current.displayName != null) 'display_name': current.displayName,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
      final row = await supabase
          .from('profiles')
          .select('display_name')
          .eq('id', current.uid)
          .maybeSingle();
      final storedName = row?['display_name'];
      _profileDisplayName =
          storedName is String && storedName.trim().isNotEmpty
          ? storedName.trim()
          : null;
      _profileSyncError = null;
    } on Object {
      // Auth remains usable; the auth.users trigger also creates the profile.
      _profileSyncError = 'Profil belum berhasil disinkronkan ke cloud.';
    }
  }

  AuthGateway _requireGateway() {
    final gateway = _gateway;
    if (gateway == null) {
      throw AccountException(
        'Login Supabase belum aktif. ${_configurationError ?? 'Periksa konfigurasi project TOUCHLINE.'}',
      );
    }
    return gateway;
  }

  @override
  void dispose() {
    unawaited(_authSubscription?.cancel());
    super.dispose();
  }
}

class SupabaseAuthGateway implements AuthGateway {
  SupabaseAuthGateway(this._client);

  final SupabaseClient _client;

  @override
  SupabaseClient get client => _client;

  @override
  AccountIdentity? get currentIdentity {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    final rawName = user.userMetadata?['display_name'];
    return AccountIdentity(
      uid: user.id,
      email: user.email,
      displayName: rawName is String && rawName.trim().isNotEmpty
          ? rawName.trim()
          : null,
      isAnonymous: user.isAnonymous,
      emailVerified: user.emailConfirmedAt != null,
    );
  }

  @override
  Future<void> continueAsGuest() async {
    if (_client.auth.currentUser == null) {
      await _client.auth.signInAnonymously();
    }
  }

  @override
  Future<bool> register(
    String email,
    String password, {
    String? displayName,
  }) async {
    final metadata = <String, dynamic>{
      if (displayName != null && displayName.trim().isNotEmpty)
        'display_name': displayName.trim(),
    };
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: metadata,
      emailRedirectTo: _authRedirectTarget(),
    );
    return response.session == null;
  }

  @override
  Future<void> signIn(String email, String password) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  @override
  Future<bool> upgradeGuest(
    String email,
    String password, {
    String? displayName,
  }) async {
    final metadata = <String, dynamic>{
      if (displayName != null && displayName.trim().isNotEmpty)
        'display_name': displayName.trim(),
    };
    await _client.auth.updateUser(
      UserAttributes(
        email: email,
        data: metadata.isEmpty ? null : metadata,
      ),
      emailRedirectTo: _authRedirectTarget(),
    );

    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AccountException('Sesi tamu tidak ditemukan. Masuk kembali.');
    }
    if (user.isAnonymous) {
      // Never persist the password while waiting for email confirmation.
      return true;
    }

    await _client.auth.updateUser(UserAttributes(password: password));
    return false;
  }

  @override
  Future<void> completeGuestUpgrade(String password) async {
    await refreshIdentity();
    final user = _client.auth.currentUser;
    if (user == null || user.isAnonymous || user.emailConfirmedAt == null) {
      throw const AccountException(
        'Email belum terkonfirmasi. Buka email TOUCHLINE, klik tombol konfirmasi, lalu coba lagi.',
      );
    }
    await _client.auth.updateUser(UserAttributes(password: password));
  }

  @override
  Future<void> refreshIdentity() async {
    if (_client.auth.currentSession != null) {
      await _client.auth.refreshSession();
    }
  }

  @override
  Future<void> updateProfile(String displayName) async {
    await _client.auth.updateUser(
      UserAttributes(data: {'display_name': displayName}),
    );
  }

  @override
  Future<void> requestPasswordReset(String email) =>
      _client.auth.resetPasswordForEmail(
        email,
        redirectTo: _authRedirectTarget(),
      );

  @override
  Future<void> updatePassword(String password) async {
    await _client.auth.updateUser(UserAttributes(password: password));
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}

String _authRedirectTarget() {
  if (kIsWeb) return Uri.base.origin;
  return 'touchline://login-callback';
}

class AccountException implements Exception {
  const AccountException(this.message);
  final String message;

  @override
  String toString() => message;
}
