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

  String get muscleGroupLabel => _formatEnum(muscleGroup);
  String get equipmentLabel => _formatEnum(equipment);
  String get exerciseTypeLabel => _formatEnum(exerciseType);

  static String _formatEnum(String value) {
    return value
        .split('_')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }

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
