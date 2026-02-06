import '../state/app_state.dart';

List<String> collectKnownImages(AppState state) {
  final images = <String>{};
  for (final item in state.items) {
    if (item.image.isNotEmpty) images.add(item.image);
  }
  for (final category in state.categories) {
    if (category.image.isNotEmpty) images.add(category.image);
  }
  for (final section in state.sections) {
    if (section.image.isNotEmpty) images.add(section.image);
  }
  for (final profile in state.profiles) {
    if (profile.image.isNotEmpty) images.add(profile.image);
  }
  return images.toList();
}
