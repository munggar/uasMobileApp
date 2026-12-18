import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ArenaPracticeStore {
  static const _predictionsKey = 'touchline.arena.practice.predictions.v1';

  Future<List<Map<String, dynamic>>> predictions() async {
    final preferences = await SharedPreferences.getInstance();
    final values = preferences.getStringList(_predictionsKey) ?? const [];
    return values
        .map((value) => jsonDecode(value))
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  Future<void> savePrediction(Map<String, dynamic> prediction) async {
    final preferences = await SharedPreferences.getInstance();
    final existing = await predictions();
    final matchId = prediction['matchId'];
    final next = [
      prediction,
      ...existing.where((row) => row['matchId'] != matchId),
    ].take(50);
    await preferences.setStringList(
      _predictionsKey,
      next.map(jsonEncode).toList(),
    );
  }
}
