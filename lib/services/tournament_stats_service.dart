import '../services/match_summary_service.dart';
import '../services/player_service.dart';
import '../services/team_service.dart';
import '../models/tournament_stats.dart';

class TournamentStatsService {
  final _matchSummaryService = MatchSummaryService();
  final _playerService = PlayerService();
  final _teamService = TeamService();

  Future<Map<String, dynamic>> getTournamentStatistics(String tournamentId) async {
    try {
      // Get all match summaries for the tournament
      final summaries = await _matchSummaryService.getSummariesByTournament(tournamentId);
      
      if (summaries.isEmpty) {
        return {
          'battingStats': <PlayerBattingStats>[],
          'bowlingStats': <PlayerBowlingStats>[],
          'totalMatches': 0,
        };
      }

      // Aggregate batting statistics
      final battingStatsMap = <String, Map<String, dynamic>>{};
      final bowlingStatsMap = <String, Map<String, dynamic>>{};
      final playerTeamMap = <String, String>{}; // playerId -> teamId
      final playerNameMap = <String, String>{}; // playerId -> playerName
      final teamNameMap = <String, String>{}; // teamId -> teamName

      // Process all match summaries
      for (var summary in summaries) {
        // Team 1 batting stats
        for (var entry in summary.team1BatsmanRuns.entries) {
          final playerId = entry.key;
          final runs = entry.value;
          
          if (!battingStatsMap.containsKey(playerId)) {
            battingStatsMap[playerId] = {
              'runs': 0,
              'fours': 0,
              'sixes': 0,
              'matches': <String>{},
            };
          }
          battingStatsMap[playerId]!['runs'] = 
              (battingStatsMap[playerId]!['runs'] as int) + runs;
          final fours = summary.team1BatsmanFours[playerId] ?? 0;
          final sixes = summary.team1BatsmanSixes[playerId] ?? 0;
          battingStatsMap[playerId]!['fours'] = 
              (battingStatsMap[playerId]!['fours'] as int) + fours;
          battingStatsMap[playerId]!['sixes'] = 
              (battingStatsMap[playerId]!['sixes'] as int) + sixes;
          (battingStatsMap[playerId]!['matches'] as Set<String>).add(summary.matchId);
          playerTeamMap[playerId] = summary.team1Id;
        }

        // Team 2 batting stats
        if (summary.team2BatsmanRuns != null) {
          for (var entry in summary.team2BatsmanRuns!.entries) {
            final playerId = entry.key;
            final runs = entry.value;
            
            if (!battingStatsMap.containsKey(playerId)) {
              battingStatsMap[playerId] = {
                'runs': 0,
                'fours': 0,
                'sixes': 0,
                'matches': <String>{},
              };
            }
            battingStatsMap[playerId]!['runs'] = 
                (battingStatsMap[playerId]!['runs'] as int) + runs;
            final fours = summary.team2BatsmanFours?[playerId] ?? 0;
            final sixes = summary.team2BatsmanSixes?[playerId] ?? 0;
            battingStatsMap[playerId]!['fours'] = 
                (battingStatsMap[playerId]!['fours'] as int) + fours;
            battingStatsMap[playerId]!['sixes'] = 
                (battingStatsMap[playerId]!['sixes'] as int) + sixes;
            (battingStatsMap[playerId]!['matches'] as Set<String>).add(summary.matchId);
            playerTeamMap[playerId] = summary.team2Id;
          }
        }

        // Team 1 bowling stats (bowled to team 2)
        if (summary.team1BowlerWickets.isNotEmpty) {
          for (var entry in summary.team1BowlerWickets.entries) {
            final playerId = entry.key;
            final wickets = entry.value;
            final runs = summary.team1BowlerRuns[playerId] ?? 0;
            
            if (!bowlingStatsMap.containsKey(playerId)) {
              bowlingStatsMap[playerId] = {
                'wickets': 0,
                'runs': 0,
                'overs': 0.0,
                'matches': <String>{},
              };
            }
            bowlingStatsMap[playerId]!['wickets'] = 
                (bowlingStatsMap[playerId]!['wickets'] as int) + wickets;
            bowlingStatsMap[playerId]!['runs'] = 
                (bowlingStatsMap[playerId]!['runs'] as int) + runs;
            if (summary.team2Overs != null) {
              bowlingStatsMap[playerId]!['overs'] = 
                  (bowlingStatsMap[playerId]!['overs'] as double) + summary.team2Overs!;
            }
            (bowlingStatsMap[playerId]!['matches'] as Set<String>).add(summary.matchId);
            playerTeamMap[playerId] = summary.team1Id;
          }
        }

        // Team 2 bowling stats (bowled to team 1)
        if (summary.team2BowlerWickets != null && summary.team2BowlerWickets!.isNotEmpty) {
          for (var entry in summary.team2BowlerWickets!.entries) {
            final playerId = entry.key;
            final wickets = entry.value;
            final runs = summary.team2BowlerRuns?[playerId] ?? 0;
            
            if (!bowlingStatsMap.containsKey(playerId)) {
              bowlingStatsMap[playerId] = {
                'wickets': 0,
                'runs': 0,
                'overs': 0.0,
                'matches': <String>{},
              };
            }
            bowlingStatsMap[playerId]!['wickets'] = 
                (bowlingStatsMap[playerId]!['wickets'] as int) + wickets;
            bowlingStatsMap[playerId]!['runs'] = 
                (bowlingStatsMap[playerId]!['runs'] as int) + runs;
            bowlingStatsMap[playerId]!['overs'] = 
                (bowlingStatsMap[playerId]!['overs'] as double) + summary.team1Overs;
            (bowlingStatsMap[playerId]!['matches'] as Set<String>).add(summary.matchId);
            playerTeamMap[playerId] = summary.team2Id;
          }
        }
      }

      // Load player names and team names
      final allTeamIds = playerTeamMap.values.toSet();
      for (var teamId in allTeamIds) {
        try {
          final team = await _teamService.getTeamById(teamId);
          if (team != null) {
            teamNameMap[teamId] = team.name;
          }
        } catch (e) {
          // Continue if team not found
        }
      }

      final allPlayerIds = {...battingStatsMap.keys, ...bowlingStatsMap.keys};
      for (var playerId in allPlayerIds) {
        try {
          final player = await _playerService.getPlayerById(playerId);
          if (player != null) {
            playerNameMap[playerId] = player.name;
          }
        } catch (e) {
          // Continue if player not found
        }
      }

      // Build batting stats list
      final battingStats = <PlayerBattingStats>[];
      for (var entry in battingStatsMap.entries) {
        final playerId = entry.key;
        final data = entry.value;
        final runs = data['runs'] as int;
        final matches = (data['matches'] as Set<String>).length;
        final teamId = playerTeamMap[playerId] ?? '';
        final teamName = teamNameMap[teamId] ?? 'Unknown Team';
        final playerName = playerNameMap[playerId] ?? 'Unknown Player';
        
        final fours = data['fours'] as int? ?? 0;
        final sixes = data['sixes'] as int? ?? 0;
        battingStats.add(PlayerBattingStats(
          playerId: playerId,
          playerName: playerName,
          teamName: teamName,
          totalRuns: runs,
          totalFours: fours,
          totalSixes: sixes,
          matchesPlayed: matches,
          average: matches > 0 ? runs / matches : 0.0,
        ));
      }

      // Sort batting stats by runs (descending)
      battingStats.sort((a, b) => b.totalRuns.compareTo(a.totalRuns));

      // Build bowling stats list
      final bowlingStats = <PlayerBowlingStats>[];
      for (var entry in bowlingStatsMap.entries) {
        final playerId = entry.key;
        final data = entry.value;
        final wickets = data['wickets'] as int;
        final runs = data['runs'] as int;
        final overs = data['overs'] as double;
        final teamId = playerTeamMap[playerId] ?? '';
        final teamName = teamNameMap[teamId] ?? 'Unknown Team';
        final playerName = playerNameMap[playerId] ?? 'Unknown Player';
        
        bowlingStats.add(PlayerBowlingStats(
          playerId: playerId,
          playerName: playerName,
          teamName: teamName,
          totalWickets: wickets,
          totalRuns: runs,
          overs: overs,
          average: wickets > 0 ? runs / wickets : 0.0,
          economy: overs > 0 ? runs / overs : 0.0,
        ));
      }

      // Sort bowling stats by wickets (descending), then by average (ascending)
      bowlingStats.sort((a, b) {
        if (b.totalWickets != a.totalWickets) {
          return b.totalWickets.compareTo(a.totalWickets);
        }
        return a.average.compareTo(b.average);
      });

      return {
        'battingStats': battingStats,
        'bowlingStats': bowlingStats,
        'totalMatches': summaries.length,
      };
    } catch (e) {
      rethrow;
    }
  }
}

