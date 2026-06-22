import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/player.dart';

class PlayerAvatar extends StatefulWidget {
  final Player? player;
  final double radius;
  final Color? backgroundColor;
  final bool showJerseyNumber;

  const PlayerAvatar({
    super.key,
    required this.player,
    this.radius = 30,
    this.backgroundColor,
    this.showJerseyNumber = true,
  });

  @override
  State<PlayerAvatar> createState() => _PlayerAvatarState();
}

class _PlayerAvatarState extends State<PlayerAvatar> {
  bool _hasError = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _validateAndLoadImage();
  }

  @override
  void didUpdateWidget(PlayerAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reset error state if player or image data changes
    if (oldWidget.player?.imageData != widget.player?.imageData ||
        oldWidget.player?.imageUrl != widget.player?.imageUrl) {
      setState(() {
        _hasError = false;
        _isLoading = true;
      });
      _validateAndLoadImage();
    }
  }

  void _validateAndLoadImage() {
    // Check if we have image data (base64) or imageUrl (for backward compatibility)
    final hasImageData = widget.player?.imageData != null && 
                        widget.player!.imageData!.isNotEmpty;
    final hasImageUrl = widget.player?.imageUrl != null && 
                       widget.player!.imageUrl!.isNotEmpty;
    
    if (!hasImageData && !hasImageUrl) {
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    } else {
      setState(() {
        _hasError = false;
        _isLoading = true;
      });
    }
  }

  Uint8List? _getImageBytes() {
    // Prefer imageData (base64) over imageUrl
    if (widget.player?.imageData != null && widget.player!.imageData!.isNotEmpty) {
      try {
        return base64Decode(widget.player!.imageData!);
      } catch (e) {
        debugPrint('Error decoding base64 image: $e');
        return null;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.backgroundColor ?? Colors.grey.shade200;
    final jerseyNumber = widget.player?.jerseyNumber ?? 0;

    // Get image bytes from base64 data
    final imageBytes = _getImageBytes();
    
    // Show fallback if no image data or error
    if (imageBytes == null || _hasError) {
      return _buildFallbackAvatar(bgColor, jerseyNumber);
    }

    // Display image using Image.memory
    if (_isLoading && mounted) {
      Future.microtask(() {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      });
    }

    return Container(
      width: widget.radius * 2,
      height: widget.radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bgColor,
        image: imageBytes != null
            ? DecorationImage(
          image: MemoryImage(imageBytes!),
          fit: BoxFit.fill, // now the full image fits inside the circle
        )
            : null,
      ),
      child: (imageBytes == null || _hasError)
          ? (widget.showJerseyNumber && widget.player?.jerseyNumber != null
          ? Center(
        child: Text(
          '${widget.player!.jerseyNumber}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade700,
            fontSize: widget.radius * 0.6,
          ),
        ),
      )
          : Icon(
        Icons.person,
        size: widget.radius * 1.2,
        color: Colors.grey.shade600,
      ))
          : null,
    );
  }

  Widget _buildFallbackAvatar(Color bgColor, int jerseyNumber) {
    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: bgColor,
      child: _buildFallbackContent(bgColor, jerseyNumber),
    );
  }

  Widget _buildFallbackContent(Color bgColor, int jerseyNumber) {
    if (widget.showJerseyNumber && jerseyNumber > 0) {
      return Text(
        '$jerseyNumber',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.grey.shade700,
          fontSize: widget.radius * 0.8,
        ),
      );
    }

    return Icon(
      Icons.person,
      size: widget.radius * 1.2,
      color: Colors.grey.shade600,
    );
  }
}