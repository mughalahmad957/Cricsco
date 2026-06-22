import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/match.dart';

class MatchService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> createMatch(Match match) async {
    try {
      final docRef = await _firestore.collection('matches').add(match.toMap());
      return docRef.id;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Match>> getMatchesByTournament(String tournamentId) async {
    try {
      final snapshot = await _firestore
          .collection('matches')
          .where('tournamentId', isEqualTo: tournamentId)
          .get();

      final matches = snapshot.docs
          .map((doc) => Match.fromMap({'id': doc.id, ...doc.data()}))
          .toList();

      // Sort in memory by matchDate ascending
      matches.sort((a, b) => a.matchDate.compareTo(b.matchDate));

      return matches;
    } catch (e) {
      rethrow;
    }
  }

  Future<Match?> getMatchById(String matchId) async {
    try {
      final doc = await _firestore.collection('matches').doc(matchId).get();

      if (!doc.exists) return null;

      return Match.fromMap({'id': doc.id, ...doc.data()!});
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateMatch(Match match) async {
    try {
      if (match.id.isEmpty) {
        throw Exception('Match ID cannot be empty when updating');
      }
      await _firestore
          .collection('matches')
          .doc(match.id)
          .update(match.toMap());
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteMatch(String matchId) async {
    try {
      // Delete related match scores and summaries (cascading delete)
      final scoresSnapshot = await _firestore
          .collection('match_scores')
          .where('matchId', isEqualTo: matchId)
          .get();
      
      final summariesSnapshot = await _firestore
          .collection('match_summaries')
          .where('matchId', isEqualTo: matchId)
          .get();

      final batch = _firestore.batch();
      
      // Delete all match scores
      for (var scoreDoc in scoresSnapshot.docs) {
        batch.delete(scoreDoc.reference);
      }
      
      // Delete all match summaries
      for (var summaryDoc in summariesSnapshot.docs) {
        batch.delete(summaryDoc.reference);
      }
      
      // Delete the match
      batch.delete(_firestore.collection('matches').doc(matchId));
      
      // Commit all deletions
      await batch.commit();
    } catch (e) {
      rethrow;
    }
  }
}
