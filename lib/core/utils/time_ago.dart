String timeAgo(DateTime date) {
  final now = DateTime.now();
  final diff = now.difference(date);

  if (diff.inSeconds < 60) {
    return 'Just now';
  } else if (diff.inMinutes < 60) {
    return '${diff.inMinutes} min ago';
  } else if (diff.inHours < 24) {
    return '${diff.inHours} h ago';
  } else if (diff.inDays < 7) {
    return '${diff.inDays} d ago';
  } else if (diff.inDays < 30) {
    final weeks = (diff.inDays / 7).floor();
    return '$weeks w ago';
  } else if (diff.inDays < 365) {
    final months = (diff.inDays / 30).floor();
    return '$months mo ago';
  } else {
    final years = (diff.inDays / 365).floor();
    return '$years y ago';
  }
}

/// Compact social timestamp format: Just now, 1m, 50m, 2h, 2d, 13d, 2mo, 1y.
String formatShortTimeAgo(DateTime date, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final diff = reference.difference(date.toLocal());

  if (diff.isNegative || diff.inSeconds < 60) {
    return 'Just now';
  } else if (diff.inMinutes < 60) {
    return '${diff.inMinutes}m';
  } else if (diff.inHours < 24) {
    return '${diff.inHours}h';
  } else if (diff.inDays < 30) {
    return '${diff.inDays}d';
  } else if (diff.inDays < 365) {
    final months = (diff.inDays / 30).floor();
    return '${months}mo';
  } else {
    final years = (diff.inDays / 365).floor();
    return '${years}y';
  }
}
