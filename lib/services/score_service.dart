import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/match_score.dart';

class ScoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> createOrUpdateMatchScore(MatchScore score) async {
    try {
      if (score.matchId.isEmpty) {
        throw Exception('Match ID cannot be empty');
      }
      await _firestore
          .collection('matchScores')
          .doc(score.matchId)
          .set(score.toMap(), SetOptions(merge: true));
    } catch (e) {
      rethrow;
    }
  }

  Future<MatchScore?> getMatchScore(String matchId) async {
    try {
      final doc = await _firestore.collection('matchScores').doc(matchId).get();

      if (!doc.exists) return null;

      return MatchScore.fromMap(doc.data()!);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> addBall(
    String matchId,
    Ball ball,
    String? strikerId,
    String? nonStrikerId,
  ) async {
    try {
      final score = await getMatchScore(matchId);
      if (score == null) return;

      final updatedBalls = [...score.balls, ball];
      final updatedRuns = score.totalRuns + ball.runs;
      final updatedWickets = score.totalWickets + (ball.isWicket ? 1 : 0);

      // Calculate overs: count legal deliveries for current innings only
      int totalLegalDeliveries = 0;
      for (var b in updatedBalls) {
        if (b.isLegalDelivery && b.innings == score.innings) {
          totalLegalDeliveries++;
        }
      }
      final updatedOvers = totalLegalDeliveries / 6.0;

      // Update current over and ball
      int currentOver = score.currentOver;
      int currentBall = score.currentBall;

      if (ball.isLegalDelivery) {
        // Legal delivery - increment ball
        currentBall++;
        if (currentBall >= 6) {
          // Over complete - move to next over
          currentOver++;
          currentBall = 0;
        }
      }
      // Wide and No Ball don't increment the ball count

      // Update batsman runs
      final updatedBatsmanRuns = Map<String, int>.from(score.batsmanRuns);
      final updatedBatsmanFours = Map<String, int>.from(score.batsmanFours);
      final updatedBatsmanSixes = Map<String, int>.from(score.batsmanSixes);
      
      if (ball.batsmanId != null) {
        updatedBatsmanRuns[ball.batsmanId!] =
            (updatedBatsmanRuns[ball.batsmanId!] ?? 0) + ball.runs;
        
        // Track 4s and 6s (only for legal deliveries, not extras)
        if (ball.isLegalDelivery && !ball.isWicket) {
          if (ball.runs == 4) {
            updatedBatsmanFours[ball.batsmanId!] =
                (updatedBatsmanFours[ball.batsmanId!] ?? 0) + 1;
          } else if (ball.runs == 6) {
            updatedBatsmanSixes[ball.batsmanId!] =
                (updatedBatsmanSixes[ball.batsmanId!] ?? 0) + 1;
          }
        }
      }

      // Update bowler stats
      final updatedBowlerRuns = Map<String, int>.from(score.bowlerRuns);
      final updatedBowlerWickets = Map<String, int>.from(score.bowlerWickets);
      
      // Also update team1 bowling stats if in innings 2 (Team 1 is bowling)
      final updatedTeam1BowlerRuns = score.team1BowlerRuns != null
          ? Map<String, int>.from(score.team1BowlerRuns!)
          : <String, int>{};
      final updatedTeam1BowlerWickets = score.team1BowlerWickets != null
          ? Map<String, int>.from(score.team1BowlerWickets!)
          : <String, int>{};
      
      if (ball.bowlerId != null) {
        updatedBowlerRuns[ball.bowlerId!] =
            (updatedBowlerRuns[ball.bowlerId!] ?? 0) + ball.runs;
        if (ball.isWicket) {
          updatedBowlerWickets[ball.bowlerId!] =
              (updatedBowlerWickets[ball.bowlerId!] ?? 0) + 1;
        }
        
        // If in innings 2, Team 1 is bowling, so update their bowling stats
        if (score.innings == 2) {
          updatedTeam1BowlerRuns[ball.bowlerId!] =
              (updatedTeam1BowlerRuns[ball.bowlerId!] ?? 0) + ball.runs;
          if (ball.isWicket) {
            updatedTeam1BowlerWickets[ball.bowlerId!] =
                (updatedTeam1BowlerWickets[ball.bowlerId!] ?? 0) + 1;
          }
        }
      }

      // Update batsmen - automatically handle strike rotation
      List<String> updatedBatsmen = List<String>.from(score.currentBatsmen);

      // If new batsmen provided, use them
      if (strikerId != null && nonStrikerId != null) {
        updatedBatsmen = [strikerId, nonStrikerId];
      } else if (updatedBatsmen.isEmpty &&
          strikerId != null &&
          nonStrikerId != null) {
        updatedBatsmen = [strikerId, nonStrikerId];
      }

      // Automatically swap strike on odd runs (only for legal deliveries)
      if (ball.isLegalDelivery &&
          ball.runs % 2 == 1 &&
          updatedBatsmen.length >= 2) {
        final temp = updatedBatsmen[0];
        updatedBatsmen[0] = updatedBatsmen[1];
        updatedBatsmen[1] = temp;
      }

      // Swap at end of over (when moving to next over)
      if (currentBall == 0 &&
          currentOver > score.currentOver &&
          updatedBatsmen.length >= 2) {
        final temp = updatedBatsmen[0];
        updatedBatsmen[0] = updatedBatsmen[1];
        updatedBatsmen[1] = temp;
      }

      final updatedScore = MatchScore(
        matchId: score.matchId,
        battingTeamId: score.battingTeamId,
        bowlingTeamId: score.bowlingTeamId,
        totalRuns: updatedRuns,
        totalWickets: updatedWickets,
        overs: updatedOvers,
        balls: updatedBalls,
        batsmanRuns: updatedBatsmanRuns,
        batsmanFours: updatedBatsmanFours,
        batsmanSixes: updatedBatsmanSixes,
        bowlerWickets: updatedBowlerWickets,
        bowlerRuns: updatedBowlerRuns,
        currentBatsmen: updatedBatsmen,
        currentBowler: score.currentBowler,
        currentOver: currentOver,
        currentBall: currentBall,
        innings: score.innings,
        // CRITICAL: Preserve team1 data in second innings - don't overwrite it!
        team1Runs: score.team1Runs,
        team1Wickets: score.team1Wickets,
        team1Overs: score.team1Overs,
        team1BatsmanRuns: score.team1BatsmanRuns,
        team1BatsmanFours: score.team1BatsmanFours,
        team1BatsmanSixes: score.team1BatsmanSixes,
        team1BowlerWickets: score.innings == 2 ? updatedTeam1BowlerWickets : score.team1BowlerWickets,
        team1BowlerRuns: score.innings == 2 ? updatedTeam1BowlerRuns : score.team1BowlerRuns,
        // CRITICAL: Preserve team2 bowling data from innings 1
        team2BowlerWickets: score.team2BowlerWickets,
        team2BowlerRuns: score.team2BowlerRuns,
      );

      await createOrUpdateMatchScore(updatedScore);
    } catch (e) {
      rethrow;
    }
  }
}
