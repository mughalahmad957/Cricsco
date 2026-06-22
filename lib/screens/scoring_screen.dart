import 'package:flutter/material.dart';
import 'package:nomadscric/theme/app_theme.dart';
import '../services/match_service.dart';
import '../services/score_service.dart';
import '../services/player_service.dart';
import '../services/match_summary_service.dart';
import '../services/local_storage_service.dart';
import '../models/match.dart';
import '../models/match_score.dart';
import '../models/match_summary.dart';
import '../models/player.dart';
import '../widgets/player_avatar.dart';
import 'match_summary_screen.dart';

class ScoringScreen extends StatefulWidget {
  final String matchId;
  final String tournamentId;

  const ScoringScreen({
    super.key,
    required this.matchId,
    required this.tournamentId,
  });

  @override
  State<ScoringScreen> createState() => _ScoringScreenState();
}

class _ScoringScreenState extends State<ScoringScreen> {
  // Free Hit state
  bool _isFreeHit = false;

  final _matchService = MatchService();
  final _scoreService = ScoreService();
  final _playerService = PlayerService();
  final _summaryService = MatchSummaryService();

  Match? _match;
  MatchScore? _score;
  List<Player> _team1Players = [];
  List<Player> _team2Players = [];
  bool _isLoading = true;
  bool _isTeam1Batting = true;
  String? _selectedBatsman1;
  String? _selectedBatsman2;
  String? _selectedBowler;
  int _legalDeliveriesInOver = 0; // Track legal deliveries (0-6)

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData({bool skipFirstInningsCheck = false}) async {
    setState(() => _isLoading = true);
    try {
      // Try to get matchId from widget first, then from local storage
      String matchIdToUse = widget.matchId;
      String tournamentIdToUse = widget.tournamentId;

      if (matchIdToUse.isEmpty) {
        // Try to load from local storage
        final storedMatch = await LocalStorageService.getActiveMatchDetails();
        matchIdToUse = storedMatch['matchId'] ?? '';
        tournamentIdToUse = storedMatch['tournamentId'] ?? widget.tournamentId;

        if (matchIdToUse.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('No active match found')),
            );
            Navigator.of(context).pop();
          }
          return;
        }
      } else {
        // Save to local storage if we have a valid matchId
        await LocalStorageService.saveActiveMatch(
          matchId: matchIdToUse,
          tournamentId: tournamentIdToUse,
          status: 'In Progress',
        );
      }

      // Validate matchId
      if (matchIdToUse.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Invalid match ID')),
          );
          Navigator.of(context).pop();
        }
        return;
      }

      final match = await _matchService.getMatchById(matchIdToUse);
      if (match == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Match not found')),
          );
          // Clear invalid match from storage
          await LocalStorageService.clearActiveMatch();
          Navigator.of(context).pop();
        }
        return;
      }

      // Validate match has valid ID
      if (match.id.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Match ID is invalid')),
          );
          await LocalStorageService.clearActiveMatch();
          Navigator.of(context).pop();
        }
        return;
      }

      // Update local storage with correct match details
      await LocalStorageService.saveActiveMatch(
        matchId: match.id,
        tournamentId: tournamentIdToUse,
        status: match.status,
      );

      _team1Players = await _playerService.getPlayersByTeam(match.team1Id);
      _team2Players = await _playerService.getPlayersByTeam(match.team2Id);

      _score = await _scoreService.getMatchScore(match.id);

      if (_score == null) {
        // Initialize score - use match.id to ensure consistency
        _score = MatchScore(
          matchId: match.id,
          battingTeamId: match.team1Id,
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
          currentOver: 0,
          currentBall: 0,
          innings: 1,
        );
        await _scoreService.createOrUpdateMatchScore(_score!);
      }

      // Update local storage with current match status
      await LocalStorageService.saveActiveMatch(
        matchId: match.id,
        tournamentId: tournamentIdToUse,
        status: match.status,
      );

      _isTeam1Batting = _score!.battingTeamId == match.team1Id;
      _selectedBatsman1 = _score!.currentBatsmen.isNotEmpty
          ? _score!.currentBatsmen[0]
          : null;
      _selectedBatsman2 = _score!.currentBatsmen.length > 1
          ? _score!.currentBatsmen[1]
          : null;
      _selectedBowler = _score!.currentBowler ?? _score!.currentBowler;

      // Calculate legal deliveries in current over
      _legalDeliveriesInOver = _calculateLegalDeliveriesInCurrentOver(_score!);

      // Check if first innings is complete - if so, show dialog immediately
      // BUT only if we're actually in first innings (not second) and not skipping check
      if (!skipFirstInningsCheck && _score != null && _score!.innings == 1 && match.totalOvers > 0) {
        if (_score!.isInningsComplete(match.totalOvers)) {
          // First innings is complete - show dialog
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _score != null && _score!.innings == 1) {
              _showStartSecondInningsDialog();
            }
          });
        }
      }

      // If in second innings, verify team1 data is present
      if (_score != null && _score!.innings == 2) {
        if (_score!.team1Runs == null) {
          // Team1 data is missing - this shouldn't happen, but handle it
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Error: First innings data is missing. Please restart the match.'),
                backgroundColor: Colors.red,
                duration: Duration(seconds: 5),
              ),
            );
          }
          return;
        }
      }

      setState(() {
        _match = match;
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      setState(() => _isLoading = false);
      if (mounted) {
        print('Error loading scoring screen data: $e');
        print('Stack trace: $stackTrace');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading data: ${e.toString()}'),
            duration: const Duration(seconds: 5),
          ),
        );
        // Navigate back if there's a critical error
        Navigator.of(context).pop();
      }
    }
  }

  int _calculateLegalDeliveriesInCurrentOver(MatchScore score) {
    if (score.balls.isEmpty) return 0;

    final currentOver = score.currentOver;
    final currentInnings = score.innings;
    int legalDeliveries = 0;

    for (var ball in score.balls) {
      if (ball.overNumber == currentOver &&
          ball.isLegalDelivery &&
          ball.innings == currentInnings) {
        legalDeliveries++;
      }
    }

    return legalDeliveries;
  }

  Future<void> _addBall(int runs, bool isWicket, String? wicketType, {bool isWide = false, bool isNoBall = false}) async {
    if (_selectedBatsman1 == null ||
        _selectedBatsman2 == null ||
        _selectedBowler == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select batsmen and bowler')),
      );
      return;
    }

    try {
      final currentOver = _score?.currentOver ?? 0;
      final currentBall = _score?.currentBall ?? 0;
      final isLegalDelivery = !isWide && !isNoBall;
      final currentInnings = _score?.innings ?? 1;

      // Store current innings before adding ball to prevent reset
      final wasInSecondInnings = currentInnings == 2;

      final ball = Ball(
        runs: runs,
        isWicket: isWicket,
        wicketType: wicketType,
        batsmanId: _selectedBatsman1,
        bowlerId: _selectedBowler,
        ballNumber: currentBall,
        overNumber: currentOver,
        isWide: isWide,
        isNoBall: isNoBall,
        innings: currentInnings,
      );

      // Free Hit: clear after next legal delivery (unless this ball is a no-ball/wide)
      if (_isFreeHit && isLegalDelivery) {
        setState(() {
          _isFreeHit = false;
        });
      }
      // Update legal deliveries count
      if (isLegalDelivery) {
        _legalDeliveriesInOver++;
      }

      await _scoreService.addBall(
        _score!.matchId, // ✅ ALWAYS use score.matchId
        ball,
        _selectedBatsman1,
        _selectedBatsman2,
      );

      // Update match status
      if (_match != null && _match!.status == 'Scheduled') {
        _match = Match(
          id: _match!.id,
          tournamentId: _match!.tournamentId,
          team1Id: _match!.team1Id,
          team2Id: _match!.team2Id,
          team1Name: _match!.team1Name,
          team2Name: _match!.team2Name,
          matchDate: _match!.matchDate,
          venue: _match!.venue,
          status: 'In Progress',
          totalOvers: _match!.totalOvers,
          createdAt: _match!.createdAt,
        );
        await _matchService.updateMatch(_match!);
        // Update local storage
        await LocalStorageService.saveActiveMatch(
          matchId: _match!.id,
          tournamentId: widget.tournamentId,
          status: 'In Progress',
        );
      }

      // Automatically swap strike on odd runs (1, 3, 5)
      if (isLegalDelivery && runs % 2 == 1) {
        final temp = _selectedBatsman1;
        _selectedBatsman1 = _selectedBatsman2;
        _selectedBatsman2 = temp;
      }

      // Check if over is complete (6 legal deliveries)
      if (isLegalDelivery && _legalDeliveriesInOver >= 6) {
        // End of over - automatically swap strike
        final temp = _selectedBatsman1;
        _selectedBatsman1 = _selectedBatsman2;
        _selectedBatsman2 = temp;

        // Reset legal deliveries for next over
        _legalDeliveriesInOver = 0;

        // Prompt to change bowler
        if (mounted) {
          _showChangeBowlerDialog();
        }
      }

      // Check if innings is complete (5 overs = 30 legal deliveries)
      await _checkInningsCompletion();

      // Reload data but don't show first innings dialog if we were in second innings
      await _loadData(skipFirstInningsCheck: wasInSecondInnings);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding ball: $e')),
        );
      }
    }
  }

  List<Player> get _battingTeamPlayers =>
      _isTeam1Batting ? _team1Players : _team2Players;

  List<Player> get _bowlingTeamPlayers =>
      _isTeam1Batting ? _team2Players : _team1Players;

  String get _battingTeamName =>
      _isTeam1Batting ? _match!.team1Name : _match!.team2Name;

  @override
  Widget build(BuildContext context) {


  Widget buildFreeHitBanner() => AnimatedOpacity(
      opacity: _isFreeHit ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
      child: _isFreeHit
          ? Container(
              margin: const EdgeInsets.only(top: 0, left: 0, right: 0, bottom: 12),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryGreen.withOpacity(0.15),
                    blurRadius: 16,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.flash_on, color: AppTheme.backgroundColor, size: 28),
                  const SizedBox(width: 12),
                  Text(
                    'FREE HIT',
                    style: TextStyle(
                      color: AppTheme.backgroundColor,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
    if (_isLoading || _match == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final score = _score!;
    final currentOver = score.currentOver;
    final currentBall = score.currentBall;
    // Display overs properly (e.g., 2.3 means over 2, ball 4)
    final oversDisplay = '$currentOver.${currentBall}';
    final legalDeliveries = _legalDeliveriesInOver;
    final isOverComplete = legalDeliveries >= 6;
    final isInnings1 = score.innings == 1;
    final targetScore = score.targetScore;
    final isTargetAchieved = score.isTargetAchieved;

    return Scaffold(
      appBar: AppBar(
        title: Text('${_match!.team1Name} vs ${_match!.team2Name}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            buildFreeHitBanner(),
            // Score Card
            Card(
              color: AppTheme.surfaceColor,

              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      _battingTeamName,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (!isInnings1 && targetScore > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Target: $targetScore',
                        style: TextStyle(
                          fontSize: 16,
                          color: isTargetAchieved ? Colors.green : Colors.orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isTargetAchieved
                            ? 'Target Achieved!'
                            : 'Need ${targetScore - score.totalRuns} more runs',
                        style: TextStyle(
                          fontSize: 14,
                          color: isTargetAchieved ? Colors.green : Colors.grey,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      '${score.totalRuns}/${score.totalWickets}',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: isTargetAchieved ? Colors.green : Colors.green,
                      ),
                    ),
                    Text('Overs: $oversDisplay'),
                    if (!isOverComplete)
                      Text(
                        legalDeliveries == 0
                            ? 'Ball 0/6'
                            : 'Ball $legalDeliveries/6',
                        style: TextStyle(
                          color: legalDeliveries == 5 ? Colors.orange : Colors.grey,
                          fontWeight: legalDeliveries == 5 ? FontWeight.bold : FontWeight.normal,
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Over Complete - Change Bowler',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Batsmen Selection
            Card(
              color: AppTheme.surfaceColor,

              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Batsmen',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedBatsman1,
                      decoration: const InputDecoration(
                        labelText: 'Striker',
                        border: OutlineInputBorder(),
                      ),
                      items: _battingTeamPlayers.map((player) {
                        return DropdownMenuItem(
                          value: player.id,
                          child: Row(
                            children: [
                              PlayerAvatar(
                                player: player,
                                radius: 16,
                              ),
                              const SizedBox(width: 12),
                              Text('${player.name} (#${player.jerseyNumber})'),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() => _selectedBatsman1 = value);
                      },
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedBatsman2,
                      decoration: const InputDecoration(
                        labelText: 'Non-Striker',
                        border: OutlineInputBorder(),
                      ),
                      items: _battingTeamPlayers.map((player) {
                        return DropdownMenuItem(
                          value: player.id,
                          child: Row(
                            children: [
                              PlayerAvatar(
                                player: player,
                                radius: 16,
                              ),
                              const SizedBox(width: 12),
                              Text('${player.name} (#${player.jerseyNumber})'),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() => _selectedBatsman2 = value);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Bowler Selection
            Card(
              color: AppTheme.surfaceColor,

              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Bowler',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedBowler,
                      decoration: InputDecoration(
                        labelText: isOverComplete ? 'Bowler (Change Required)' : 'Bowler',
                        border: const OutlineInputBorder(),
                        filled: isOverComplete,
                        fillColor: isOverComplete ? Colors.orange.shade50 : null,
                      ),
                      items: _bowlingTeamPlayers.map((player) {
                        return DropdownMenuItem(
                          value: player.id,
                          child: Row(
                            children: [
                              PlayerAvatar(
                                player: player,
                                radius: 16,
                              ),
                              const SizedBox(width: 12),
                              Text('${player.name} (#${player.jerseyNumber})'),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedBowler = value;
                          // Reset legal deliveries when bowler changes (new over)
                          if (isOverComplete) {
                            _legalDeliveriesInOver = 0;
                          }
                        });
                        // Update bowler in score
                        if (value != null && _score != null) {
                          _updateBowler(value);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Scoring Buttons
            Card(
              color: AppTheme.surfaceColor,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Runs',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildScoreButton('0', () => _addBall(0, false, null)),
                        _buildScoreButton('1', () => _addBall(1, false, null)),
                        _buildScoreButton('2', () => _addBall(2, false, null)),
                        _buildScoreButton('3', () => _addBall(3, false, null)),
                        _buildScoreButton('4', () => _addBall(4, false, null)),
                        _buildScoreButton('6', () => _addBall(6, false, null)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Extras',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildExtraButton('Wide', () => _showWideDialog()),
                        _buildExtraButton('No Ball', () => _showNoBallDialog()),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Wickets',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildWicketButton('Bowled', 'bowled'),
                        _buildWicketButton('Caught', 'caught'),
                        _buildWicketButton('LBW', 'lbw'),
                        _buildWicketButton('Run Out', 'runout'),
                        _buildWicketButton('Stumped', 'stumped'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Score Summary
            if (score.batsmanRuns.isNotEmpty)
              Card(
                color: AppTheme.surfaceColor,

                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Batting Summary',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      ...score.batsmanRuns.entries.map((entry) {
                        final player = _battingTeamPlayers
                            .firstWhere((p) => p.id == entry.key);
                        return ListTile(
                          title: Text(player.name),
                          trailing: Text('${entry.value} runs'),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            // Finish Match Button
            if (_match!.status == 'In Progress' && _score!.innings == 2)
              Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Match Actions',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _finishMatch,
                        icon: const Icon(Icons.flag),
                        label: const Text('Finish Match'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _finishMatch() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Finish Match'),
          content: const Text(
            'Are you sure you want to finish this match? This will generate a match summary and mark the match as completed.',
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
              child: const Text('Finish Match'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || _match == null || _score == null) return;

    try {
      // Generate match summary
      final summary = await _generateMatchSummary();

      // Save summary to database
      await _summaryService.createMatchSummary(summary);

      // Update match status to Completed
      final updatedMatch = Match(
        id: _match!.id,
        tournamentId: _match!.tournamentId,
        team1Id: _match!.team1Id,
        team2Id: _match!.team2Id,
        team1Name: _match!.team1Name,
        team2Name: _match!.team2Name,
        matchDate: _match!.matchDate,
        venue: _match!.venue,
        status: 'Completed',
        totalOvers: _match!.totalOvers,
        createdAt: _match!.createdAt,
      );

      await _matchService.updateMatch(updatedMatch);

      // Clear active match from local storage
      await LocalStorageService.clearActiveMatch();

      if (mounted) {
        // Navigate to match summary screen
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => MatchSummaryScreen(
              matchId: _match!.id,
              tournamentId: widget.tournamentId,
            ),
          ),
        );

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Match completed! Summary saved.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error finishing match: $e')),
        );
      }
    }
  }

  Future<MatchSummary> _generateMatchSummary() async {
    if (_match == null || _score == null) {
      throw Exception('Match or score data is missing');
    }

    // Calculate bowling figures from balls data
    Map<String, int> team1BowlerWickets = {};
    Map<String, int> team1BowlerRuns = {};
    Map<String, int> team2BowlerWickets = {};
    Map<String, int> team2BowlerRuns = {};
    Map<String, int> team1BowlerDeliveries = {}; // For calculating overs
    Map<String, int> team2BowlerDeliveries = {}; // For calculating overs
    
    // Calculate 4s and 6s for each team from balls data
    Map<String, int> team1BatsmanFours = {};
    Map<String, int> team1BatsmanSixes = {};
    Map<String, int> team2BatsmanFours = {};
    Map<String, int> team2BatsmanSixes = {};

    // Process all balls to calculate bowling figures and boundaries
    for (var ball in _score!.balls) {
      if (ball.bowlerId == null) continue;

      if (ball.innings == 1) {
        // Team 2 is bowling to Team 1
        if (ball.bowlerId != null) {
          team2BowlerRuns[ball.bowlerId!] =
              (team2BowlerRuns[ball.bowlerId!] ?? 0) + ball.runs;
          if (ball.isWicket) {
            team2BowlerWickets[ball.bowlerId!] =
                (team2BowlerWickets[ball.bowlerId!] ?? 0) + 1;
          }
          if (ball.isLegalDelivery) {
            team2BowlerDeliveries[ball.bowlerId!] =
                (team2BowlerDeliveries[ball.bowlerId!] ?? 0) + 1;
          }
        }
        // Track 4s and 6s for Team 1 batsmen
        if (ball.batsmanId != null && ball.isLegalDelivery && !ball.isWicket) {
          if (ball.runs == 4) {
            team1BatsmanFours[ball.batsmanId!] =
                (team1BatsmanFours[ball.batsmanId!] ?? 0) + 1;
          } else if (ball.runs == 6) {
            team1BatsmanSixes[ball.batsmanId!] =
                (team1BatsmanSixes[ball.batsmanId!] ?? 0) + 1;
          }
        }
      } else if (ball.innings == 2) {
        // Team 1 is bowling to Team 2
        if (ball.bowlerId != null) {
          team1BowlerRuns[ball.bowlerId!] =
              (team1BowlerRuns[ball.bowlerId!] ?? 0) + ball.runs;
          if (ball.isWicket) {
            team1BowlerWickets[ball.bowlerId!] =
                (team1BowlerWickets[ball.bowlerId!] ?? 0) + 1;
          }
          if (ball.isLegalDelivery) {
            team1BowlerDeliveries[ball.bowlerId!] =
                (team1BowlerDeliveries[ball.bowlerId!] ?? 0) + 1;
          }
        }
        // Track 4s and 6s for Team 2 batsmen
        if (ball.batsmanId != null && ball.isLegalDelivery && !ball.isWicket) {
          if (ball.runs == 4) {
            team2BatsmanFours[ball.batsmanId!] =
                (team2BatsmanFours[ball.batsmanId!] ?? 0) + 1;
          } else if (ball.runs == 6) {
            team2BatsmanSixes[ball.batsmanId!] =
                (team2BatsmanSixes[ball.batsmanId!] ?? 0) + 1;
          }
        }
      }
    }
    
    // Use saved Team 2 bowling figures from MatchScore if available (more reliable)
    if (_score!.team2BowlerWickets != null && _score!.team2BowlerWickets!.isNotEmpty) {
      team2BowlerWickets = Map<String, int>.from(_score!.team2BowlerWickets!);
    }
    if (_score!.team2BowlerRuns != null && _score!.team2BowlerRuns!.isNotEmpty) {
      team2BowlerRuns = Map<String, int>.from(_score!.team2BowlerRuns!);
    }

    // Determine winner and result based on target
    String winner;
    String result;

    if (_score!.innings == 2 && _score!.team1Runs != null) {
      // Two innings match
      final team1Runs = _score!.team1Runs!;
      final team2Runs = _score!.totalRuns;
      final target = team1Runs + 1;

      if (team2Runs >= target) {
        // Team 2 won
        winner = _match!.team2Name;
        final wicketsRemaining = 10 - _score!.totalWickets;
        result = '${_match!.team2Name} won by $wicketsRemaining wicket(s)';
      } else {
        // Team 1 won
        winner = _match!.team1Name;
        final margin = target - team2Runs - 1;
        result = '${_match!.team1Name} won by $margin run(s)';
      }
    } else {
      // Single innings (shouldn't happen, but handle it)
      winner = _match!.team1Name;
      result = '${_match!.team1Name} scored ${_score!.totalRuns}/${_score!.totalWickets}';
    }

    final summary = MatchSummary(
      id: '',
      matchId: _match!.id,
      tournamentId: _match!.tournamentId,
      team1Id: _match!.team1Id,
      team2Id: _match!.team2Id,
      team1Name: _match!.team1Name,
      team2Name: _match!.team2Name,
      venue: _match!.venue,
      matchDate: _match!.matchDate,
      completedAt: DateTime.now(),
      totalOvers: _match!.totalOvers,
      team1Runs: _score!.team1Runs ?? _score!.totalRuns,
      team1Wickets: _score!.team1Wickets ?? _score!.totalWickets,
      team1Overs: _score!.team1Overs ?? _score!.overs,
        team1BatsmanRuns: _score!.team1BatsmanRuns ?? _score!.batsmanRuns,
        team1BatsmanFours: _score!.team1BatsmanFours ?? team1BatsmanFours,
        team1BatsmanSixes: _score!.team1BatsmanSixes ?? team1BatsmanSixes,
      team1BowlerWickets: team1BowlerWickets.isEmpty
          ? (_score!.team1BowlerWickets ?? {})
          : team1BowlerWickets,
      team1BowlerRuns: team1BowlerRuns.isEmpty
          ? (_score!.team1BowlerRuns ?? {})
          : team1BowlerRuns,
      team2Runs: _score!.innings == 2 ? _score!.totalRuns : null,
      team2Wickets: _score!.innings == 2 ? _score!.totalWickets : null,
      team2Overs: _score!.innings == 2 ? _score!.overs : null,
      team2BatsmanRuns: _score!.innings == 2 ? _score!.batsmanRuns : null,
      team2BatsmanFours: _score!.innings == 2 ? _score!.batsmanFours : null,
      team2BatsmanSixes: _score!.innings == 2 ? _score!.batsmanSixes : null,
      team2BowlerWickets: team2BowlerWickets.isEmpty
          ? (_score!.team2BowlerWickets ?? {})
          : team2BowlerWickets,
      team2BowlerRuns: team2BowlerRuns.isEmpty
          ? (_score!.team2BowlerRuns ?? {})
          : team2BowlerRuns,
      winner: winner,
      result: result,
    );

    return summary;
  }

  Widget _buildScoreButton(String label, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppTheme.backgroundColorLight,
        minimumSize: const Size(60, 60),
      ),
      child: Text(label),
    );
  }

  Widget _buildWicketButton(String label, String wicketType) {
    return ElevatedButton(
      onPressed: () => _addBall(0, true, wicketType),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      child: Text(label),
    );
  }

  Widget _buildExtraButton(String label, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      child: Text(label),
    );
  }

  void _showWideDialog() {
    int runsOnWide = 0;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: AppTheme.surfaceColor,
              title: Text(
                'Wide Ball',
                style: TextStyle(color: AppTheme.primaryGreen),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'How many runs scored on this wide?',
                    style: TextStyle(color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (int i = 0; i <= 6; i++)
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              runsOnWide = i;
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: runsOnWide == i
                                ? AppTheme.primaryGreen
                                : AppTheme.surfaceColorLight,
                            foregroundColor: runsOnWide == i
                                ? AppTheme.backgroundColor
                                : AppTheme.textPrimary,
                            minimumSize: const Size(50, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(
                                color: runsOnWide == i
                                    ? AppTheme.primaryGreen
                                    : AppTheme.primaryGreen.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                          ),
                          child: Text('$i'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceColorLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppTheme.primaryGreen.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Wide penalty:',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                        Text(
                          '1 run',
                          style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppTheme.primaryGreen.withOpacity(0.5),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total runs:',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${1 + runsOnWide} runs',
                          style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _addBall(1 + runsOnWide, false, null, isWide: true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: AppTheme.backgroundColor,
                  ),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showNoBallDialog() {
    int runsOnNoBall = 0;
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: AppTheme.surfaceColor,
              title: Text(
                'No Ball',
                style: TextStyle(color: AppTheme.primaryGreen),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'How many runs scored on this no-ball?',
                    style: TextStyle(color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (int i = 0; i <= 6; i++)
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              runsOnNoBall = i;
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: runsOnNoBall == i
                                ? AppTheme.primaryGreen
                                : AppTheme.surfaceColorLight,
                            foregroundColor: runsOnNoBall == i
                                ? AppTheme.backgroundColor
                                : AppTheme.textPrimary,
                            minimumSize: const Size(50, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(
                                color: runsOnNoBall == i
                                    ? AppTheme.primaryGreen
                                    : AppTheme.primaryGreen.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                          ),
                          child: Text('$i'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceColorLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppTheme.primaryGreen.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'No-ball penalty:',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                        Text(
                          '1 run',
                          style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppTheme.primaryGreen.withOpacity(0.5),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total runs:',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${1 + runsOnNoBall} runs',
                          style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    // Total runs = 1 (no-ball penalty) + runs scored on no-ball
                    setState(() {
  _isFreeHit = true;
});
_addBall(1 + runsOnNoBall, false, null, isNoBall: true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: AppTheme.backgroundColor,
                  ),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _checkInningsCompletion() async {
    if (_match == null || _score == null) return;

    final maxOvers = _match!.totalOvers;

    // Check if current innings is complete
    if (_score!.isInningsComplete(maxOvers)) {
      if (_score!.innings == 1) {
        // Team 1 innings complete - show popup dialog to start second innings
        if (mounted) {
          await _showStartSecondInningsDialog();
        }
      } else if (_score!.innings == 2) {
        // Team 2 innings complete - match is over
        await _autoCompleteMatch();
      }
    } else if (_score!.innings == 2 && _score!.isTargetAchieved) {
      // Team 2 achieved target - match is over
      await _autoCompleteMatch();
    }
  }

  Future<void> _showStartSecondInningsDialog() async {
    if (_match == null || _score == null) return;

    final team1Runs = _score!.totalRuns;
    final team1Wickets = _score!.totalWickets;
    final target = team1Runs + 1;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('First Innings Complete!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_match!.team1Name}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Score: $team1Runs/$team1Wickets',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Target for ${_match!.team2Name}:',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$target runs',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Ready to start the second innings?',
                style: TextStyle(fontSize: 14),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await _switchToSecondInnings();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: const Text('Start Second Innings'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _switchToSecondInnings() async {
    if (_match == null || _score == null) return;

    try {
      // Save team 1's innings data
      final team1Score = MatchScore(
        matchId: _score!.matchId,
        battingTeamId: _score!.battingTeamId,
        bowlingTeamId: _score!.bowlingTeamId,
        totalRuns: _score!.totalRuns,
        totalWickets: _score!.totalWickets,
        overs: _score!.overs,
        balls: _score!.balls,
        batsmanRuns: Map<String, int>.from(_score!.batsmanRuns),
        batsmanFours: Map<String, int>.from(_score!.batsmanFours),
        batsmanSixes: Map<String, int>.from(_score!.batsmanSixes),
        bowlerWickets: Map<String, int>.from(_score!.bowlerWickets),
        bowlerRuns: Map<String, int>.from(_score!.bowlerRuns),
        currentBatsmen: [],
        currentBowler: null,
        currentOver: 0,
        currentBall: 0,
        innings: 1,
        team1Runs: _score!.totalRuns,
        team1Wickets: _score!.totalWickets,
        team1Overs: _score!.overs,
        team1BatsmanRuns: Map<String, int>.from(_score!.batsmanRuns),
        team1BowlerWickets: {}, // Will be filled in innings 2
        team1BowlerRuns: {}, // Will be filled in innings 2
      );

      // Initialize team 2 innings
      final team2Score = MatchScore(
        matchId: _score!.matchId,
        battingTeamId: _match!.team2Id, // Team 2 now bats
        bowlingTeamId: _match!.team1Id, // Team 1 now bowls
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
        innings: 2,
        // CRITICAL: force-preserve first innings info through all future scoring events!
        team1Runs: _score!.totalRuns,
        team1Wickets: _score!.totalWickets,
        team1Overs: _score!.overs,
        team1BatsmanRuns: Map<String, int>.from(_score!.batsmanRuns),
        team1BatsmanFours: Map<String, int>.from(_score!.batsmanFours),
        team1BatsmanSixes: Map<String, int>.from(_score!.batsmanSixes),
        team1BowlerWickets: {}, // Will be filled in innings 2
        team1BowlerRuns: {}, // Will be filled in innings 2
        // CRITICAL: Save Team 2's bowling figures from innings 1
        team2BowlerWickets: Map<String, int>.from(_score!.bowlerWickets),
        team2BowlerRuns: Map<String, int>.from(_score!.bowlerRuns),
      );

      await _scoreService.createOrUpdateMatchScore(team2Score);

      // Reset selections for second innings
      _selectedBatsman1 = null;
      _selectedBatsman2 = null;
      _selectedBowler = null;
      _legalDeliveriesInOver = 0;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Second innings started! Target: ${team1Score.totalRuns + 1} runs',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        // Reload data to show second innings
        await _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error switching innings: $e')),
        );
      }
    }
  }


  Future<void> _autoCompleteMatch() async {
    if (_match == null || _score == null) return;

    try {
      // Generate and save match summary
      final summary = await _generateMatchSummary();
      await _summaryService.createMatchSummary(summary);

      // Update match status to Completed
      final updatedMatch = Match(
        id: _match!.id,
        tournamentId: _match!.tournamentId,
        team1Id: _match!.team1Id,
        team2Id: _match!.team2Id,
        team1Name: _match!.team1Name,
        team2Name: _match!.team2Name,
        matchDate: _match!.matchDate,
        venue: _match!.venue,
        status: 'Completed',
        totalOvers: _match!.totalOvers,
        createdAt: _match!.createdAt,
      );

      await _matchService.updateMatch(updatedMatch);

      // Clear active match from local storage
      await LocalStorageService.clearActiveMatch();

      if (mounted) {
        // Navigate to match summary screen
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => MatchSummaryScreen(
              matchId: _match!.id,
              tournamentId: widget.tournamentId,
            ),
          ),
        );

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Match completed! Summary generated.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error completing match: $e')),
        );
      }
    }
  }

  Future<void> _updateBowler(String bowlerId) async {
    if (_score == null) return;

    try {
      final updatedScore = MatchScore(
        matchId: _score!.matchId,
        battingTeamId: _score!.battingTeamId,
        bowlingTeamId: _score!.bowlingTeamId,
        totalRuns: _score!.totalRuns,
        totalWickets: _score!.totalWickets,
        overs: _score!.overs,
        balls: _score!.balls,
        batsmanRuns: _score!.batsmanRuns,
        batsmanFours: _score!.batsmanFours,
        batsmanSixes: _score!.batsmanSixes,
        bowlerWickets: _score!.bowlerWickets,
        bowlerRuns: _score!.bowlerRuns,
        currentBatsmen: _score!.currentBatsmen,
        currentBowler: bowlerId,
        currentOver: _score!.currentOver,
        currentBall: _score!.currentBall,

        // ✅ CRITICAL
        innings: _score!.innings,
        team1Runs: _score!.team1Runs,
        team1Wickets: _score!.team1Wickets,
        team1Overs: _score!.team1Overs,
        team1BatsmanRuns: _score!.team1BatsmanRuns,
        team1BowlerRuns: _score!.team1BowlerRuns,
        team1BowlerWickets: _score!.team1BowlerWickets,
      );

      await _scoreService.createOrUpdateMatchScore(updatedScore);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating bowler: $e')),
        );
      }
    }
  }

  void _showChangeBowlerDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Over Complete'),
          content: const Text(
            '6 legal deliveries completed. Please change the bowler for the next over.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                // The bowler dropdown will be available for selection
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please select a new bowler'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }
}

