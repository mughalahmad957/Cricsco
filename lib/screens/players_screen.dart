import 'package:flutter/material.dart';
import '../services/player_service.dart';
import '../models/player.dart';
import '../theme/app_theme.dart';
import '../widgets/player_avatar.dart';
import 'create_player_screen.dart';

class PlayersScreen extends StatefulWidget {
  final String tournamentId;
  final String teamId;
  final String teamName;

  const PlayersScreen({
    super.key,
    required this.tournamentId,
    required this.teamId,
    required this.teamName,
  });

  @override
  State<PlayersScreen> createState() => _PlayersScreenState();
}

class _PlayersScreenState extends State<PlayersScreen> {
  final _playerService = PlayerService();
  List<Player> _players = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPlayers();
  }

  Future<void> _loadPlayers() async {
    setState(() => _isLoading = true);
    try {
      final players = await _playerService.getPlayersByTeam(widget.teamId);
      setState(() {
        _players = players;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading players: $e')),
        );
      }
    }
  }

  Future<void> _deletePlayer(Player player) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Player'),
          content: Text(
            'Are you sure you want to delete ${player.name}? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _playerService.deletePlayer(player.id);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Player deleted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _loadPlayers();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting player: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.teamName),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _players.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.person, size: 80, color: Colors.grey),
                      const SizedBox(height: 16),
                      const Text(
                        'No players yet',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => CreatePlayerScreen(
                                tournamentId: widget.tournamentId,
                                teamId: widget.teamId,
                              ),
                            ),
                          );
                          _loadPlayers();
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Add Player'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadPlayers,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _players.length,
                    itemBuilder: (context, index) {
                      final player = _players[index];
                      return Card(
                        color: AppTheme.surfaceColor,

                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: PlayerAvatar(
                            player: player,
                            radius: 30,
                          ),
                          title: Text(
                            player.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Role: ${player.role}'),
                              Text('Batting: ${player.battingStyle}'),
                              Text('Bowling: ${player.bowlingStyle}'),
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deletePlayer(player),
                            tooltip: 'Delete Player',
                          ),
                        ),
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => CreatePlayerScreen(
                tournamentId: widget.tournamentId,
                teamId: widget.teamId,
              ),
            ),
          );
          _loadPlayers();
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Player'),
      ),
    );
  }
}

