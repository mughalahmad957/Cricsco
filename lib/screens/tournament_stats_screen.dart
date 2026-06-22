import 'package:flutter/material.dart';
import '../services/tournament_stats_service.dart';
import '../services/player_service.dart';
import '../models/tournament_stats.dart';
import '../models/player.dart';
import '../theme/app_theme.dart';
import '../widgets/player_avatar.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class TournamentStatsScreen extends StatefulWidget {
  final String tournamentId;
  final String tournamentName;

  const TournamentStatsScreen({
    super.key,
    required this.tournamentId,
    required this.tournamentName,
  });

  @override
  State<TournamentStatsScreen> createState() => _TournamentStatsScreenState();
}

class _TournamentStatsScreenState extends State<TournamentStatsScreen> {
  Future<void> _generatePdfReport() async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        build: (pw.Context context) => [
          pw.Header(level: 0, child: pw.Text('${widget.tournamentName} Statistics')),
          pw.Text('Total Matches: $_totalMatches'),
          pw.SizedBox(height: 20),
          pw.Text('Top Batting Stats'),
          pw.Table.fromTextArray(
            headers: ['Player', 'Runs', '4s', '6s', 'Avg', 'SR'],
            data: _battingStats.map((stat) => [
              _playersMap[stat.playerId]?.name ?? 'N/A',
              stat.totalRuns.toString(),
              stat.totalFours.toString(),
              stat.totalSixes.toString(),
              stat.average.toStringAsFixed(1),
              // strikeRate not defined, leave blank
              '-',
            ]).toList(),
          ),
          pw.SizedBox(height: 30),
          pw.Text('Top Bowling Stats'),
          pw.Table.fromTextArray(
            headers: ['Player', 'Wkts', 'Runs', 'Eco', 'Avg'],
            data: _bowlingStats.map((stat) => [
              _playersMap[stat.playerId]?.name ?? 'N/A',
              stat.totalWickets.toString(),
              stat.totalRuns.toString(),
              stat.economy.toStringAsFixed(2),
              stat.average.toStringAsFixed(2),
            ]).toList(),
          ),
        ],
      ),
    );
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  final _statsService = TournamentStatsService();
  final _playerService = PlayerService();
  List<PlayerBattingStats> _battingStats = [];
  List<PlayerBowlingStats> _bowlingStats = [];
  Map<String, Player> _playersMap = {}; // playerId -> Player
  int _totalMatches = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    setState(() => _isLoading = true);
    try {
      final stats = await _statsService.getTournamentStatistics(widget.tournamentId);
      
      // Load all player data to get images
      final allPlayerIds = <String>{};
      for (var battingStat in stats['battingStats'] as List<PlayerBattingStats>) {
        allPlayerIds.add(battingStat.playerId);
      }
      for (var bowlingStat in stats['bowlingStats'] as List<PlayerBowlingStats>) {
        allPlayerIds.add(bowlingStat.playerId);
      }
      
      // Load players
      final playersMap = <String, Player>{};
      for (var playerId in allPlayerIds) {
        try {
          final player = await _playerService.getPlayerById(playerId);
          if (player != null) {
            playersMap[playerId] = player;
          }
        } catch (e) {
          // Continue if player not found
        }
      }
      
      setState(() {
        _battingStats = stats['battingStats'] as List<PlayerBattingStats>;
        _bowlingStats = stats['bowlingStats'] as List<PlayerBowlingStats>;
        _totalMatches = stats['totalMatches'] as int;
        _playersMap = playersMap;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading statistics: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.tournamentName} - Statistics'),
        actions: [
          if (!_isLoading && _totalMatches > 0)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              tooltip: 'Generate PDF',
              onPressed: _generatePdfReport,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _totalMatches == 0
              ? const Center(
                  child: Text(
                    'No completed matches yet.\nStatistics will be available after matches are completed.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                )
              : DefaultTabController(
                  length: 2,
                  child: Column(
                    children: [
                      Container(
                        color: Colors.green,
                        child: const TabBar(
                          labelColor: Colors.white,
                          unselectedLabelColor: Colors.white70,
                          indicatorColor: Colors.white,
                          tabs: [
                            Tab(icon: Icon(Icons.sports_baseball), text: 'Batting'),
                            Tab(icon: Icon(Icons.sports_handball), text: 'Bowling'),
                          ],
                        ),
                      ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            _buildBattingStats(),
                            _buildBowlingStats(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildBattingStats() {
    if (_battingStats.isEmpty) {
      return const Center(
        child: Text(
          'No batting statistics available',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    final topScorer = _battingStats.first;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Scorer Card
          Card(
            color: AppTheme.surfaceColor,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    '🏆 Top Scorer',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  PlayerAvatar(
                    player: _playersMap[topScorer.playerId],
                    radius: 40,
                    backgroundColor: Colors.amber,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    topScorer.playerName,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  Text(
                    topScorer.teamName,
                    style: const TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${topScorer.totalRuns} runs',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${topScorer.matchesPlayed} matches • Avg: ${topScorer.average.toStringAsFixed(1)}',
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  if (topScorer.totalFours > 0 || topScorer.totalSixes > 0)
                    Text(
                      '4s: ${topScorer.totalFours} • 6s: ${topScorer.totalSixes}',
                      style: const TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'All Batsmen (Sorted by Runs)',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ..._battingStats.asMap().entries.map((entry) {
            final index = entry.key;
            final stats = entry.value;
            final isTopScorer = index == 0;
            
            return Card(

              margin: const EdgeInsets.only(bottom: 8),
              color: AppTheme.surfaceColor,
              child: ListTile(
                leading: PlayerAvatar(
                  player: _playersMap[stats.playerId],
                  radius: 28,
                  backgroundColor: isTopScorer ? Colors.amber.shade100 : Colors.grey.shade200,
                ),
                title: Text(
                  stats.playerName,
                  style: TextStyle(
                    fontWeight: isTopScorer ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                subtitle: Text(
                  '${stats.teamName} • ${stats.matchesPlayed} matches${stats.totalFours > 0 || stats.totalSixes > 0 ? ' • 4s: ${stats.totalFours}, 6s: ${stats.totalSixes}' : ''}',
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${stats.totalRuns} runs',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      'Avg: ${stats.average.toStringAsFixed(1)}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildBowlingStats() {
    if (_bowlingStats.isEmpty) {
      return const Center(
        child: Text(
          'No bowling statistics available',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    final topBowler = _bowlingStats.first;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Bowler Card
          Card(
            color: Colors.blue.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    '🏆 Most Wickets',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  PlayerAvatar(
                    player: _playersMap[topBowler.playerId],
                    radius: 40,
                    backgroundColor: Colors.blue,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    topBowler.playerName,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                  Text(
                    topBowler.teamName,
                    style: const TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${topBowler.totalWickets} wickets',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${topBowler.totalRuns} runs • ${topBowler.overs.toStringAsFixed(1)} overs',
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  Text(
                    'Avg: ${topBowler.average.toStringAsFixed(1)} • Economy: ${topBowler.economy.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'All Bowlers (Sorted by Wickets)',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ..._bowlingStats.asMap().entries.map((entry) {
            final index = entry.key;
            final stats = entry.value;
            final isTopBowler = index == 0;
            
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              color: isTopBowler ? Colors.blue.shade50 : null,
              child: ListTile(
                leading: PlayerAvatar(
                  player: _playersMap[stats.playerId],
                  radius: 28,
                  backgroundColor: isTopBowler ? Colors.blue.shade100 : Colors.grey.shade200,
                ),
                title: Text(
                  stats.playerName,
                  style: TextStyle(
                    fontWeight: isTopBowler ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                subtitle: Text('${stats.teamName}'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${stats.totalWickets}/${stats.totalRuns}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      'O: ${stats.overs.toStringAsFixed(1)} • Avg: ${stats.average.toStringAsFixed(1)}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}


