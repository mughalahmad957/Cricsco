import 'dart:developer';
import 'package:flutter/material.dart';
import '../services/match_service.dart';
import '../services/team_service.dart';
import '../models/match.dart';
import '../models/team.dart';

class CreateMatchScreen extends StatefulWidget {
  final String tournamentId;

  const CreateMatchScreen({super.key, required this.tournamentId});

  @override
  State<CreateMatchScreen> createState() => _CreateMatchScreenState();
}

class _CreateMatchScreenState extends State<CreateMatchScreen> {
  final _formKey = GlobalKey<FormState>();
  final _venueController = TextEditingController();
  final _matchService = MatchService();
  final _teamService = TeamService();
  List<Team> _teams = [];
  Team? _selectedTeam1;
  Team? _selectedTeam2;
  DateTime? _matchDate;
  int _totalOvers = 5;
  bool _isLoading = false;
  bool _loadingTeams = true;

  @override
  void initState() {
    super.initState();
    _loadTeams();
  }

  @override
  void dispose() {
    _venueController.dispose();
    super.dispose();
  }

  Future<void> _loadTeams() async {
    try {
      final teams = await _teamService.getTeamsByTournament(widget.tournamentId);
      setState(() {
        _teams = teams;
        _loadingTeams = false;
      });
    } catch (e) {
      setState(() => _loadingTeams = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading teams: $e')),
        );
      }
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _matchDate = picked);
    }
  }

  Future<void> _createMatch() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedTeam1 == null || _selectedTeam2 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both teams')),
      );
      return;
    }
    
    // Validate that different teams are selected
    // Check both by ID and by name to handle edge cases
    final team1Id = _selectedTeam1!.id.trim();
    final team2Id = _selectedTeam2!.id.trim();
    final team1Name = _selectedTeam1!.name.trim();
    final team2Name = _selectedTeam2!.name.trim();
    log('team 1 ${team1Id}');
    log('team 2 ${team2Id}');
    if (team1Id.isEmpty || team2Id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Team IDs are invalid. Please refresh and try again.')),
      );
      return;
    }
    
    if (team1Id == team2Id || team1Name == team2Name) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select different teams')),
      );
      return;
    }
    if (_matchDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select match date')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Validate team IDs
      if (_selectedTeam1!.id.isEmpty || _selectedTeam2!.id.isEmpty) {
        throw Exception('Team IDs are invalid');
      }

      if (widget.tournamentId.isEmpty) {
        throw Exception('Tournament ID is invalid');
      }

      final match = Match(
        id: '',
        tournamentId: widget.tournamentId,
        team1Id: _selectedTeam1!.id,
        team2Id: _selectedTeam2!.id,
        team1Name: _selectedTeam1!.name,
        team2Name: _selectedTeam2!.name,
        matchDate: _matchDate!,
        venue: _venueController.text.trim(),
        status: 'Scheduled',
        totalOvers: _totalOvers,
        createdAt: DateTime.now(),
      );

      log('Creating match with tournamentId: ${widget.tournamentId}');
      log('Team1 ID: ${_selectedTeam1!.id}, Team2 ID: ${_selectedTeam2!.id}');
      
      final matchId = await _matchService.createMatch(match);
      
      log('Match created successfully with ID: $matchId');
      
      if (matchId.isEmpty) {
        throw Exception('Failed to create match: No ID returned');
      }

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Match created successfully')),
        );
      }
    } catch (e) {
      log('Error creating match: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating match: ${e.toString()}'),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Match'),
      ),
      body: _loadingTeams
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<Team>(
                      value: _selectedTeam1,
                      decoration: const InputDecoration(
                        labelText: 'Team 1',
                        prefixIcon: Icon(Icons.group),
                        border: OutlineInputBorder(),
                      ),
                      items: _teams.map((team) {
                        // Disable the option if it's already selected in Team 2
                        final isDisabled = (_selectedTeam2 != null && team.id == _selectedTeam2!.id);
                        return DropdownMenuItem(
                          value: team,
                          enabled: !isDisabled,
                          child: Text(
                            team.name,
                            style: TextStyle(
                              color: isDisabled ? Colors.grey : null,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedTeam1 = value;
                        });
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Please select team 1';
                        }
                        // Check if team 1 is the same as team 2
                        if (_selectedTeam2 != null && 
                            value.id.isNotEmpty && 
                            _selectedTeam2!.id.isNotEmpty &&
                            value.id == _selectedTeam2!.id) {
                          return 'Team 1 must be different from Team 2';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<Team>(
                      value: _selectedTeam2,
                      decoration: const InputDecoration(
                        labelText: 'Team 2',
                        prefixIcon: Icon(Icons.group),
                        border: OutlineInputBorder(),
                      ),
                      items: _teams.map((team) {
                        // Disable the option if it's already selected in Team 1
                        final isDisabled = (_selectedTeam1 != null && 
                            _selectedTeam1!.id.isNotEmpty && 
                            team.id.isNotEmpty && 
                            team.id == _selectedTeam1!.id);
                        return DropdownMenuItem(
                          value: team,
                          enabled: !isDisabled,
                          child: Text(
                            team.name,
                            style: TextStyle(
                              color: isDisabled ? Colors.grey : null,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedTeam2 = value;
                        });
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Please select team 2';
                        }
                        // Check if team 2 is the same as team 1
                        if (_selectedTeam1 != null && 
                            value.id.isNotEmpty && 
                            _selectedTeam1!.id.isNotEmpty &&
                            value.id == _selectedTeam1!.id) {
                          return 'Team 2 must be different from Team 1';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _venueController,
                      decoration: const InputDecoration(
                        labelText: 'Venue',
                        prefixIcon: Icon(Icons.location_on),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter venue';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      title: const Text('Match Date'),
                      subtitle: Text(
                        _matchDate == null
                            ? 'Select match date'
                            : '${_matchDate!.day}/${_matchDate!.month}/${_matchDate!.year}',
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () => _selectDate(context),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                        side: const BorderSide(color: Colors.grey),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      value: _totalOvers,
                      decoration: const InputDecoration(
                        labelText: 'Total Overs',
                        prefixIcon: Icon(Icons.timer),
                        border: OutlineInputBorder(),
                      ),
                      items: [1, 2, 3, 4, 5].map((overs) {
                        return DropdownMenuItem(
                          value: overs,
                          child: Text('$overs overs'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() => _totalOvers = value!);
                      },
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _createMatch,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator()
                          : const Text('Create Match'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

