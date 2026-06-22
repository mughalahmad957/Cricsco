import 'dart:developer';

import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/tournament_service.dart';
import '../services/local_storage_service.dart';
import '../models/tournament.dart';
import '../theme/app_theme.dart';
import 'tournament_detail_screen.dart';
import 'create_tournament_screen.dart';
import 'scoring_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _authService = AuthService();
  final _tournamentService = TournamentService();
  List<Tournament> _tournaments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTournaments();
    _checkActiveMatch();
  }

  Future<void> _checkActiveMatch() async {
    final hasActive = await LocalStorageService.hasActiveMatch();
    if (hasActive && mounted) {
      final matchDetails = await LocalStorageService.getActiveMatchDetails();
      final matchId = matchDetails['matchId'];
      final tournamentId = matchDetails['tournamentId'];
      final status = matchDetails['status'];
      
      if (matchId != null && 
          matchId.isNotEmpty && 
          tournamentId != null && 
          status == 'In Progress') {
        // Show a dialog to resume the match
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showResumeMatchDialog(matchId, tournamentId);
        });
      }
    }
  }

  void _showResumeMatchDialog(String matchId, String tournamentId) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Active Match Found'),
          content: const Text(
            'You have an active match in progress. Would you like to resume?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                // Clear if user doesn't want to resume
                LocalStorageService.clearActiveMatch();
              },
              child: const Text('No'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => ScoringScreen(
                      matchId: matchId,
                      tournamentId: tournamentId,
                    ),
                  ),
                );
              },
              child: const Text('Resume Match'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _loadTournaments() async {
    final user = _authService.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);
    try {
      final tournaments = await _tournamentService.getTournamentsByUser(user.uid);
      setState(() {
        _tournaments = tournaments;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading tournaments: $e')),
        );
        log('Error loading tournaments: $e');
      }
    }
  }

  Future<void> _signOut() async {
    await _authService.signOut();
    if (mounted) {
      Navigator.of(context).pushReplacementNamed('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tournaments'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
            tooltip: 'Sign Out',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _tournaments.isEmpty
              ? Container(
                child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceColor,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.primaryGreen.withOpacity(0.3),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.tour,
                              size: 80,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'No tournaments yet',
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Create your first tournament to get started',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 32),
                          ElevatedButton.icon(
                            onPressed: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const CreateTournamentScreen(),
                                ),
                              );
                              _loadTournaments();
                            },
                            icon: const Icon(Icons.add),
                            label: const Text('Create Tournament'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryGreen,
                              foregroundColor: AppTheme.backgroundColor,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 32,
                                vertical: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              )
              : RefreshIndicator(
                  onRefresh: _loadTournaments,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _tournaments.length,
                    itemBuilder: (context, index) {
                      final tournament = _tournaments[index];
                      final isActive = tournament.status == 'Active';
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) =>
                                    TournamentDetailScreen(tournamentId: tournament.id),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? AppTheme.primaryGreen.withOpacity(0.2)
                                        : AppTheme.surfaceColor,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.tour,
                                    color: isActive
                                        ? AppTheme.primaryGreen
                                        : AppTheme.textSecondary,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tournament.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        tournament.description,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                          color: AppTheme.textSecondary,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isActive
                                              ? AppTheme.successColor.withOpacity(0.2)
                                              : AppTheme.surfaceColor,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          tournament.status,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: isActive
                                                ? AppTheme.successColor
                                                : AppTheme.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right,
                                  color: AppTheme.textSecondary,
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
              builder: (context) => const CreateTournamentScreen(),
            ),
          );
          _loadTournaments();
        },
        icon: const Icon(Icons.add),
        label: const Text('New Tournament'),
      ),
    );
  }
}

