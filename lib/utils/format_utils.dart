class FormatUtils {
  /// Format view/subscriber counts: 1500 -> "1.5K", 1500000 -> "1.5M", 1500000000 -> "1.5B"
  static String formatCount(String countStr) {
    final count = int.tryParse(countStr) ?? 0;
    if (count >= 1000000000) {
      return '${(count / 1000000000).toStringAsFixed(1)}B';
    } else if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }

  /// Alias for formatCount
  static String formatViews(String countStr) => formatCount(countStr);

  /// Format ISO 8601 duration: PT1H2M30S -> "1:02:30", PT5M30S -> "5:30"
  static String formatDuration(String isoDuration) {
    if (isoDuration.isEmpty) return '';

    final regex = RegExp(r'PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?');
    final match = regex.firstMatch(isoDuration);

    if (match == null) return '';

    final hours = int.tryParse(match.group(1) ?? '') ?? 0;
    final minutes = int.tryParse(match.group(2) ?? '') ?? 0;
    final seconds = int.tryParse(match.group(3) ?? '') ?? 0;

    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
