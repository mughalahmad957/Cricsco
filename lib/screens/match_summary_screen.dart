import 'package:flutter/material.dart';
import '../services/match_summary_service.dart';
import '../services/player_service.dart';
import '../services/score_service.dart';
import '../models/match_summary.dart';
import '../models/match_score.dart';
import '../models/player.dart';
import '../widgets/player_avatar.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class MatchSummaryScreen extends StatefulWidget {
  final String matchId;
  final String tournamentId;

  const MatchSummaryScreen({
    super.key,
    required this.matchId,
    required this.tournamentId,
  });

  @override
  State<MatchSummaryScreen> createState() => _MatchSummaryScreenState();
}

class _MatchSummaryScreenState extends State<MatchSummaryScreen> {
  Future<void> _generatePdf() async {
    if (_summary == null) return;
    final summary = _summary!;
    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        build: (pw.Context context) => [
          pw.Header(level: 0, child: pw.Text('Match Summary')),
          pw.Text('${summary.team1Name} vs ${summary.team2Name}'),
          pw.Text('Date: ${summary.matchDate.day}/${summary.matchDate.month}/${summary.matchDate.year}'),
          pw.Text('Venue: ${summary.venue}'),
          pw.Text('Result: ${summary.result}'),
          pw.SizedBox(height: 20),
          pw.Text('Team 1: ${summary.team1Name}'),
          pw.Text('Runs: ${summary.team1Runs} / Wickets: ${summary.team1Wickets}'),
          pw.Text('Overs: ${summary.team1Overs}'),
          pw.SizedBox(height: 10),
          pw.Text('Team 2: ${summary.team2Name}'),
          pw.Text('Runs: ${summary.team2Runs} / Wickets: ${summary.team2Wickets}'),
          pw.Text('Overs: ${summary.team2Overs}'),
          pw.SizedBox(height: 20),
          pw.Text('Batting - Team 1'),
          pw.Table.fromTextArray(
            headers: ['Player', 'Runs', '4s', '6s'],
            data: summary.team1BatsmanRuns.keys.map((id) => [
              _playersMap[id]?.name ?? 'N/A',
              summary.team1BatsmanRuns[id]?.toString() ?? '0',
              summary.team1BatsmanFours[id]?.toString() ?? '0',
              summary.team1BatsmanSixes[id]?.toString() ?? '0',
            ]).toList(),
          ),
          pw.SizedBox(height: 10),
          if (summary.team2BatsmanRuns != null)
            ...[
              pw.Text('Batting - Team 2'),
              pw.Table.fromTextArray(
                headers: ['Player', 'Runs', '4s', '6s'],
                data: summary.team2BatsmanRuns!.keys.map((id) => [
                  _playersMap[id]?.name ?? 'N/A',
                  summary.team2BatsmanRuns![id]?.toString() ?? '0',
                  summary.team2BatsmanFours?[id]?.toString() ?? '0',
                  summary.team2BatsmanSixes?[id]?.toString() ?? '0',
                ]).toList(),
              ),
            ],
          pw.SizedBox(height: 10),
          pw.Text('Bowling - Team 1'),
          pw.Table.fromTextArray(
            headers: ['Player', 'Wickets'],
            data: summary.team1BowlerWickets.keys.map((id) => [
              _playersMap[id]?.name ?? 'N/A',
              summary.team1BowlerWickets[id]?.toString() ?? '0',
            ]).toList(),
          ),
          pw.SizedBox(height: 10),
          if (summary.team2BowlerWickets != null)
            ...[
              pw.Text('Bowling - Team 2'),
              pw.Table.fromTextArray(
                headers: ['Player', 'Wickets'],
                data: summary.team2BowlerWickets!.keys.map((id) => [
                  _playersMap[id]?.name ?? 'N/A',
                  summary.team2BowlerWickets![id]?.toString() ?? '0',
                ]).toList(),
              ),
            ],
        ],
      ),
    );
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }
  final _summaryService = MatchSummaryService();
  final _playerService = PlayerService();
  final _scoreService = ScoreService();
  
  MatchSummary? _summary;
  MatchScore? _matchScore; // To calculate accurate bowling figures
  Map<String, Player> _playersMap = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    setState(() => _isLoading = true);
    try {
      final summary = await _summaryService.getSummaryByMatchId(widget.matchId);
      final matchScore = await _scoreService.getMatchScore(widget.matchId);
      
      if (summary != null) {
        // Load all players for both teams
        final team1Players = await _playerService.getPlayersByTeam(summary.team1Id);
        final team2Players = await _playerService.getPlayersByTeam(summary.team2Id);
        
        final playersMap = <String, Player>{};
        for (var player in team1Players) {
          playersMap[player.id] = player;
        }
        for (var player in team2Players) {
          playersMap[player.id] = player;
        }
        
        setState(() {
          _summary = summary;
          _matchScore = matchScore;
          _playersMap = playersMap;
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Match summary not found')),
          );
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading summary: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_summary == null) {
      return const Scaffold(
        body: Center(child: Text('Summary not found')),
      );
    }

    final summary = _summary!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Match Summary'),
        actions: [
          if (!_isLoading && _summary != null)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              tooltip: 'Generate PDF',
              onPressed: _generatePdf,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Match Info Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      '${summary.team1Name} vs ${summary.team2Name}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Venue: ${summary.venue}'),
                    Text(
                      'Date: ${summary.matchDate.day}/${summary.matchDate.month}/${summary.matchDate.year}',
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Winner: ${summary.winner}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            summary.result,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // Team 1 Scorecard
            _buildTeamScorecard(
              teamName: summary.team1Name,
              runs: summary.team1Runs,
              wickets: summary.team1Wickets,
              overs: summary.team1Overs,
              batsmanRuns: summary.team1BatsmanRuns,
              batsmanFours: summary.team1BatsmanFours,
              batsmanSixes: summary.team1BatsmanSixes,
              bowlerStats: summary.team1BowlerWickets,
              bowlerRuns: summary.team1BowlerRuns,
            ),
            
            const SizedBox(height: 16),
            
            // Team 2 Scorecard (if available)
            if (summary.team2Runs != null)
              _buildTeamScorecard(
                teamName: summary.team2Name,
                runs: summary.team2Runs!,
                wickets: summary.team2Wickets!,
                overs: summary.team2Overs!,
                batsmanRuns: summary.team2BatsmanRuns ?? {},
                batsmanFours: summary.team2BatsmanFours ?? {},
                batsmanSixes: summary.team2BatsmanSixes ?? {},
                bowlerStats: summary.team2BowlerWickets ?? {},
                bowlerRuns: summary.team2BowlerRuns ?? {},
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamScorecard({
    required String teamName,
    required int runs,
    required int wickets,
    required double overs,
    required Map<String, int> batsmanRuns,
    required Map<String, int> batsmanFours,
    required Map<String, int> batsmanSixes,
    required Map<String, int> bowlerStats,
    required Map<String, int> bowlerRuns,
  }) {
    final oversDisplay = '${overs.toInt()}.${((overs % 1) * 6).toInt()}';
    
    // Calculate accurate bowling figures from balls data for ALL bowlers who bowled
    final bowlingFigures = <String, Map<String, dynamic>>{};
    if (_matchScore != null) {
      // Determine which innings this team bowled in
      final isTeam1 = teamName == _summary!.team1Name;
      final bowlingInnings = isTeam1 ? 2 : 1; // Team 1 bowls in innings 2, Team 2 bowls in innings 1
      
      // Count deliveries, runs, and wickets for ALL bowlers who bowled
      final bowlerDeliveries = <String, int>{};
      final bowlerRunsConceded = <String, int>{};
      final bowlerWicketsTaken = <String, int>{};
      
      for (var ball in _matchScore!.balls) {
        if (ball.innings == bowlingInnings && ball.bowlerId != null) {
          final bowlerId = ball.bowlerId!;
          
          // Count runs (including extras from wides/no-balls)
          bowlerRunsConceded[bowlerId] = (bowlerRunsConceded[bowlerId] ?? 0) + ball.runs;
          
          // Count wickets
          if (ball.isWicket) {
            bowlerWicketsTaken[bowlerId] = (bowlerWicketsTaken[bowlerId] ?? 0) + 1;
          }
          
          // Count legal deliveries (for overs calculation)
          if (ball.isLegalDelivery) {
            bowlerDeliveries[bowlerId] = (bowlerDeliveries[bowlerId] ?? 0) + 1;
          }
        }
      }
      
      // Create bowling figures for ALL bowlers who bowled (even if 0 wickets)
      // Include ALL bowlers who have any ball data (runs, wickets, or deliveries)
      final allBowlerIds = <String>{};
      allBowlerIds.addAll(bowlerDeliveries.keys);
      allBowlerIds.addAll(bowlerRunsConceded.keys);
      allBowlerIds.addAll(bowlerWicketsTaken.keys);
      
      for (var bowlerId in allBowlerIds) {
        final deliveries = bowlerDeliveries[bowlerId] ?? 0;
        final runs = bowlerRunsConceded[bowlerId] ?? 0;
        final wickets = bowlerWicketsTaken[bowlerId] ?? 0;
        
        final oversBowled = deliveries / 6.0;
        final oversInt = oversBowled.toInt();
        final ballsInOver = deliveries % 6;
        final oversDisplay = '$oversInt.$ballsInOver';
        
        bowlingFigures[bowlerId] = {
          'wickets': wickets,
          'runs': runs,
          'overs': oversDisplay,
          'deliveries': deliveries,
        };
      }
      
      // Also include bowlers from bowlerStats who might not have ball data but have stats
      for (var entry in bowlerStats.entries) {
        final playerId = entry.key;
        if (!bowlingFigures.containsKey(playerId)) {
          final wickets = entry.value;
          final runs = bowlerRuns[playerId] ?? 0;
          bowlingFigures[playerId] = {
            'wickets': wickets,
            'runs': runs,
            'overs': '0.0',
            'deliveries': 0,
          };
        } else {
          // Update with stats from summary if they're more accurate
          final wickets = entry.value;
          final runs = bowlerRuns[playerId] ?? 0;
          if (wickets > (bowlingFigures[playerId]!['wickets'] as int) ||
              runs > (bowlingFigures[playerId]!['runs'] as int)) {
            bowlingFigures[playerId]!['wickets'] = wickets;
            bowlingFigures[playerId]!['runs'] = runs;
          }
        }
      }
      
      // Also check bowlerRuns for any bowlers who might have runs but no other data
      for (var entry in bowlerRuns.entries) {
        final playerId = entry.key;
        if (!bowlingFigures.containsKey(playerId)) {
          final runs = entry.value;
          final wickets = bowlerStats[playerId] ?? 0;
          bowlingFigures[playerId] = {
            'wickets': wickets,
            'runs': runs,
            'overs': '0.0',
            'deliveries': 0,
          };
        }
      }
    } else {
      // Fallback if match score not available - use bowlerStats and bowlerRuns
      // Combine both maps to ensure all bowlers are included
      final allBowlerIds = <String>{};
      allBowlerIds.addAll(bowlerStats.keys);
      allBowlerIds.addAll(bowlerRuns.keys);
      
      for (var playerId in allBowlerIds) {
        final wickets = bowlerStats[playerId] ?? 0;
        final runs = bowlerRuns[playerId] ?? 0;
        bowlingFigures[playerId] = {
          'wickets': wickets,
          'runs': runs,
          'overs': '0.0',
          'deliveries': 0,
        };
      }
    }
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              teamName,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$runs/$wickets',
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            Text('Overs: $oversDisplay'),
            const SizedBox(height: 16),
            
            // Batting
            if (batsmanRuns.isNotEmpty) ...[
              const Text(
                'Batting',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ...batsmanRuns.entries.map((entry) {
                final player = _playersMap[entry.key];
                final fours = batsmanFours[entry.key] ?? 0;
                final sixes = batsmanSixes[entry.key] ?? 0;
                return ListTile(
                  leading: PlayerAvatar(
                    player: player,
                    radius: 24,
                  ),
                  title: Text(player?.name ?? 'Unknown Player'),
                  subtitle: (fours > 0 || sixes > 0)
                      ? Text('4s: $fours, 6s: $sixes')
                      : null,
                  trailing: Text(
                    '${entry.value} runs',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                );
              }),
              const SizedBox(height: 16),
            ],
            
            // Bowling Figures - Show ALL bowlers who bowled
            if (bowlingFigures.isNotEmpty) ...[
              const Text(
                'Bowling Figures',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              // Sort bowlers by wickets (descending), then by runs (ascending)
              ...[
                ...bowlingFigures.entries.toList()
                  ..sort((a, b) {
                    final wicketsA = a.value['wickets'] as int;
                    final wicketsB = b.value['wickets'] as int;
                    final runsA = a.value['runs'] as int;
                    final runsB = b.value['runs'] as int;
                    
                    if (wicketsB != wicketsA) {
                      return wicketsB.compareTo(wicketsA); // More wickets first
                    }
                    return runsA.compareTo(runsB); // Fewer runs first if same wickets
                  })
              ].map((entry) {
                final playerId = entry.key;
                final player = _playersMap[playerId];
                final figures = entry.value;
                final wickets = figures['wickets'] as int;
                final runs = figures['runs'] as int;
                final oversBowled = figures['overs'] as String;
                final deliveries = figures['deliveries'] as int;
                
                // Calculate economy rate
                final economy = deliveries > 0 ? (runs / deliveries * 6).toStringAsFixed(2) : '0.00';
                
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: PlayerAvatar(
                      player: player,
                      radius: 24,
                    ),
                    title: Text(
                      player?.name ?? 'Unknown Player',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          'Overs: $oversBowled | Runs: $runs | Wickets: $wickets',
                          style: const TextStyle(fontSize: 14),
                        ),
                        Text(
                          'Economy: $economy',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '$wickets/$runs',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: wickets > 0 ? Colors.green : Colors.grey,
                          ),
                        ),
                        Text(
                          oversBowled,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}

