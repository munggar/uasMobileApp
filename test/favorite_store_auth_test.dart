import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:project_uas/data/services/local_store.dart';
import 'package:project_uas/features/account/account_controller.dart';
import 'package:project_uas/features/favorites/favorite_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('signing out clears the previous account favorites from this device', () async {
    SharedPreferences.setMockInitialValues({
      'touchline.favorites.v1': ['competition:PL', 'competition:CL'],
    });

    final gateway = _SessionGateway();
    final account = AccountController(gateway: gateway);
    final store = FavoriteStore(LocalStore(), account: account);
    addTearDown(store.dispose);
    addTearDown(account.dispose);

    await store.load();
    expect(store.keys, containsAll(['competition:PL', 'competition:CL']));

    await account.signOut();
    for (var attempt = 0; attempt < 20 && store.keys.isNotEmpty; attempt++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }

    expect(store.keys, isEmpty);
    expect(await LocalStore().readFavorites(), isEmpty);
  });

  test('cloud migration marker is scoped to each account UID', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = LocalStore();

    expect(await storage.hasMigratedFavoritesToCloud('account-a'), isFalse);
    expect(await storage.hasMigratedFavoritesToCloud('guest-b'), isFalse);

    await storage.markFavoritesMigratedToCloud('account-a');

    expect(await storage.hasMigratedFavoritesToCloud('account-a'), isTrue);
    expect(await storage.hasMigratedFavoritesToCloud('guest-b'), isFalse);
  });

  test('legacy local favorites remain available until a user signs in', () async {
    SharedPreferences.setMockInitialValues({
      'touchline.favorites.v1': ['competition:PL'],
    });

    final account = AccountController();
    final store = FavoriteStore(LocalStore(), account: account);
    addTearDown(store.dispose);
    addTearDown(account.dispose);

    await store.load();

    expect(store.keys, contains('competition:PL'));
    expect(account.hasSession, isFalse);
  });
}

class _SessionGateway implements AuthGateway {
  AccountIdentity? _identity = const AccountIdentity(
    uid: 'user-a',
    email: 'a@example.test',
    emailVerified: true,
  );

  @override
  SupabaseClient? get client => null;

  @override
  AccountIdentity? get currentIdentity => _identity;

  @override
  Future<void> continueAsGuest() async {
    _identity = const AccountIdentity(uid: 'guest-a', isAnonymous: true);
  }

  @override
  Future<void> signIn(String email, String password) async {
    _identity = AccountIdentity(
      uid: 'user-b',
      email: email,
      emailVerified: true,
    );
  }

  @override
  Future<bool> register(String email, String password, {String? displayName}) async {
    _identity = AccountIdentity(uid: 'new-user', email: email);
    return true;
  }

  @override
  Future<bool> upgradeGuest(String email, String password, {String? displayName}) async {
    _identity = AccountIdentity(
      uid: _identity!.uid,
      email: email,
      isAnonymous: true,
    );
    return true;
  }

  @override
  Future<void> completeGuestUpgrade(String password) async {}

  @override
  Future<void> refreshIdentity() async {}

  @override
  Future<void> updateProfile(String displayName) async {}

  @override
  Future<void> requestPasswordReset(String email) async {}

  @override
  Future<void> updatePassword(String password) async {}

  @override
  Future<void> signOut() async {
    _identity = null;
  }
}
