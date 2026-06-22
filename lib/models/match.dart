class Match {
  final String id;
  final String tournamentId;
  final String team1Id;
  final String team2Id;
  final String team1Name;
  final String team2Name;
  final DateTime matchDate;
  final String venue;
  final String status; // Scheduled, In Progress, Completed
  final int totalOvers;
  final DateTime createdAt;

  Match({
    required this.id,
    required this.tournamentId,
    required this.team1Id,
    required this.team2Id,
    required this.team1Name,
    required this.team2Name,
    required this.matchDate,
    required this.venue,
    required this.status,
    required this.totalOvers,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'tournamentId': tournamentId,
      'team1Id': team1Id,
      'team2Id': team2Id,
      'team1Name': team1Name,
      'team2Name': team2Name,
      'matchDate': matchDate.toIso8601String(),
      'venue': venue,
      'status': status,
      'totalOvers': totalOvers,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Match.fromMap(Map<String, dynamic> map) {
    try {
      return Match(
        id: map['id']?.toString() ?? '',
        tournamentId: map['tournamentId']?.toString() ?? '',
        team1Id: map['team1Id']?.toString() ?? '',
        team2Id: map['team2Id']?.toString() ?? '',
        team1Name: map['team1Name']?.toString() ?? '',
        team2Name: map['team2Name']?.toString() ?? '',
        matchDate: map['matchDate'] != null
            ? (map['matchDate'] is DateTime
                  ? map['matchDate']
                  : DateTime.parse(map['matchDate'].toString()))
            : DateTime.now(),
        venue: map['venue']?.toString() ?? '',
        status: map['status']?.toString() ?? 'Scheduled',
        totalOvers: (map['totalOvers'] ?? 5) is int
            ? map['totalOvers']
            : int.tryParse(map['totalOvers']?.toString() ?? '5') ?? 5,
        createdAt: map['createdAt'] != null
            ? (map['createdAt'] is DateTime
                  ? map['createdAt']
                  : DateTime.parse(map['createdAt'].toString()))
            : DateTime.now(),
      );
    } catch (e) {
      // Return a default Match if parsing fails
      return Match(
        id: map['id']?.toString() ?? '',
        tournamentId: map['tournamentId']?.toString() ?? '',
        team1Id: map['team1Id']?.toString() ?? '',
        team2Id: map['team2Id']?.toString() ?? '',
        team1Name: map['team1Name']?.toString() ?? 'Team 1',
        team2Name: map['team2Name']?.toString() ?? 'Team 2',
        matchDate: DateTime.now(),
        venue: map['venue']?.toString() ?? '',
        status: 'Scheduled',
        totalOvers: 5,
        createdAt: DateTime.now(),
      );
    }
  }
}
