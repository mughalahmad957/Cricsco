import 'dart:developer';

import 'package:flutter/material.dart';
import '../services/match_service.dart';
import '../services/score_service.dart';
import '../services/local_storage_service.dart';
import '../models/match.dart';
import '../models/match_score.dart';
import '../theme/app_theme.dart';
import 'create_match_screen.dart';
import 'scoring_screen.dart';
import 'match_summary_screen.dart';

class MatchesScreen extends StatefulWidget {
  final String tournamentId;

  const MatchesScreen({super.key, required this.tournamentId});

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  final _matchService = MatchService();
  final _scoreService = ScoreService();
  List<Match> _matches = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMatches();
  }

  Future<void> _loadMatches() async {
    setState(() => _isLoading = true);
    try {
      log('Loading matches for tournament: ${widget.tournamentId}');
      final matches = await _matchService.getMatchesByTournament(widget.tournamentId);
      log('Loaded ${matches.length} matches');
      for (var match in matches) {
        log('Match ID: ${match.id}, Status: ${match.status}, Teams: ${match.team1Name} vs ${match.team2Name}');
      }
      setState(() {
        _matches = matches;
        _isLoading = false;
      });
    } catch (e) {
      log('Error loading matches: $e');
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading matches: $e')),
        );
      }
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'In Progress':
        return Colors.orange;
      case 'Completed':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Future<void> _startMatch(Match match) async {
    try {
      // Validate match ID
      if (match.id.isEmpty) {
        log('Match ID is empty: ${match.team1Name} vs ${match.team2Name}');
        throw Exception('Match ID is invalid. Please refresh and try again.');
      }
      
      log('Starting match with ID: ${match.id}');

      // Update match status to "In Progress"
      final updatedMatch = Match(
        id: match.id,
        tournamentId: match.tournamentId,
        team1Id: match.team1Id,
        team2Id: match.team2Id,
        team1Name: match.team1Name,
        team2Name: match.team2Name,
        matchDate: match.matchDate,
        venue: match.venue,
        status: 'In Progress',
        totalOvers: match.totalOvers,
        createdAt: match.createdAt,
      );

      await _matchService.updateMatch(updatedMatch);

      // Initialize match score if it doesn't exist
      final existingScore = await _scoreService.getMatchScore(match.id);
      if (existingScore == null) {
        if (match.id.isEmpty) {
          throw Exception('Cannot create score: Match ID is empty');
        }
        final initialScore = MatchScore(
          matchId: match.id,
          battingTeamId: match.team1Id, // Team 1 bats first
          bowlingTeamId: match.team2Id,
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
        );
        await _scoreService.createOrUpdateMatchScore(initialScore);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Match started successfully!')),
        );
        _loadMatches();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error starting match: $e')),
        );
        log('Error starting match: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Matches'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _matches.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.event, size: 80, color: Colors.grey),
                      const SizedBox(height: 16),
                      const Text(
                        'No matches yet',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => CreateMatchScreen(
                                tournamentId: widget.tournamentId,
                              ),
                            ),
                          );
                          _loadMatches();
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Add Match'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadMatches,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _matches.length,
                    itemBuilder: (context, index) {
                      final match = _matches[index];
                      return Card(
                        color: AppTheme.surfaceColor,

                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () async {
                            if (match.status == 'In Progress') {
                              // Save to local storage before navigating
                              await LocalStorageService.saveActiveMatch(
                                matchId: match.id,
                                tournamentId: widget.tournamentId,
                                status: 'In Progress',
                              );
                              if (mounted) {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => ScoringScreen(
                                      matchId: match.id,
                                      tournamentId: widget.tournamentId,
                                    ),
                                  ),
                                );
                              }
                            } else if (match.status == 'Completed') {
                              // Navigate to match summary
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => MatchSummaryScreen(
                                    matchId: match.id,
                                    tournamentId: widget.tournamentId,
                                  ),
                                ),
                              );
                            } else if (match.status == 'Scheduled') {
                              // Show dialog to start match
                              _showStartMatchDialog(match);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppTheme.surfaceColorLight,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppTheme.primaryGreen.withOpacity(0.3),
                                      width: 1,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.event,
                                    color: AppTheme.primaryGreen,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${match.team1Name} vs ${match.team2Name}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Venue: ${match.venue}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                      Text(
                                        'Date: ${match.matchDate.day}/${match.matchDate.month}/${match.matchDate.year} • ${match.totalOvers} overs',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _getStatusColor(match.status),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        match.status,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (match.status == 'In Progress' ||
                                        match.status == 'Completed') ...[
                                      const SizedBox(height: 4),
                                      Icon(
                                        Icons.chevron_right,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  color: AppTheme.errorColor,
                                  onPressed: () => _deleteMatch(match),
                                  tooltip: 'Delete Match',
                                ),
                              ],
                            ),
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
              builder: (context) => CreateMatchScreen(
                tournamentId: widget.tournamentId,
              ),
            ),
          );
          _loadMatches();
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Match'),
      ),
    );
  }

  Future<void> _deleteMatch(Match match) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Match'),
          content: Text(
            'Are you sure you want to delete the match between ${match.team1Name} and ${match.team2Name}? This will permanently delete all match data including scores and summaries. This action cannot be undone.',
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
      await _matchService.deleteMatch(match.id);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Match deleted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _loadMatches();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting match: $e')),
        );
      }
    }
  }

  void _showStartMatchDialog(Match match) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Start Match'),
          content: Text(
            'Are you ready to start the match between ${match.team1Name} and ${match.team2Name}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                log(match.id);
                // Store match ID before starting
                final matchId = match.id;
                if (matchId.isEmpty) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Cannot start match: Invalid match ID'),
                      ),
                    );
                  }
                  return;
                }
                await _startMatch(match);
                
                // Save to local storage
                await LocalStorageService.saveActiveMatch(
                  matchId: matchId,
                  tournamentId: widget.tournamentId,
                  status: 'In Progress',
                );
                
                // Navigate to scoring screen after starting
                if (mounted) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => ScoringScreen(
                        matchId: matchId,
                        tournamentId: widget.tournamentId,
                      ),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: const Text('Start Match'),
            ),
          ],
        );
      },
    );
  }
}

