import 'dart:typed_data';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/team_service.dart';
import '../services/player_service.dart';
import '../services/storage_service.dart';
import '../models/team.dart';
import '../models/player.dart';

class CreateTeamWithPlayersScreen extends StatefulWidget {
  final String tournamentId;

  const CreateTeamWithPlayersScreen({
    super.key,
    required this.tournamentId,
  });

  @override
  State<CreateTeamWithPlayersScreen> createState() =>
      _CreateTeamWithPlayersScreenState();
}

class _CreateTeamWithPlayersScreenState
    extends State<CreateTeamWithPlayersScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _captainController = TextEditingController();
  final _teamService = TeamService();
  final _playerService = PlayerService();
  final _storageService = StorageService();
  final ImagePicker _imagePicker = ImagePicker();

  List<PlayerData> _players = [];
  bool _isLoading = false;
  String? _teamId;
  XFile? _selectedTeamImage;
  Uint8List? _teamImageBytes;

  @override
  void dispose() {
    _nameController.dispose();
    _captainController.dispose();
    super.dispose();
  }

  Future<void> _pickTeamImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _selectedTeamImage = image;
          _teamImageBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e')),
        );
      }
    }
  }

  Future<void> _takeTeamPhoto() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _selectedTeamImage = image;
          _teamImageBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error taking photo: $e')),
        );
      }
    }
  }

  void _showTeamImageSourceDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Image Source'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickTeamImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () {
                Navigator.pop(context);
                _takeTeamPhoto();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createTeam() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // Validate tournament ID
      if (widget.tournamentId.isEmpty) {
        throw Exception('Tournament ID is invalid');
      }

      // Convert team image to base64 if provided
      String? teamImageData;
      if (_selectedTeamImage != null) {
        try {
          teamImageData = await _storageService.convertImageToBase64(_selectedTeamImage!);
        } catch (e) {
          // Continue even if image conversion fails
          print('Error converting team image: $e');
        }
      }

      final team = Team(
        id: '',
        tournamentId: widget.tournamentId,
        name: _nameController.text.trim(),
        captain: _captainController.text.trim(),
        imageData: teamImageData,
        createdAt: DateTime.now(),
      );

      // Validate team data
      if (team.name.isEmpty) {
        throw Exception('Team name cannot be empty');
      }

      developer.log('Creating team: ${team.name} for tournament: ${widget.tournamentId}');
      
      _teamId = await _teamService.createTeam(team);
      
      developer.log('Team created with ID: $_teamId');
      
      if (_teamId == null || _teamId!.isEmpty) {
        throw Exception('Failed to create team: No ID returned from database');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Team created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
      
      setState(() => _isLoading = false);
    } catch (e) {
      developer.log('Error creating team: $e', error: e);
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating team: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _addPlayer() async {
    final result = await Navigator.of(context).push<PlayerData>(
      MaterialPageRoute(
        builder: (context) => AddPlayerFormScreen(
          tournamentId: widget.tournamentId,
          teamId: _teamId!,
        ),
      ),
    );

    if (result != null) {
      setState(() {
        _players.add(result);
      });
    }
  }

  Future<void> _savePlayers() async {
    if (_teamId == null || _teamId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please create team first')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      for (var playerData in _players) {
        final player = Player(
          id: '',
          teamId: _teamId!,
          tournamentId: widget.tournamentId,
          name: playerData.name,
          jerseyNumber: playerData.jerseyNumber,
          role: playerData.role,
          battingStyle: playerData.battingStyle,
          bowlingStyle: playerData.bowlingStyle,
          createdAt: DateTime.now(),
        );

        final playerId = await _playerService.createPlayer(player);

        // Convert image to base64 if provided
        String? imageData;
        if (playerData.imageFile != null) {
          try {
            imageData = await _storageService.convertImageToBase64(
              playerData.imageFile!,
            );
          } catch (e) {
            // Continue even if image conversion fails
            print('Error converting image: $e');
          }
        }

        // Update player with image data
        if (imageData != null) {
          final updatedPlayer = Player(
            id: playerId,
            teamId: _teamId!,
            tournamentId: widget.tournamentId,
            name: playerData.name,
            jerseyNumber: playerData.jerseyNumber,
            role: playerData.role,
            battingStyle: playerData.battingStyle,
            bowlingStyle: playerData.bowlingStyle,
            imageData: imageData,
            createdAt: DateTime.now(),
          );
          await _playerService.updatePlayer(updatedPlayer);
        }
      }

      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Team and ${_players.length} player(s) created successfully!',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving players: $e')),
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
        title: const Text('Create Team & Players'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_teamId == null) ...[
                const Text(
                  'Step 1: Create Team',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                // Team Picture
                Center(
                  child: GestureDetector(
                    onTap: _showTeamImageSourceDialog,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 60,
                          backgroundColor: Colors.grey.shade300,
                          backgroundImage: _teamImageBytes != null
                              ? MemoryImage(_teamImageBytes!)
                              : null,
                          child: _teamImageBytes == null
                              ? const Icon(Icons.group, size: 60)
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor: Colors.green,
                            child: const Icon(Icons.camera_alt, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: _showTeamImageSourceDialog,
                    child: const Text('Add Team Photo'),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Team Name',
                    prefixIcon: Icon(Icons.group),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter team name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _captainController,
                  decoration: const InputDecoration(
                    labelText: 'Captain Name',
                    prefixIcon: Icon(Icons.person),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter captain name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isLoading ? null : _createTeam,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator()
                      : const Text('Create Team'),
                ),
              ] else ...[
                const Text(
                  'Step 2: Add Players',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Card(
                  color: Colors.green.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Team: ${_nameController.text}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text('Captain: ${_captainController.text}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _addPlayer,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Player'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
                const SizedBox(height: 16),
                if (_players.isNotEmpty) ...[
                  const Text(
                    'Players Added:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ..._players.asMap().entries.map((entry) {
                    final index = entry.key;
                    final player = entry.value;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: player.imageBytes != null
                            ? CircleAvatar(
                                backgroundImage:
                                    MemoryImage(player.imageBytes!),
                              )
                            : CircleAvatar(
                                child: Text('${player.jerseyNumber}'),
                              ),
                        title: Text(player.name),
                        subtitle: Text('${player.role} - #${player.jerseyNumber}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () {
                            setState(() {
                              _players.removeAt(index);
                            });
                          },
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _savePlayers,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.green,
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator()
                        : const Text('Save Team & Players'),
                  ),
                ] else
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Text(
                        'No players added yet.\nTap "Add Player" to add players.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class PlayerData {
  final String name;
  final int jerseyNumber;
  final String role;
  final String battingStyle;
  final String bowlingStyle;
  final XFile? imageFile;
  final Uint8List? imageBytes;

  PlayerData({
    required this.name,
    required this.jerseyNumber,
    required this.role,
    required this.battingStyle,
    required this.bowlingStyle,
    this.imageFile,
    this.imageBytes,
  });
}

class AddPlayerFormScreen extends StatefulWidget {
  final String tournamentId;
  final String teamId;

  const AddPlayerFormScreen({
    super.key,
    required this.tournamentId,
    required this.teamId,
  });

  @override
  State<AddPlayerFormScreen> createState() => _AddPlayerFormScreenState();
}

class _AddPlayerFormScreenState extends State<AddPlayerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _jerseyNumberController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  XFile? _selectedImage;
  Uint8List? _imageBytes;
  String _selectedRole = 'Batsman';
  String _selectedBattingStyle = 'Right-handed';
  String _selectedBowlingStyle = 'Right-arm medium';

  final List<String> _roles = [
    'Batsman',
    'Bowler',
    'All-rounder',
    'Wicket-keeper',
  ];

  final List<String> _battingStyles = [
    'Right-handed',
    'Left-handed',
  ];

  final List<String> _bowlingStyles = [
    'Right-arm fast',
    'Right-arm medium',
    'Right-arm spin',
    'Left-arm fast',
    'Left-arm medium',
    'Left-arm spin',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _jerseyNumberController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _selectedImage = image;
          _imageBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e')),
        );
      }
    }
  }

  Future<void> _takePhoto() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _selectedImage = image;
          _imageBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error taking photo: $e')),
        );
      }
    }
  }

  void _showImageSourceDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Image Source'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () {
                Navigator.pop(context);
                _takePhoto();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _savePlayer() {
    if (!_formKey.currentState!.validate()) return;

    final playerData = PlayerData(
      name: _nameController.text.trim(),
      jerseyNumber: int.parse(_jerseyNumberController.text),
      role: _selectedRole,
      battingStyle: _selectedBattingStyle,
      bowlingStyle: _selectedBowlingStyle,
      imageFile: _selectedImage,
      imageBytes: _imageBytes,
    );

    Navigator.of(context).pop(playerData);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Player'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Profile Picture
              Center(
                child: GestureDetector(
                  onTap: _showImageSourceDialog,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: Colors.grey.shade300,
                        backgroundImage: _imageBytes != null
                            ? MemoryImage(_imageBytes!)
                            : null,
                        child: _imageBytes == null
                            ? const Icon(Icons.person, size: 60)
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          radius: 20,
                          backgroundColor: Colors.green,
                          child: const Icon(Icons.camera_alt, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: _showImageSourceDialog,
                  child: const Text('Add Photo'),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Player Name',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter player name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _jerseyNumberController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Jersey Number',
                  prefixIcon: Icon(Icons.numbers),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter jersey number';
                  }
                  if (int.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Role (Batsman/Bowler)',
                  prefixIcon: Icon(Icons.sports_cricket),
                  border: OutlineInputBorder(),
                ),
                items: _roles.map((role) {
                  return DropdownMenuItem(
                    value: role,
                    child: Text(role),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _selectedRole = value!);
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedBattingStyle,
                decoration: const InputDecoration(
                  labelText: 'Batting Style',
                  prefixIcon: Icon(Icons.sports_baseball),
                  border: OutlineInputBorder(),
                ),
                items: _battingStyles.map((style) {
                  return DropdownMenuItem(
                    value: style,
                    child: Text(style),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _selectedBattingStyle = value!);
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedBowlingStyle,
                decoration: const InputDecoration(
                  labelText: 'Bowling Style',
                  prefixIcon: Icon(Icons.sports_handball),
                  border: OutlineInputBorder(),
                ),
                items: _bowlingStyles.map((style) {
                  return DropdownMenuItem(
                    value: style,
                    child: Text(style),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _selectedBowlingStyle = value!);
                },
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _savePlayer,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Add Player'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

