import 'package:flutter/material.dart';

/// Shared brand-pink verified checkmark badge used consistently
/// next to verified user names across Feed, Profile, Stories, Comments,
/// Reviews, Saved Posts, Groups, Reels, and Profile Viewers.
class VerifiedBadge extends StatelessWidget {
  final double size;
  final Color color;

  static const Color brandColor = Color(0xFFF50083);

  const VerifiedBadge({
    super.key,
    this.size = 16,
    this.color = brandColor,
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
