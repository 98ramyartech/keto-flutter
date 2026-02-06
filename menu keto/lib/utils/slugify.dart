String slugify(String raw, {String prefix = ''}) {
  final base = raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  final cleaned = base
      .replaceAll(RegExp(r'-+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');
  if (cleaned.isEmpty) {
    return '${prefix.isNotEmpty ? prefix : 'item'}_${DateTime.now().millisecondsSinceEpoch}';
  }
  return prefix.isNotEmpty ? '$prefix-$cleaned' : cleaned;
}
