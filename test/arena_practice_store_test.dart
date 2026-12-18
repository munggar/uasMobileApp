import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:project_uas/features/arena/arena_practice_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'practice predictions persist locally without points or XP fields',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = ArenaPracticeStore();
      await store.savePrediction({
        'matchId': 4,
        'home': 'Club A',
        'away': 'Club B',
        'homeGoals': 2,
        'awayGoals': 1,
        'kickoff': '2026-12-18T10:00:00Z',
      });
      final predictions = await store.predictions();
      expect(predictions.single['matchId'], 4);
      expect(predictions.single.containsKey('points'), isFalse);
      expect(predictions.single.containsKey('xp'), isFalse);
    },
  );

  test(
    'a new practice guess replaces the previous guess for the same match',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = ArenaPracticeStore();
      await store.savePrediction({'matchId': 4, 'homeGoals': 1});
      await store.savePrediction({'matchId': 4, 'homeGoals': 3});
      expect((await store.predictions()).single['homeGoals'], 3);
    },
  );
}
