class PlayerBattingStats {
  final String playerId;
  final String playerName;
  final String teamName;
  final int totalRuns;
  final int totalFours;
  final int totalSixes;
  final int matchesPlayed;
  final double average;

  PlayerBattingStats({
    required this.playerId,
    required this.playerName,
    required this.teamName,
    required this.totalRuns,
    required this.totalFours,
    required this.totalSixes,
    required this.matchesPlayed,
    required this.average,
  });
}

class PlayerBowlingStats {
  final String playerId;
  final String playerName;
  final String teamName;
  final int totalWickets;
  final int totalRuns;
  final double overs;
  final double average;
  final double economy;

  PlayerBowlingStats({
    required this.playerId,
    required this.playerName,
    required this.teamName,
    required this.totalWickets,
    required this.totalRuns,
    required this.overs,
    required this.average,
    required this.economy,
  });
}


