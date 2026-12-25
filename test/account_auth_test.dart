import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:project_uas/features/account/account_controller.dart';
import 'package:project_uas/features/account/account_page.dart';

void main() {
  test('guest upgrade preserves UID while email confirmation is pending', () async {
    final gateway = _FakeAuthGateway();
    final account = AccountController(gateway: gateway);
    addTearDown(account.dispose);

    await account.continueAsGuest();
    expect(account.isGuest, isTrue);
    expect(gateway.anonymousSessions, 1);

    final guestUid = gateway.currentIdentity!.uid;
    final pending = await account.register(
      'supporter@example.test',
      'strong-pass',
      displayName: 'Supporter',
    );

    expect(pending, isTrue);
    expect(gateway.upgradeCalls, 1);
    expect(gateway.registerCalls, 0);
    expect(account.isGuest, isTrue);
    expect(account.email, 'supporter@example.test');
    expect(account.emailConfirmationPending, isTrue);
    expect(gateway.currentIdentity!.uid, guestUid);

    gateway.confirmGuest();
    await account.completeGuestUpgrade('strong-pass');
    expect(account.isGuest, isFalse);
    expect(account.emailVerified, isTrue);
    expect(account.emailConfirmationPending, isFalse);
    expect(gateway.currentIdentity!.uid, guestUid);
  });

  test('login delegates to provider and updates identity', () async {
    final gateway = _FakeAuthGateway();
    final account = AccountController(gateway: gateway);
    addTearDown(account.dispose);

    await account.signIn('person@example.test', 'strong-pass');
    expect(gateway.signedInEmail, 'person@example.test');
    expect(account.email, 'person@example.test');
    expect(account.isGuest, isFalse);
  });

  test('password recovery normalizes email and updates the password through Auth', () async {
    final gateway = _FakeAuthGateway();
    final account = AccountController(gateway: gateway);
    addTearDown(account.dispose);

    await account.requestPasswordReset('  person@example.test  ');
    expect(gateway.passwordResetEmail, 'person@example.test');

    await account.completePasswordRecovery('new-strong-pass');
    expect(gateway.updatedPassword, 'new-strong-pass');
  });

  test('password recovery enforces the minimum password length', () async {
    final gateway = _FakeAuthGateway();
    final account = AccountController(gateway: gateway);
    addTearDown(account.dispose);

    await expectLater(
      account.completePasswordRecovery('short'),
      throwsA(isA<AccountException>()),
    );
    expect(gateway.updatedPassword, isNull);
  });

  test('login is blocked with a clear message when Supabase is not configured', () async {
    final account = AccountController();
    addTearDown(account.dispose);

    await expectLater(
      account.signIn('person@example.test', 'strong-pass'),
      throwsA(
        isA<AccountException>().having(
          (error) => error.message,
          'message',
          contains('Login Supabase belum aktif'),
        ),
      ),
    );
    await account.continueAsGuest();
    expect(account.isGuest, isTrue);
  });

  testWidgets('Masuk calls signIn instead of creating a new account', (tester) async {
    final gateway = _FakeAuthGateway();
    final account = AccountController(gateway: gateway);
    addTearDown(account.dispose);
    await account.initialize();

    await tester.pumpWidget(MaterialApp(home: AccountPage(account: account)));
    await tester.enterText(find.byType(TextField).at(0), 'person@example.test');
    await tester.enterText(find.byType(TextField).at(1), 'strong-pass');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(gateway.signInCalls, 1);
    expect(gateway.registerCalls, 0);
    expect(gateway.signedInEmail, 'person@example.test');
    expect(tester.takeException(), isNull);
  });

  testWidgets('guest account screen fits a compact mobile viewport', (tester) async {
    final account = AccountController();
    addTearDown(account.dispose);
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(home: AccountPage(account: account)));
    expect(find.text('Lanjutkan sebagai tamu'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Lanjutkan sebagai tamu'));
    await tester.pump();
    await tester.tap(find.text('Lanjutkan sebagai tamu'));
    await tester.pump();
    expect(find.textContaining('Mode tamu lokal aktif'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakeAuthGateway implements AuthGateway {
  AccountIdentity? _identity;
  int anonymousSessions = 0;
  int upgradeCalls = 0;
  int registerCalls = 0;
  int signInCalls = 0;
  String? signedInEmail;
  String? passwordResetEmail;
  String? updatedPassword;

  @override
  SupabaseClient? get client => null;

  @override
  AccountIdentity? get currentIdentity => _identity;

  @override
  Future<void> continueAsGuest() async {
    anonymousSessions++;
    _identity ??= const AccountIdentity(uid: 'guest-uid', isAnonymous: true);
  }

  @override
  Future<void> signIn(String email, String password) async {
    signInCalls++;
    signedInEmail = email;
    _identity = AccountIdentity(
      uid: 'account-uid',
      email: email,
      emailVerified: true,
    );
  }

  @override
  Future<bool> register(String email, String password, {String? displayName}) async {
    registerCalls++;
    _identity = AccountIdentity(
      uid: 'new-uid',
      email: email,
      displayName: displayName,
      emailVerified: false,
    );
    return true;
  }

  @override
  Future<bool> upgradeGuest(String email, String password, {String? displayName}) async {
    upgradeCalls++;
    _identity = AccountIdentity(
      uid: _identity!.uid,
      email: email,
      displayName: displayName,
      isAnonymous: true,
    );
    return true;
  }

  void confirmGuest() {
    _identity = AccountIdentity(
      uid: _identity!.uid,
      email: _identity!.email,
      displayName: _identity!.displayName,
      isAnonymous: false,
      emailVerified: true,
    );
  }

  @override
  Future<void> completeGuestUpgrade(String password) async {}

  @override
  Future<void> refreshIdentity() async {}

  @override
  Future<void> updateProfile(String displayName) async {
    _identity = AccountIdentity(
      uid: _identity!.uid,
      email: _identity!.email,
      displayName: displayName,
      emailVerified: true,
    );
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    passwordResetEmail = email;
  }

  @override
  Future<void> updatePassword(String password) async {
    updatedPassword = password;
  }

  @override
  Future<void> signOut() async {
    _identity = null;
  }
}
