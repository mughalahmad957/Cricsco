class MatchSummary {
  final String id;
  final String matchId;
  final String tournamentId;
  final String team1Id;
  final String team2Id;
  final String team1Name;
  final String team2Name;
  final String venue;
  final DateTime matchDate;
  final DateTime completedAt;
  final int totalOvers;
  
  // Team 1 innings
  final int team1Runs;
  final int team1Wickets;
  final double team1Overs;
  final Map<String, int> team1BatsmanRuns;
  final Map<String, int> team1BatsmanFours;
  final Map<String, int> team1BatsmanSixes;
  final Map<String, int> team1BowlerWickets;
  final Map<String, int> team1BowlerRuns;
  
  // Team 2 innings (if applicable)
  final int? team2Runs;
  final int? team2Wickets;
  final double? team2Overs;
  final Map<String, int>? team2BatsmanRuns;
  final Map<String, int>? team2BatsmanFours;
  final Map<String, int>? team2BatsmanSixes;
  final Map<String, int>? team2BowlerWickets;
  final Map<String, int>? team2BowlerRuns;
  
  final String winner; // Team name or "Draw"
  final String result; // e.g., "Team1 won by X runs" or "Team2 won by X wickets"

  MatchSummary({
    required this.id,
    required this.matchId,
    required this.tournamentId,
    required this.team1Id,
    required this.team2Id,
    required this.team1Name,
    required this.team2Name,
    required this.venue,
    required this.matchDate,
    required this.completedAt,
    required this.totalOvers,
    required this.team1Runs,
    required this.team1Wickets,
    required this.team1Overs,
    required this.team1BatsmanRuns,
    required this.team1BatsmanFours,
    required this.team1BatsmanSixes,
    required this.team1BowlerWickets,
    required this.team1BowlerRuns,
    this.team2Runs,
    this.team2Wickets,
    this.team2Overs,
    this.team2BatsmanRuns,
    this.team2BatsmanFours,
    this.team2BatsmanSixes,
    this.team2BowlerWickets,
    this.team2BowlerRuns,
    required this.winner,
    required this.result,
  });

  Map<String, dynamic> toMap() {
    return {
      'matchId': matchId,
      'tournamentId': tournamentId,
      'team1Id': team1Id,
      'team2Id': team2Id,
      'team1Name': team1Name,
      'team2Name': team2Name,
      'venue': venue,
      'matchDate': matchDate.toIso8601String(),
      'completedAt': completedAt.toIso8601String(),
      'totalOvers': totalOvers,
      'team1Runs': team1Runs,
      'team1Wickets': team1Wickets,
      'team1Overs': team1Overs,
      'team1BatsmanRuns': team1BatsmanRuns,
      'team1BatsmanFours': team1BatsmanFours,
      'team1BatsmanSixes': team1BatsmanSixes,
      'team1BowlerWickets': team1BowlerWickets,
      'team1BowlerRuns': team1BowlerRuns,
      'team2Runs': team2Runs,
      'team2Wickets': team2Wickets,
      'team2Overs': team2Overs,
      'team2BatsmanRuns': team2BatsmanRuns,
      'team2BatsmanFours': team2BatsmanFours,
      'team2BatsmanSixes': team2BatsmanSixes,
      'team2BowlerWickets': team2BowlerWickets,
      'team2BowlerRuns': team2BowlerRuns,
      'winner': winner,
      'result': result,
    };
  }

  factory MatchSummary.fromMap(Map<String, dynamic> map) {
    return MatchSummary(
      id: map['id'] ?? '',
      matchId: map['matchId'] ?? '',
      tournamentId: map['tournamentId'] ?? '',
      team1Id: map['team1Id'] ?? '',
      team2Id: map['team2Id'] ?? '',
      team1Name: map['team1Name'] ?? '',
      team2Name: map['team2Name'] ?? '',
      venue: map['venue'] ?? '',
      matchDate: DateTime.parse(map['matchDate']),
      completedAt: DateTime.parse(map['completedAt']),
      totalOvers: map['totalOvers'] ?? 20,
      team1Runs: map['team1Runs'] ?? 0,
      team1Wickets: map['team1Wickets'] ?? 0,
      team1Overs: (map['team1Overs'] ?? 0).toDouble(),
      team1BatsmanRuns: Map<String, int>.from(map['team1BatsmanRuns'] ?? {}),
      team1BatsmanFours: Map<String, int>.from(map['team1BatsmanFours'] ?? {}),
      team1BatsmanSixes: Map<String, int>.from(map['team1BatsmanSixes'] ?? {}),
      team1BowlerWickets: Map<String, int>.from(map['team1BowlerWickets'] ?? {}),
      team1BowlerRuns: Map<String, int>.from(map['team1BowlerRuns'] ?? {}),
      team2Runs: map['team2Runs'],
      team2Wickets: map['team2Wickets'],
      team2Overs: map['team2Overs']?.toDouble(),
      team2BatsmanRuns: map['team2BatsmanRuns'] != null
          ? Map<String, int>.from(map['team2BatsmanRuns'])
          : null,
      team2BatsmanFours: map['team2BatsmanFours'] != null
          ? Map<String, int>.from(map['team2BatsmanFours'])
          : null,
      team2BatsmanSixes: map['team2BatsmanSixes'] != null
          ? Map<String, int>.from(map['team2BatsmanSixes'])
          : null,
      team2BowlerWickets: map['team2BowlerWickets'] != null
          ? Map<String, int>.from(map['team2BowlerWickets'])
          : null,
      team2BowlerRuns: map['team2BowlerRuns'] != null
          ? Map<String, int>.from(map['team2BowlerRuns'])
          : null,
      winner: map['winner'] ?? '',
      result: map['result'] ?? '',
    );
  }
}


