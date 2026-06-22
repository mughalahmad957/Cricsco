class Ball {
  final int runs;
  final bool isWicket;
  final String? wicketType; // bowled, caught, lbw, runout, stumped, etc.
  final String? batsmanId;
  final String? bowlerId;
  final int ballNumber; // 0-5 (0-indexed, so 0-5 means 1-6 balls)
  final int overNumber;
  final bool isWide; // Wide ball (doesn't count as legal delivery)
  final bool isNoBall; // No ball (doesn't count as legal delivery)
  final int innings; // 1 or 2

  Ball({
    required this.runs,
    required this.isWicket,
    this.wicketType,
    this.batsmanId,
    this.bowlerId,
    required this.ballNumber,
    required this.overNumber,
    this.isWide = false,
    this.isNoBall = false,
    this.innings = 1,
  });

  Map<String, dynamic> toMap() {
    return {
      'runs': runs,
      'isWicket': isWicket,
      'wicketType': wicketType,
      'batsmanId': batsmanId,
      'bowlerId': bowlerId,
      'ballNumber': ballNumber,
      'overNumber': overNumber,
      'isWide': isWide,
      'isNoBall': isNoBall,
      'innings': innings,
    };
  }

  factory Ball.fromMap(Map<String, dynamic> map) {
    try {
      return Ball(
        runs: (map['runs'] ?? 0) is int
            ? map['runs']
            : int.tryParse(map['runs']?.toString() ?? '0') ?? 0,
        isWicket: map['isWicket'] == true || map['isWicket'] == 'true',
        wicketType: map['wicketType']?.toString(),
        batsmanId: map['batsmanId']?.toString(),
        bowlerId: map['bowlerId']?.toString(),
        ballNumber: (map['ballNumber'] ?? 0) is int
            ? map['ballNumber']
            : int.tryParse(map['ballNumber']?.toString() ?? '0') ?? 0,
        overNumber: (map['overNumber'] ?? 0) is int
            ? map['overNumber']
            : int.tryParse(map['overNumber']?.toString() ?? '0') ?? 0,
        isWide: map['isWide'] == true || map['isWide'] == 'true',
        isNoBall: map['isNoBall'] == true || map['isNoBall'] == 'true',
        innings: (map['innings'] ?? 1) is int
            ? map['innings']
            : int.tryParse(map['innings']?.toString() ?? '1') ?? 1,
      );
    } catch (e) {
      // Return a default Ball if parsing fails
      return Ball(
        runs: 0,
        isWicket: false,
        wicketType: null,
        batsmanId: null,
        bowlerId: null,
        ballNumber: 0,
        overNumber: 0,
        isWide: false,
        isNoBall: false,
        innings: 1,
      );
    }
  }

  // Check if this is a legal delivery (counts towards the over)
  bool get isLegalDelivery => !isWide && !isNoBall;
}

class MatchScore {
  final String matchId;
  final String battingTeamId;
  final String bowlingTeamId;
  final int totalRuns;
  final int totalWickets;
  final double overs;
  final List<Ball> balls;
  final Map<String, int> batsmanRuns; // playerId -> runs
  final Map<String, int> batsmanFours; // playerId -> number of 4s
  final Map<String, int> batsmanSixes; // playerId -> number of 6s
  final Map<String, int> bowlerWickets; // playerId -> wickets
  final Map<String, int> bowlerRuns; // playerId -> runs conceded
  final List<String> currentBatsmen; // [striker, non-striker]
  final String? currentBowler;
  final int currentOver; // Current over number (0-indexed)
  final int currentBall; // Current ball in over (0-5, where 0-5 = balls 1-6)
  final int innings; // 1 or 2
  final int? team1Runs; // Team 1's total runs (set when innings 1 completes)
  final int? team1Wickets; // Team 1's total wickets
  final double? team1Overs; // Team 1's overs
  final Map<String, int>? team1BatsmanRuns; // Team 1 batting stats
  final Map<String, int>? team1BatsmanFours; // Team 1 batting 4s
  final Map<String, int>? team1BatsmanSixes; // Team 1 batting 6s
  final Map<String, int>?
  team1BowlerWickets; // Team 1 bowling stats (against team 2)
  final Map<String, int>? team1BowlerRuns; // Team 1 bowling runs conceded
  final Map<String, int>?
  team2BowlerWickets; // Team 2 bowling stats (against team 1 in innings 1)
  final Map<String, int>? team2BowlerRuns; // Team 2 bowling runs conceded

  MatchScore({
    required this.matchId,
    required this.battingTeamId,
    required this.bowlingTeamId,
    required this.totalRuns,
    required this.totalWickets,
    required this.overs,
    required this.balls,
    required this.batsmanRuns,
    required this.batsmanFours,
    required this.batsmanSixes,
    required this.bowlerWickets,
    required this.bowlerRuns,
    required this.currentBatsmen,
    this.currentBowler,
    this.currentOver = 0,
    this.currentBall = 0,
    this.innings = 1,
    this.team1Runs,
    this.team1Wickets,
    this.team1Overs,
    this.team1BatsmanRuns,
    this.team1BatsmanFours,
    this.team1BatsmanSixes,
    this.team1BowlerWickets,
    this.team1BowlerRuns,
    this.team2BowlerWickets,
    this.team2BowlerRuns,
  });

  Map<String, dynamic> toMap() {
    return {
      'matchId': matchId,
      'battingTeamId': battingTeamId,
      'bowlingTeamId': bowlingTeamId,
      'totalRuns': totalRuns,
      'totalWickets': totalWickets,
      'overs': overs,
      'balls': balls.map((b) => b.toMap()).toList(),
      'batsmanRuns': batsmanRuns,
      'batsmanFours': batsmanFours,
      'batsmanSixes': batsmanSixes,
      'bowlerWickets': bowlerWickets,
      'bowlerRuns': bowlerRuns,
      'currentBatsmen': currentBatsmen,
      'currentBowler': currentBowler,
      'currentOver': currentOver,
      'currentBall': currentBall,
      'innings': innings,
      'team1Runs': team1Runs,
      'team1Wickets': team1Wickets,
      'team1Overs': team1Overs,
      'team1BatsmanRuns': team1BatsmanRuns,
      'team1BatsmanFours': team1BatsmanFours,
      'team1BatsmanSixes': team1BatsmanSixes,
      'team1BowlerWickets': team1BowlerWickets,
      'team1BowlerRuns': team1BowlerRuns,
      'team2BowlerWickets': team2BowlerWickets,
      'team2BowlerRuns': team2BowlerRuns,
    };
  }

  factory MatchScore.fromMap(Map<String, dynamic> map) {
    try {
      return MatchScore(
        matchId: map['matchId']?.toString() ?? '',
        battingTeamId: map['battingTeamId']?.toString() ?? '',
        bowlingTeamId: map['bowlingTeamId']?.toString() ?? '',
        totalRuns: (map['totalRuns'] ?? 0) is int
            ? map['totalRuns']
            : int.tryParse(map['totalRuns']?.toString() ?? '0') ?? 0,
        totalWickets: (map['totalWickets'] ?? 0) is int
            ? map['totalWickets']
            : int.tryParse(map['totalWickets']?.toString() ?? '0') ?? 0,
        overs: map['overs'] != null
            ? (map['overs'] is double
                  ? map['overs']
                  : (map['overs'] is int
                        ? map['overs'].toDouble()
                        : double.tryParse(map['overs'].toString()) ?? 0.0))
            : 0.0,
        balls:
            (map['balls'] as List<dynamic>?)
                ?.map((b) {
                  try {
                    return Ball.fromMap(b as Map<String, dynamic>);
                  } catch (e) {
                    return null;
                  }
                })
                .whereType<Ball>()
                .toList() ??
            [],
        batsmanRuns: map['batsmanRuns'] != null && map['batsmanRuns'] is Map
            ? Map<String, int>.from(
                (map['batsmanRuns'] as Map).map(
                  (key, value) => MapEntry(
                    key.toString(),
                    value is int
                        ? value
                        : (int.tryParse(value.toString()) ?? 0),
                  ),
                ),
              )
            : {},
        batsmanFours: map['batsmanFours'] != null && map['batsmanFours'] is Map
            ? Map<String, int>.from(
                (map['batsmanFours'] as Map).map(
                  (key, value) => MapEntry(
                    key.toString(),
                    value is int
                        ? value
                        : (int.tryParse(value.toString()) ?? 0),
                  ),
                ),
              )
            : {},
        batsmanSixes: map['batsmanSixes'] != null && map['batsmanSixes'] is Map
            ? Map<String, int>.from(
                (map['batsmanSixes'] as Map).map(
                  (key, value) => MapEntry(
                    key.toString(),
                    value is int
                        ? value
                        : (int.tryParse(value.toString()) ?? 0),
                  ),
                ),
              )
            : {},
        bowlerWickets:
            map['bowlerWickets'] != null && map['bowlerWickets'] is Map
            ? Map<String, int>.from(
                (map['bowlerWickets'] as Map).map(
                  (key, value) => MapEntry(
                    key.toString(),
                    value is int
                        ? value
                        : (int.tryParse(value.toString()) ?? 0),
                  ),
                ),
              )
            : {},
        bowlerRuns: map['bowlerRuns'] != null && map['bowlerRuns'] is Map
            ? Map<String, int>.from(
                (map['bowlerRuns'] as Map).map(
                  (key, value) => MapEntry(
                    key.toString(),
                    value is int
                        ? value
                        : (int.tryParse(value.toString()) ?? 0),
                  ),
                ),
              )
            : {},
        currentBatsmen:
            map['currentBatsmen'] != null && map['currentBatsmen'] is List
            ? List<String>.from(
                (map['currentBatsmen'] as List).map((e) => e.toString()),
              )
            : [],
        currentBowler: map['currentBowler']?.toString(),
        currentOver: (map['currentOver'] ?? 0) is int
            ? map['currentOver']
            : int.tryParse(map['currentOver']?.toString() ?? '0') ?? 0,
        currentBall: (map['currentBall'] ?? 0) is int
            ? map['currentBall']
            : int.tryParse(map['currentBall']?.toString() ?? '0') ?? 0,
        innings: (map['innings'] ?? 1) is int
            ? map['innings']
            : int.tryParse(map['innings']?.toString() ?? '1') ?? 1,
        team1Runs: map['team1Runs'] != null
            ? ((map['team1Runs'] is int)
                  ? map['team1Runs']
                  : int.tryParse(map['team1Runs'].toString()))
            : null,
        team1Wickets: map['team1Wickets'] != null
            ? ((map['team1Wickets'] is int)
                  ? map['team1Wickets']
                  : int.tryParse(map['team1Wickets'].toString()))
            : null,
        team1Overs: map['team1Overs'] != null
            ? (map['team1Overs'] is double
                  ? map['team1Overs']
                  : (map['team1Overs'] is int
                        ? map['team1Overs'].toDouble()
                        : double.tryParse(map['team1Overs'].toString())))
            : null,
        team1BatsmanRuns:
            map['team1BatsmanRuns'] != null && map['team1BatsmanRuns'] is Map
            ? Map<String, int>.from(
                (map['team1BatsmanRuns'] as Map).map(
                  (key, value) => MapEntry(
                    key.toString(),
                    value is int
                        ? value
                        : (int.tryParse(value.toString()) ?? 0),
                  ),
                ),
              )
            : null,
        team1BatsmanFours:
            map['team1BatsmanFours'] != null && map['team1BatsmanFours'] is Map
            ? Map<String, int>.from(
                (map['team1BatsmanFours'] as Map).map(
                  (key, value) => MapEntry(
                    key.toString(),
                    value is int
                        ? value
                        : (int.tryParse(value.toString()) ?? 0),
                  ),
                ),
              )
            : null,
        team1BatsmanSixes:
            map['team1BatsmanSixes'] != null && map['team1BatsmanSixes'] is Map
            ? Map<String, int>.from(
                (map['team1BatsmanSixes'] as Map).map(
                  (key, value) => MapEntry(
                    key.toString(),
                    value is int
                        ? value
                        : (int.tryParse(value.toString()) ?? 0),
                  ),
                ),
              )
            : null,
        team1BowlerWickets:
            map['team1BowlerWickets'] != null &&
                map['team1BowlerWickets'] is Map
            ? Map<String, int>.from(
                (map['team1BowlerWickets'] as Map).map(
                  (key, value) => MapEntry(
                    key.toString(),
                    value is int
                        ? value
                        : (int.tryParse(value.toString()) ?? 0),
                  ),
                ),
              )
            : null,
        team1BowlerRuns:
            map['team1BowlerRuns'] != null && map['team1BowlerRuns'] is Map
            ? Map<String, int>.from(
                (map['team1BowlerRuns'] as Map).map(
                  (key, value) => MapEntry(
                    key.toString(),
                    value is int
                        ? value
                        : (int.tryParse(value.toString()) ?? 0),
                  ),
                ),
              )
            : null,
        team2BowlerWickets:
            map['team2BowlerWickets'] != null &&
                map['team2BowlerWickets'] is Map
            ? Map<String, int>.from(
                (map['team2BowlerWickets'] as Map).map(
                  (key, value) => MapEntry(
                    key.toString(),
                    value is int
                        ? value
                        : (int.tryParse(value.toString()) ?? 0),
                  ),
                ),
              )
            : null,
        team2BowlerRuns:
            map['team2BowlerRuns'] != null && map['team2BowlerRuns'] is Map
            ? Map<String, int>.from(
                (map['team2BowlerRuns'] as Map).map(
                  (key, value) => MapEntry(
                    key.toString(),
                    value is int
                        ? value
                        : (int.tryParse(value.toString()) ?? 0),
                  ),
                ),
              )
            : null,
      );
    } catch (e) {
      // Return a default MatchScore if parsing fails
      return MatchScore(
        matchId: map['matchId']?.toString() ?? '',
        battingTeamId: map['battingTeamId']?.toString() ?? '',
        bowlingTeamId: map['bowlingTeamId']?.toString() ?? '',
        totalRuns: 0,
        totalWickets: 0,
        overs: 0.0,
        balls: [],
        batsmanRuns: {},
        batsmanFours: {},
        batsmanSixes: {},
        bowlerWickets: {},
        bowlerRuns: {},
        currentBatsmen: [],
        currentBowler: null,
        currentOver: 0,
        currentBall: 0,
        innings: 1,
      );
    }
  }

  // Get target score for team 2 (team 1 runs + 1)
  int get targetScore => team1Runs != null ? team1Runs! + 1 : 0;

  // Check if team 2 has achieved target
  bool get isTargetAchieved {
    if (innings == 2 && team1Runs != null) {
      return totalRuns >= targetScore;
    }
    return false;
  }

  // Check if innings is complete (5 overs = 30 legal deliveries)
  bool isInningsComplete(int maxOvers) {
    final maxLegalDeliveries = maxOvers * 6;
    int legalDeliveries = 0;
    for (var ball in balls) {
      if (ball.isLegalDelivery && ball.innings == this.innings) {
        legalDeliveries++;
      }
    }
    return legalDeliveries >= maxLegalDeliveries || totalWickets >= 10;
  }
}
