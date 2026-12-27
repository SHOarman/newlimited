import 'package:flutter/material.dart';

/// Shared Twitter/Facebook-style blue verified checkmark badge used consistently
/// next to verified user names across Feed, Profile, Stories, Comments,
/// Reviews, Saved Posts, and Profile Viewers.
class VerifiedBadge extends StatelessWidget {
  final double size;
  final Color color;

  const VerifiedBadge({
    super.key,
    this.size = 16,
    this.color = const Color(0xFF1DA1F2),
  });

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.verified,
      color: color,
      size: size,
    );
  }
}
