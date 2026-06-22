import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/player.dart';

class PlayerService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> createPlayer(Player player) async {
    try {
      final docRef = await _firestore.collection('players').add(player.toMap());
      return docRef.id;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Player>> getPlayersByTeam(String teamId) async {
    try {
      final snapshot = await _firestore
          .collection('players')
          .where('teamId', isEqualTo: teamId)
          .get();

      final players = snapshot.docs
          .map((doc) => Player.fromMap({'id': doc.id, ...doc.data()}))
          .toList();

      // Sort in memory by jerseyNumber ascending
      players.sort((a, b) => a.jerseyNumber.compareTo(b.jerseyNumber));

      return players;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Player>> getPlayersByTournament(String tournamentId) async {
    try {
      final snapshot = await _firestore
          .collection('players')
          .where('tournamentId', isEqualTo: tournamentId)
          .get();

      final players = snapshot.docs
          .map((doc) => Player.fromMap({'id': doc.id, ...doc.data()}))
          .toList();

      // Sort in memory by name ascending
      players.sort((a, b) => a.name.compareTo(b.name));

      return players;
    } catch (e) {
      rethrow;
    }
  }

  Future<Player?> getPlayerById(String playerId) async {
    try {
      final doc = await _firestore.collection('players').doc(playerId).get();

      if (!doc.exists) return null;

      return Player.fromMap({'id': doc.id, ...doc.data()!});
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updatePlayer(Player player) async {
    try {
      await _firestore
          .collection('players')
          .doc(player.id)
          .update(player.toMap());
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deletePlayer(String playerId) async {
    try {
      await _firestore.collection('players').doc(playerId).delete();
    } catch (e) {
      rethrow;
    }
  }
}
