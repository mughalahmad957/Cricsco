import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/match_summary.dart';

class MatchSummaryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> createMatchSummary(MatchSummary summary) async {
    try {
      final docRef = await _firestore
          .collection('matchSummaries')
          .add(summary.toMap());
      return docRef.id;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<MatchSummary>> getSummariesByTournament(String tournamentId) async {
    try {
      final snapshot = await _firestore
          .collection('matchSummaries')
          .where('tournamentId', isEqualTo: tournamentId)
          .get();

      final summaries = snapshot.docs
          .map((doc) => MatchSummary.fromMap({'id': doc.id, ...doc.data()}))
          .toList();

      // Sort by completed date descending (newest first)
      summaries.sort((a, b) => b.completedAt.compareTo(a.completedAt));

      return summaries;
    } catch (e) {
      rethrow;
    }
  }

  Future<MatchSummary?> getSummaryByMatchId(String matchId) async {
    try {
      final snapshot = await _firestore
          .collection('matchSummaries')
          .where('matchId', isEqualTo: matchId)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      return MatchSummary.fromMap({
        'id': snapshot.docs.first.id,
        ...snapshot.docs.first.data(),
      });
    } catch (e) {
      rethrow;
    }
  }
}



