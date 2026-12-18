import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import 'arena_models.dart';

class ArenaRepository {
  ArenaRepository({FirebaseFirestore? firestore, FirebaseFunctions? functions})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _functions =
          functions ?? FirebaseFunctions.instanceFor(region: 'asia-southeast2');

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  DocumentReference<Map<String, dynamic>> _profile(String uid) =>
      _firestore.collection('arenaProfiles').doc(uid);

  Future<ArenaProfile> ensureProfile() async =>
      ArenaProfile.fromJson(await _call('ensureArenaProfile', const {}));

  Future<Map<String, dynamic>> checkIn() => _call('checkInArena', const {});

  Future<void> syncFavoriteTeams(List<int> teamIds) async {
    await _call('syncFavoriteTeams', {'teamIds': teamIds});
  }

  Stream<ArenaProfile?> profile(String uid) => _profile(uid).snapshots().map(
    (snapshot) =>
        snapshot.exists ? ArenaProfile.fromJson(snapshot.data()!) : null,
  );

  Stream<List<ArenaLeaderboardEntry>> leaderboard() => _firestore
      .collection('arenaLeaderboard')
      .orderBy('points', descending: true)
      .limit(50)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => ArenaLeaderboardEntry.fromJson(doc.data()))
            .toList(),
      );

  Stream<List<ArenaPrediction>> predictions(String uid) =>
      _profile(uid)
          .collection('predictions')
          .orderBy('kickoff', descending: true)
          .limit(30)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => ArenaPrediction.fromJson(doc.id, doc.data()))
                .toList(),
          );

  Stream<List<ArenaHistoryEvent>> history(String uid) =>
      _profile(uid)
          .collection('history')
          .orderBy('createdAt', descending: true)
          .limit(50)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => ArenaHistoryEvent.fromJson(doc.data()))
                .toList(),
          );

  Stream<List<ArenaReward>> inventory(String uid) => _profile(uid)
      .collection('inventory')
      .orderBy('acquiredAt', descending: true)
      .limit(100)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => ArenaReward.fromJson(doc.data()))
            .toList(),
      );

  Future<Map<String, dynamic>> placePrediction({
    required int matchId,
    required int homeGoals,
    required int awayGoals,
  }) => _call('submitPrediction', {
    'matchId': matchId,
    'homeGoals': homeGoals,
    'awayGoals': awayGoals,
  });

  Future<Map<String, dynamic>> getQuiz({int? teamId}) =>
      _call('getArenaQuiz', {'teamId': ?teamId});

  Future<Map<String, dynamic>> submitQuiz({
    required String sessionId,
    required int answer,
  }) => _call('submitArenaQuiz', {'sessionId': sessionId, 'answer': answer});

  Future<Map<String, dynamic>> rewardCatalog(String competitionCode) =>
      _call('getRewardCatalog', {'competitionCode': competitionCode});

  Future<Map<String, dynamic>> redeem(String itemId) =>
      _call('redeemReward', {'itemId': itemId});

  Future<void> updateShowcase({
    String? frameId,
    required List<String> cardIds,
  }) async {
    await _call('updateArenaShowcase', {
      'frameId': frameId,
      'cardIds': cardIds,
    });
  }

  Future<Map<String, dynamic>> _call(
    String name,
    Map<String, dynamic> data,
  ) async {
    try {
      final result = await _functions
          .httpsCallable(name)
          .call<Map<String, dynamic>>(data);
      return result.data;
    } on FirebaseFunctionsException catch (error) {
      // Firebase sometimes returns implementation details such as
      // "internal [0]" as the message. Keep those codes out of the UI and
      // present a stable, actionable explanation instead.
      throw ArenaException(_friendlyCode(error.code));
    }
  }

  String _friendlyCode(String code) => switch (code) {
    'unauthenticated' =>
      'Masuk atau lanjut sebagai tamu untuk menggunakan Arena.',
    'permission-denied' =>
      'Akses ditolak. Periksa akun dan Security Rules Firebase.',
    'resource-exhausted' => 'Batas pemakaian tercapai. Coba lagi nanti.',
    'unavailable' => 'Layanan Arena sementara tidak tersedia.',
    'failed-precondition' => 'Konfigurasi layanan Arena belum lengkap.',
    'not-found' => 'Fungsi Arena belum tersedia. Cloud Functions perlu dideploy ke project Firebase.',
    'internal' => 'Layanan Arena mengalami kendala di server. Jadwal tetap tersedia; kuis berpoin, check-in, toko, dan penyimpanan koleksi memerlukan Cloud Functions yang sehat.',
    _ => 'Permintaan Arena gagal. Coba lagi.',
  };
}

class ArenaException implements Exception {
  const ArenaException(this.message);
  final String message;
  @override
  String toString() => message;
}
