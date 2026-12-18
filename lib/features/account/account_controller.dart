import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccountIdentity {
  const AccountIdentity({
    required this.uid,
    this.email,
    this.isAnonymous = false,
  });

  final String uid;
  final String? email;
  final bool isAnonymous;
}

abstract interface class AuthGateway {
  AccountIdentity? get currentIdentity;
  Future<void> continueAsGuest();
  Future<void> signIn(String email, String password);
  Future<void> register(String email, String password);
  Future<void> upgradeGuest(String email, String password);
  Future<void> signOut();
}

class AccountController extends ChangeNotifier {
  static const _guestAccessKey = 'touchline.guest_access_confirmed';

  AccountController({this._gateway});

  AuthGateway? _gateway;
  AccountIdentity? _identity;
  StreamSubscription<User?>? _authSubscription;
  bool _initialized = false;
  bool _localGuest = false;
  bool _guestAccessConfirmed = false;
  String? _configurationError;

  bool get initialized => _initialized;
  bool get isConfigured => _gateway != null;
  bool get isGuest => _identity == null || _identity!.isAnonymous;
  bool get hasActiveSession =>
      (_identity != null &&
          (!_identity!.isAnonymous || _guestAccessConfirmed)) ||
      _localGuest ||
      (_gateway == null && _guestAccessConfirmed);
  String? get uid => _identity?.uid;
  String? get email => _identity?.email;
  String? get configurationError => _configurationError;

  Future<void> initialize() async {
    if (_initialized) return;
    await _restoreGuestAccessChoice();
    const apiKey = String.fromEnvironment('TOUCHLINE_FIREBASE_API_KEY');
    const sharedAppId = String.fromEnvironment('TOUCHLINE_FIREBASE_APP_ID');
    const webAppId = String.fromEnvironment('TOUCHLINE_FIREBASE_WEB_APP_ID');
    const androidAppId = String.fromEnvironment(
      'TOUCHLINE_FIREBASE_ANDROID_APP_ID',
    );
    final appId = kIsWeb
        ? (webAppId.isEmpty ? sharedAppId : webAppId)
        : (androidAppId.isEmpty ? sharedAppId : androidAppId);
    const projectId = String.fromEnvironment('TOUCHLINE_FIREBASE_PROJECT_ID');
    const senderId = String.fromEnvironment(
      'TOUCHLINE_FIREBASE_MESSAGING_SENDER_ID',
    );
    const authDomain = String.fromEnvironment('TOUCHLINE_FIREBASE_AUTH_DOMAIN');
    const iosBundleId = String.fromEnvironment(
      'TOUCHLINE_FIREBASE_IOS_BUNDLE_ID',
    );
    if ([apiKey, appId, projectId, senderId].any((value) => value.isEmpty)) {
      _initialized = true;
      notifyListeners();
      return;
    }

    try {
      final options = FirebaseOptions(
        apiKey: apiKey,
        appId: appId,
        projectId: projectId,
        messagingSenderId: senderId,
        authDomain: authDomain.isEmpty
            ? '$projectId.firebaseapp.com'
            : authDomain,
        iosBundleId: iosBundleId.isEmpty ? null : iosBundleId,
      );
      if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: options);
      final auth = FirebaseAuth.instance;
      _gateway = FirebaseAuthGateway(auth);
      final initialUser = await auth.authStateChanges().first.timeout(
        const Duration(seconds: 5),
        onTimeout: () => auth.currentUser,
      );
      _identity = _identityFor(initialUser);
      _authSubscription = auth.authStateChanges().listen((user) {
        _identity = _identityFor(user);
        if (user == null) _localGuest = false;
        notifyListeners();
      });
    } on FirebaseException catch (error) {
      _configurationError = _friendlyFirebaseError(error.code);
    } on Object {
      _configurationError = 'Konfigurasi Firebase belum lengkap. Periksa dokumentasi autentikasi.';
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  Future<void> continueAsGuest() async {
    final gateway = _gateway;
    if (gateway != null) {
      await gateway.continueAsGuest();
      _identity = gateway.currentIdentity;
    } else {
      _localGuest = true;
    }
    _guestAccessConfirmed = true;
    await _saveGuestAccessChoice();
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    final gateway = _requireGateway();
    await gateway.signIn(email.trim(), password);
    _identity = gateway.currentIdentity;
    _localGuest = false;
    notifyListeners();
  }

  Future<void> register(String email, String password) async {
    final gateway = _requireGateway();
    final current = gateway.currentIdentity;
    if (current?.isAnonymous ?? false) {
      await gateway.upgradeGuest(email.trim(), password);
    } else {
      await gateway.register(email.trim(), password);
    }
    _identity = gateway.currentIdentity;
    _localGuest = false;
    notifyListeners();
  }

  Future<void> signOut() async {
    final gateway = _gateway;
    if (gateway != null) await gateway.signOut();
    _identity = null;
    _localGuest = false;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_authSubscription?.cancel());
    super.dispose();
  }

  AccountIdentity? _identityFor(User? user) => user == null
      ? null
      : AccountIdentity(
          uid: user.uid,
          email: user.email,
          isAnonymous: user.isAnonymous,
        );

  Future<void> _restoreGuestAccessChoice() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      _guestAccessConfirmed = preferences.getBool(_guestAccessKey) ?? false;
    } on Object {
      _guestAccessConfirmed = false;
    }
  }

  Future<void> _saveGuestAccessChoice() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_guestAccessKey, _guestAccessConfirmed);
    } on Object {
      // Guest mode remains usable for this run if local preferences fail.
    }
  }

  AuthGateway _requireGateway() {
    final gateway = _gateway;
    if (gateway == null) {
      throw const AccountException(
        'Login belum aktif. Konfigurasikan Firebase Authentication terlebih dahulu.',
      );
    }
    return gateway;
  }
}

class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway(this._auth);
  final FirebaseAuth _auth;

  @override
  AccountIdentity? get currentIdentity {
    final user = _auth.currentUser;
    if (user == null) return null;
    return AccountIdentity(
      uid: user.uid,
      email: user.email,
      isAnonymous: user.isAnonymous,
    );
  }

  @override
  Future<void> continueAsGuest() async {
    if (_auth.currentUser == null) await _auth.signInAnonymously();
  }

  @override
  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<void> register(String email, String password) async {
    await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  @override
  Future<void> upgradeGuest(String email, String password) async {
    final user = _auth.currentUser;
    if (user == null || !user.isAnonymous) {
      throw const AccountException('Sesi tamu tidak ditemukan.');
    }
    final credential = EmailAuthProvider.credential(
      email: email,
      password: password,
    );
    await user.linkWithCredential(credential);
  }

  @override
  Future<void> signOut() => _auth.signOut();
}

class AccountException implements Exception {
  const AccountException(this.message);
  final String message;
  @override
  String toString() => message;
}

String _friendlyFirebaseError(String code) => switch (code) {
  'invalid-email' => 'Format email tidak valid.',
  'user-disabled' => 'Akun ini dinonaktifkan.',
  'user-not-found' ||
  'wrong-password' ||
  'invalid-credential' => 'Email atau kata sandi tidak cocok.',
  'email-already-in-use' => 'Email sudah terdaftar. Silakan masuk.',
  'weak-password' => 'Kata sandi terlalu lemah (minimal 6 karakter).',
  'network-request-failed' => 'Koneksi internet bermasalah. Coba lagi.',
  'operation-not-allowed' =>
    'Aktifkan metode Email/Kata Sandi dan Anonymous pada Firebase Console.',
  'too-many-requests' => 'Terlalu banyak percobaan. Coba lagi nanti.',
  _ => 'Autentikasi gagal. Periksa koneksi dan konfigurasi Firebase.',
};
