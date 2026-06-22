class Player {
  final String id;
  final String teamId;
  final String tournamentId;
  final String name;
  final int jerseyNumber;
  final String role; // Batsman, Bowler, All-rounder, Wicket-keeper
  final String battingStyle; // Right-handed, Left-handed
  final String bowlingStyle; // Right-arm fast, Left-arm spin, etc.
  final String? imageUrl; // Player profile picture URL (deprecated, use imageData)
  final String? imageData; // Base64 encoded image data (Uint8List as base64 string)
  final DateTime createdAt;

  Player({
    required this.id,
    required this.teamId,
    required this.tournamentId,
    required this.name,
    required this.jerseyNumber,
    required this.role,
    required this.battingStyle,
    required this.bowlingStyle,
    this.imageUrl,
    this.imageData,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'teamId': teamId,
      'tournamentId': tournamentId,
      'name': name,
      'jerseyNumber': jerseyNumber,
      'role': role,
      'battingStyle': battingStyle,
      'bowlingStyle': bowlingStyle,
      'imageUrl': imageUrl, // Keep for backward compatibility
      'imageData': imageData, // Base64 encoded image
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Player.fromMap(Map<String, dynamic> map) {
    return Player(
      id: map['id'] ?? '',
      teamId: map['teamId'] ?? '',
      tournamentId: map['tournamentId'] ?? '',
      name: map['name'] ?? '',
      jerseyNumber: map['jerseyNumber'] ?? 0,
      role: map['role'] ?? '',
      battingStyle: map['battingStyle'] ?? '',
      bowlingStyle: map['bowlingStyle'] ?? '',
      imageUrl: map['imageUrl'], // Keep for backward compatibility
      imageData: map['imageData'], // Base64 encoded image
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}
