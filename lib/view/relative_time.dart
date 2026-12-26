String relativeTime(DateTime time, {DateTime? now}) {
  final elapsed = (now ?? DateTime.now()).difference(time);
  if (elapsed.inMinutes < 1) return 'ahora';
  if (elapsed.inHours < 1) return 'hace ${elapsed.inMinutes} min';
  if (elapsed.inDays < 1) return 'hace ${elapsed.inHours} h';
  if (elapsed.inDays == 1) return 'ayer';
  return 'hace ${elapsed.inDays} días';
}
