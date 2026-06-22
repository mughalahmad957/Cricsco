import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  static const String _keyActiveMatchId = 'active_match_id';
  static const String _keyActiveTournamentId = 'active_tournament_id';
  static const String _keyActiveMatchStatus = 'active_match_status';

  // Save active match details
  static Future<void> saveActiveMatch({
    required String matchId,
    required String tournamentId,
    required String status,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyActiveMatchId, matchId);
    await prefs.setString(_keyActiveTournamentId, tournamentId);
    await prefs.setString(_keyActiveMatchStatus, status);
  }

  // Get active match ID
  static Future<String?> getActiveMatchId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyActiveMatchId);
  }

  // Get active tournament ID
  static Future<String?> getActiveTournamentId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyActiveTournamentId);
  }

  // Get active match status
  static Future<String?> getActiveMatchStatus() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyActiveMatchStatus);
  }

  // Get all active match details
  static Future<Map<String, String?>> getActiveMatchDetails() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'matchId': prefs.getString(_keyActiveMatchId),
      'tournamentId': prefs.getString(_keyActiveTournamentId),
      'status': prefs.getString(_keyActiveMatchStatus),
    };
  }

  // Clear active match (when match is completed)
  static Future<void> clearActiveMatch() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyActiveMatchId);
    await prefs.remove(_keyActiveTournamentId);
    await prefs.remove(_keyActiveMatchStatus);
  }

  // Check if there's an active match
  static Future<bool> hasActiveMatch() async {
    final matchId = await getActiveMatchId();
    return matchId != null && matchId.isNotEmpty;
  }
}



