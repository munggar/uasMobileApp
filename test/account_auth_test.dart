import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_uas/features/account/account_controller.dart';
import 'package:project_uas/features/account/account_page.dart';

void main() {
  test(
    'guest can create an anonymous session and upgrade without losing uid',
    () async {
      final gateway = _FakeAuthGateway();
      final account = AccountController(gateway: gateway);
      addTearDown(account.dispose);

      await account.continueAsGuest();
      expect(account.isGuest, isTrue);
      expect(gateway.anonymousSessions, 1);

      final guestUid = gateway.currentIdentity!.uid;
      await account.register('supporter@example.test', 'strong-pass');
      expect(gateway.upgradeCalls, 1);
      expect(gateway.registerCalls, 0);
      expect(account.isGuest, isFalse);
      expect(account.email, 'supporter@example.test');
      expect(gateway.currentIdentity!.uid, guestUid);
    },
  );

  test('login delegates to configured provider and updates identity', () async {
    final gateway = _FakeAuthGateway();
    final account = AccountController(gateway: gateway);
    addTearDown(account.dispose);

    await account.signIn('person@example.test', 'strong-pass');
    expect(gateway.signedInEmail, 'person@example.test');
    expect(account.email, 'person@example.test');
    expect(account.isGuest, isFalse);
  });

  test(
    'login is blocked with a clear message when Firebase is not configured',
    () async {
      final account = AccountController();
      addTearDown(account.dispose);

      await expectLater(
        account.signIn('person@example.test', 'strong-pass'),
        throwsA(
          isA<AccountException>().having(
            (error) => error.message,
            'message',
            contains('Konfigurasikan Firebase Authentication'),
          ),
        ),
      );
      await account.continueAsGuest();
      expect(account.isGuest, isTrue);
    },
  );

  testWidgets('guest account screen fits a compact mobile viewport', (
    tester,
  ) async {
    final account = AccountController();
    addTearDown(account.dispose);
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(home: AccountPage(account: account)));
    await tester.scrollUntilVisible(
      find.text('Lanjutkan sebagai tamu'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Lanjutkan sebagai tamu'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Lanjutkan sebagai tamu'));
    await tester.pump();
    await tester.tap(find.text('Lanjutkan sebagai tamu'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(account.hasActiveSession, isTrue);
    expect(account.isGuest, isTrue);
    expect(tester.takeException(), isNull);
  });
}

class _FakeAuthGateway implements AuthGateway {
  AccountIdentity? _identity;
  int anonymousSessions = 0;
  int upgradeCalls = 0;
  int registerCalls = 0;
  String? signedInEmail;

  @override
  AccountIdentity? get currentIdentity => _identity;

  @override
  Future<void> continueAsGuest() async {
    anonymousSessions++;
    _identity ??= const AccountIdentity(uid: 'guest-uid', isAnonymous: true);
  }

  @override
  Future<void> signIn(String email, String password) async {
    signedInEmail = email;
    _identity = AccountIdentity(uid: 'account-uid', email: email);
  }

  @override
  Future<void> register(String email, String password) async {
    registerCalls++;
    _identity = AccountIdentity(uid: 'new-uid', email: email);
  }

  @override
  Future<void> upgradeGuest(String email, String password) async {
    upgradeCalls++;
    _identity = AccountIdentity(uid: _identity!.uid, email: email);
  }

  @override
  Future<void> signOut() async => _identity = null;
}
