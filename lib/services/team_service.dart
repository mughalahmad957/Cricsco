import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/team.dart';

class TeamService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> createTeam(Team team) async {
    try {
      // Validate team data before saving
      if (team.tournamentId.isEmpty) {
        throw Exception('Tournament ID cannot be empty');
      }
      if (team.name.isEmpty) {
        throw Exception('Team name cannot be empty');
      }

      // Create map without id field (Firestore will generate it)
      final teamMap = team.toMap();
      // Remove id if present (Firestore will generate it)
      teamMap.remove('id');

      developer.log('Saving team to Firestore: $teamMap');
      developer.log('Tournament ID: ${team.tournamentId}');

      final docRef = await _firestore.collection('teams').add(teamMap);

      if (docRef.id.isEmpty) {
        throw Exception('Failed to create team: Document ID is empty');
      }

      developer.log('Team saved successfully with ID: ${docRef.id}');

      // Verify the team was saved by reading it back
      final savedDoc = await docRef.get();
      if (!savedDoc.exists) {
        throw Exception('Team was not saved to database');
      }

      developer.log('Team verified in database: ${savedDoc.data()}');
      return docRef.id;
    } catch (e) {
      developer.log('Error in createTeam: $e', error: e);
      // Check if it's a permission error
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('permission') ||
          errorStr.contains('permission_denied') ||
          errorStr.contains('missing or insufficient')) {
        throw Exception(
          'Permission denied. Please check Firestore security rules. '
          'Teams collection should allow write access for authenticated users.',
        );
      }
      rethrow;
    }
  }

  Future<List<Team>> getTeamsByTournament(String tournamentId) async {
    try {
      final snapshot = await _firestore
          .collection('teams')
          .where('tournamentId', isEqualTo: tournamentId)
          .get();

      final teams = snapshot.docs
          .map((doc) => Team.fromMap({'id': doc.id, ...doc.data()}))
          .toList();

      // Sort in memory by createdAt ascending
      teams.sort((a, b) => a.createdAt.compareTo(b.createdAt));

      return teams;
    } catch (e) {
      rethrow;
    }
  }

  Future<Team?> getTeamById(String teamId) async {
    try {
      final doc = await _firestore.collection('teams').doc(teamId).get();

      if (!doc.exists) return null;

      return Team.fromMap({'id': doc.id, ...doc.data()!});
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateTeam(Team team) async {
    try {
      final teamMap = team.toMap();
      // Remove id field for update (we use it in doc() instead)
      teamMap.remove('id');
      await _firestore.collection('teams').doc(team.id).update(teamMap);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteTeam(String teamId) async {
    try {
      // Delete all players in this team first (cascading delete)
      final playersSnapshot = await _firestore
          .collection('players')
          .where('teamId', isEqualTo: teamId)
          .get();
      
      final batch = _firestore.batch();
      
      // Delete all players
      for (var playerDoc in playersSnapshot.docs) {
        batch.delete(playerDoc.reference);
      }
      
      // Delete the team
      batch.delete(_firestore.collection('teams').doc(teamId));
      
      // Commit all deletions
      await batch.commit();
    } catch (e) {
      rethrow;
    }
  }
}
