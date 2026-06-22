import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/team.dart';

class TeamAvatar extends StatelessWidget {
  final Team? team;
  final double radius;
  final Color? backgroundColor;

  const TeamAvatar({
    super.key,
    required this.team,
    this.radius = 30,
    this.backgroundColor,
  });

  Uint8List? _getImageBytes() {
    if (team?.imageData != null && team!.imageData!.isNotEmpty) {
      try {
        return base64Decode(team!.imageData!);
      } catch (e) {
        debugPrint('Error decoding base64 team image: $e');
        return null;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = backgroundColor ?? Colors.grey.shade200;
    final imageBytes = _getImageBytes();

    if (imageBytes == null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: bgColor,
        child: Icon(
          Icons.group,
          size: radius * 1.2,
          color: Colors.grey.shade600,
        ),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: bgColor,
      child: ClipOval(
        child: Image.memory(
          imageBytes,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            debugPrint('TeamAvatar Image Error: ${team?.name} - $error');
            return Container(
              width: radius * 2,
              height: radius * 2,
              color: bgColor,
              child: Icon(
                Icons.group,
                size: radius,
                color: Colors.grey.shade600,
              ),
            );
          },
        ),
      ),
    );
  }
}


