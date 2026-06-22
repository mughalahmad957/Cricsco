class Team {
  final String id;
  final String tournamentId;
  final String name;
  final String captain;
  final String? imageData; // Base64 encoded image data
  final DateTime createdAt;

  Team({
    required this.id,
    required this.tournamentId,
    required this.name,
    required this.captain,
    this.imageData,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    final map = {
      'tournamentId': tournamentId,
      'name': name,
      'captain': captain,
      'imageData': imageData, // Base64 encoded image
      'createdAt': createdAt.toIso8601String(),
    };
    // Only include id if it's not empty (for updates)
    if (id.isNotEmpty) {
      map['id'] = id;
    }
    return map;
  }

  factory Team.fromMap(Map<String, dynamic> map) {
    return Team(
      id: map['id'] ?? '',
      tournamentId: map['tournamentId'] ?? '',
      name: map['name'] ?? '',
      captain: map['captain'] ?? '',
      imageData: map['imageData'], // Base64 encoded image
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}
