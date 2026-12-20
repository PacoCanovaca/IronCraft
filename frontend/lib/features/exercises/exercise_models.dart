import 'package:ironcraft/core/l10n/app_strings.dart';

class Exercise {
  const Exercise({
    required this.id,
    required this.slug,
    required this.name,
    required this.muscleGroup,
    required this.equipment,
    required this.exerciseType,
    this.description,
    this.animationUrl,
  });

  final String id;
  final String slug;
  final String name;
  final String? description;
  final String? animationUrl;
  final String muscleGroup;
  final String equipment;
  final String exerciseType;

  bool get isCompound => exerciseType == 'compound';

  /// Returns a static, non-animated first-frame image URL for catalog cards.
  String? get thumbnailUrl {
    final url = animationUrl;
    if (url == null || url.isEmpty) return null;
    const marker = '/image/upload/';
    if (url.contains('res.cloudinary.com') && url.contains(marker)) {
      return url.replaceFirst(marker, '${marker}pg_1,f_png,w_360/');
    }
    return url;
  }

  String get displayName => AppStrings.exerciseName(slug, name);
  String? get displayDescription =>
      AppStrings.exerciseDescription(slug, description);
  String get muscleGroupLabel => AppStrings.muscleGroup(muscleGroup);
  String get equipmentLabel => AppStrings.equipment(equipment);
  String get exerciseTypeLabel => AppStrings.exerciseType(exerciseType);

  factory Exercise.fromJson(Map<String, dynamic> json) {
    return Exercise(
      id: json['id'] as String,
      slug: json['slug'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      animationUrl: json['animation_url'] as String?,
      muscleGroup: json['muscle_group'] as String,
      equipment: json['equipment'] as String,
      exerciseType: json['exercise_type'] as String,
    );
  }
}
