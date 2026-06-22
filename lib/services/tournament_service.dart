import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/tournament.dart';

class TournamentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> createTournament(Tournament tournament) async {
    try {
      final docRef = await _firestore
          .collection('tournaments')
          .add(tournament.toMap());
      return docRef.id;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Tournament>> getTournamentsByUser(String userId) async {
    try {
      // Query without orderBy to avoid requiring a composite index
      final snapshot = await _firestore
          .collection('tournaments')
          .where('createdBy', isEqualTo: userId)
          .get();

      // Sort in memory by createdAt descending (newest first)
      final tournaments = snapshot.docs
          .map((doc) => Tournament.fromMap({'id': doc.id, ...doc.data()}))
          .toList();

      tournaments.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return tournaments;
    } catch (e) {
      rethrow;
    }
  }

  Future<Tournament?> getTournamentById(String tournamentId) async {
    try {
      final doc = await _firestore
          .collection('tournaments')
          .doc(tournamentId)
          .get();

      if (!doc.exists) return null;

      return Tournament.fromMap({'id': doc.id, ...doc.data()!});
    } catch (e) {
      rethrow;
    }
  }

  Future<Tournament?> getTournamentByIdForUser(
    String tournamentId,
    String userId,
  ) async {
    try {
      final doc = await _firestore
          .collection('tournaments')
          .doc(tournamentId)
          .get();

      if (!doc.exists) return null;

      final data = doc.data()!;
      // Verify the tournament belongs to the user
      if (data['createdBy'] != userId) {
        return null;
      }

      return Tournament.fromMap({'id': doc.id, ...data});
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateTournament(Tournament tournament, String userId) async {
    try {
      // Verify the tournament belongs to the user before updating
      final doc = await _firestore
          .collection('tournaments')
          .doc(tournament.id)
          .get();

      if (!doc.exists || doc.data()!['createdBy'] != userId) {
        throw Exception('You do not have permission to update this tournament');
      }

      await _firestore
          .collection('tournaments')
          .doc(tournament.id)
          .update(tournament.toMap());
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteTournament(String tournamentId, String userId) async {
    try {
      // Verify the tournament belongs to the user before deleting
      final doc = await _firestore
          .collection('tournaments')
          .doc(tournamentId)
          .get();

      if (!doc.exists || doc.data()!['createdBy'] != userId) {
        throw Exception('You do not have permission to delete this tournament');
      }

      // Get all related data to delete (cascading delete)
      final teamsSnapshot = await _firestore
          .collection('teams')
          .where('tournamentId', isEqualTo: tournamentId)
          .get();
      
      final matchesSnapshot = await _firestore
          .collection('matches')
          .where('tournamentId', isEqualTo: tournamentId)
          .get();
      
      final playersSnapshot = await _firestore
          .collection('players')
          .where('tournamentId', isEqualTo: tournamentId)
          .get();
      
      // Get match IDs for deleting scores and summaries
      final matchIds = matchesSnapshot.docs.map((d) => d.id).toList();
      
      // Use batch to delete everything
      final batch = _firestore.batch();
      
      // Delete all players
      for (var playerDoc in playersSnapshot.docs) {
        batch.delete(playerDoc.reference);
      }
      
      // Delete all teams
      for (var teamDoc in teamsSnapshot.docs) {
        batch.delete(teamDoc.reference);
      }
      
      // Delete match scores and summaries if there are matches
      if (matchIds.isNotEmpty) {
        // Delete match scores (need to query in batches if more than 10)
        for (var matchId in matchIds) {
          final scoresSnapshot = await _firestore
              .collection('match_scores')
              .where('matchId', isEqualTo: matchId)
              .get();
          for (var scoreDoc in scoresSnapshot.docs) {
            batch.delete(scoreDoc.reference);
          }
          
          final summariesSnapshot = await _firestore
              .collection('match_summaries')
              .where('matchId', isEqualTo: matchId)
              .get();
          for (var summaryDoc in summariesSnapshot.docs) {
            batch.delete(summaryDoc.reference);
          }
        }
      }
      
      // Delete all matches
      for (var matchDoc in matchesSnapshot.docs) {
        batch.delete(matchDoc.reference);
      }
      
      // Finally, delete the tournament
      batch.delete(_firestore.collection('tournaments').doc(tournamentId));
      
      // Commit all deletions
      await batch.commit();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> finishTournament(String tournamentId, String userId) async {
    try {
      // Verify the tournament belongs to the user
      final doc = await _firestore
          .collection('tournaments')
          .doc(tournamentId)
          .get();

      if (!doc.exists || doc.data()!['createdBy'] != userId) {
        throw Exception('You do not have permission to finish this tournament');
      }

      final tournament = Tournament.fromMap({
        'id': tournamentId,
        ...doc.data()!,
      });

      final updatedTournament = Tournament(
        id: tournament.id,
        name: tournament.name,
        description: tournament.description,
        startDate: tournament.startDate,
        endDate: tournament.endDate,
        createdBy: tournament.createdBy,
        createdAt: tournament.createdAt,
        status: 'Completed',
      );

      await _firestore
          .collection('tournaments')
          .doc(tournamentId)
          .update(updatedTournament.toMap());
    } catch (e) {
      rethrow;
    }
  }
}
