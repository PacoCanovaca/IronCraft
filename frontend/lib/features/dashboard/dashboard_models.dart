import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/features/routines/routine_models.dart';

class TopExerciseItem {
  const TopExerciseItem({
    required this.exerciseId,
    required this.slug,
    required this.name,
    required this.muscleGroup,
    required this.equipment,
    this.animationUrl,
    required this.sessionsCount,
    required this.completedSetsCount,
  });

  final String exerciseId;
  final String slug;
  final String name;
  final String muscleGroup;
  final String equipment;
  final String? animationUrl;
  final int sessionsCount;
  final int completedSetsCount;

  String? get thumbnailUrl {
    final url = animationUrl;
    if (url == null || url.isEmpty) return null;
    const marker = '/image/upload/';
    if (url.contains('res.cloudinary.com') && url.contains(marker)) {
      return url.replaceFirst(marker, '${marker}pg_1,f_png,w_180/');
    }
    return url;
  }

  String get displayName => AppStrings.exerciseName(slug, name);
  String get muscleGroupLabel => AppStrings.muscleGroup(muscleGroup);

  factory TopExerciseItem.fromJson(Map<String, dynamic> json) {
    return TopExerciseItem(
      exerciseId: json['exercise_id'] as String,
      slug: json['slug'] as String,
      name: json['name'] as String,
      muscleGroup: json['muscle_group'] as String,
      equipment: json['equipment'] as String,
      animationUrl: json['animation_url'] as String?,
      sessionsCount: (json['sessions_count'] as num?)?.toInt() ?? 0,
      completedSetsCount: (json['completed_sets_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class DashboardSummaryModel {
  const DashboardSummaryModel({
    this.topExercises = const [],
    this.recentRoutines = const [],
  });

  final List<TopExerciseItem> topExercises;
  final List<RoutineModel> recentRoutines;

  factory DashboardSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawTop = (json['top_exercises'] as List<dynamic>?) ?? const [];
    final rawRoutines = (json['recent_routines'] as List<dynamic>?) ?? const [];
    return DashboardSummaryModel(
      topExercises: rawTop
          .map((e) => TopExerciseItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      recentRoutines: rawRoutines
          .map((e) => RoutineModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
