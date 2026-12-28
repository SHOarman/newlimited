/// Formats large numeric counters into compact, human-readable strings
/// such as `999`, `1k`, `1.2k`, `10k`, `1.5M`, `10M`, `1B`.
String formatCompactCount(num value) {
  if (value.isNaN || value.isInfinite) return '0';
  final int n = value.round();
  if (n <= 0) return '0';
  if (n < 1000) return n.toString();

  const suffixes = ['k', 'M', 'B', 'T'];
  double scaled = n / 1000.0;
  int tier = 0;

  while (tier < suffixes.length - 1) {
    final bool overflowsTier =
        scaled >= 100 ? scaled.round() >= 1000 : double.parse(scaled.toStringAsFixed(1)) >= 1000;
    if (!overflowsTier) break;
    scaled /= 1000.0;
    tier++;
  }

  final suffix = suffixes[tier];
  if (scaled >= 100) {
    return '${scaled.round()}$suffix';
  }

  final formatted = scaled.toStringAsFixed(1);
  final clean = formatted.endsWith('.0')
      ? formatted.substring(0, formatted.length - 2)
      : formatted;
  return '$clean$suffix';
}
