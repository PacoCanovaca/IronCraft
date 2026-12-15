class RoutineExerciseSummary {
  const RoutineExerciseSummary({
    required this.id,
    required this.slug,
    required this.name,
    required this.muscleGroup,
    required this.equipment,
    this.animationUrl,
  });

  final String id;
  final String slug;
  final String name;
  final String muscleGroup;
  final String equipment;
  final String? animationUrl;

  String? get thumbnailUrl {
    final url = animationUrl;
    if (url == null || url.isEmpty) return null;
    const marker = '/image/upload/';
    if (url.contains('res.cloudinary.com') && url.contains(marker)) {
      return url.replaceFirst(marker, '${marker}pg_1,f_png,w_180/');
    }
    return url;
  }

  String get muscleGroupLabel => _formatEnum(muscleGroup);

  factory RoutineExerciseSummary.fromJson(Map<String, dynamic> json) {
    return RoutineExerciseSummary(
      id: json['id'] as String,
      slug: json['slug'] as String,
      name: json['name'] as String,
      muscleGroup: json['muscle_group'] as String,
      equipment: json['equipment'] as String,
      animationUrl: json['animation_url'] as String?,
    );
  }
}

class BlockExerciseModel {
  const BlockExerciseModel({
    required this.id,
    required this.exerciseId,
    required this.orderIndex,
    required this.sets,
    this.reps,
    this.weightKg,
    this.notes,
    this.exercise,
  });

  final String id;
  final String exerciseId;
  final int orderIndex;
  final int sets;
  final int? reps;
  final double? weightKg;
  final String? notes;
  final RoutineExerciseSummary? exercise;

  BlockExerciseModel copyWith({
    int? orderIndex,
    int? sets,
    int? reps,
    bool clearReps = false,
    double? weightKg,
    bool clearWeight = false,
    String? notes,
  }) {
    return BlockExerciseModel(
      id: id,
      exerciseId: exerciseId,
      orderIndex: orderIndex ?? this.orderIndex,
      sets: sets ?? this.sets,
      reps: clearReps ? null : (reps ?? this.reps),
      weightKg: clearWeight ? null : (weightKg ?? this.weightKg),
      notes: notes ?? this.notes,
      exercise: exercise,
    );
  }

  Map<String, dynamic> toInputJson(int index) {
    return {
      'exercise_id': exerciseId,
      'order_index': index,
      'sets': sets,
      'reps': reps,
      'weight_kg': weightKg,
      'notes': notes,
    };
  }

  String get compactMetrics {
    final repsPart = reps != null ? '$sets × $reps' : '$sets sets';
    if (weightKg == null || weightKg == 0) return repsPart;
    final w = weightKg! % 1 == 0
        ? weightKg!.toStringAsFixed(0)
        : weightKg!.toStringAsFixed(1);
    return '$repsPart · $w kg';
  }

  factory BlockExerciseModel.fromJson(Map<String, dynamic> json) {
    final rawWeight = json['weight_kg'];
    double? parsedWeight;
    if (rawWeight is num) {
      parsedWeight = rawWeight.toDouble();
    } else if (rawWeight is String) {
      parsedWeight = double.tryParse(rawWeight);
    }

    return BlockExerciseModel(
      id: json['id'] as String,
      exerciseId: json['exercise_id'] as String,
      orderIndex: (json['order_index'] as int?) ?? 0,
      sets: (json['sets'] as int?) ?? 1,
      reps: json['reps'] as int?,
      weightKg: parsedWeight,
      notes: json['notes'] as String?,
      exercise: json['exercise'] is Map<String, dynamic>
          ? RoutineExerciseSummary.fromJson(
              json['exercise'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

class WorkoutBlockModel {
  const WorkoutBlockModel({
    required this.id,
    required this.orderIndex,
    required this.groupingType,
    required this.timingProtocol,
    required this.timingConfig,
    this.name,
    this.exercises = const [],
  });

  final String id;
  final int orderIndex;
  final String? name;
  final String groupingType;
  final String timingProtocol;
  final Map<String, dynamic> timingConfig;
  final List<BlockExerciseModel> exercises;

  String get groupingLabel => _formatEnum(groupingType);
  String get protocolLabel => switch (timingProtocol) {
        'emom' => 'EMOM',
        'amrap' => 'AMRAP',
        'tabata' => 'Tabata',
        'for_time' => 'For Time',
        'fixed_rest' => 'Fixed Rest',
        _ => _formatEnum(timingProtocol),
      };

  String get timingSummary {
    switch (timingProtocol) {
      case 'fixed_rest':
        return '${timingConfig['rest_seconds'] ?? 60}s rest';
      case 'emom':
        return '${timingConfig['interval_seconds'] ?? 60}s × ${timingConfig['total_minutes'] ?? 10} min';
      case 'amrap':
        final secs = (timingConfig['duration_seconds'] as num?)?.toInt() ?? 600;
        return '${(secs / 60).round()} min';
      case 'tabata':
        return '${timingConfig['work_seconds'] ?? 20}s/${timingConfig['rest_seconds'] ?? 10}s × ${timingConfig['rounds'] ?? 8}';
      case 'for_time':
        final cap = (timingConfig['time_cap_seconds'] as num?)?.toInt() ?? 900;
        return '${(cap / 60).round()} min cap';
      default:
        return protocolLabel;
    }
  }

  WorkoutBlockModel copyWith({List<BlockExerciseModel>? exercises}) {
    return WorkoutBlockModel(
      id: id,
      orderIndex: orderIndex,
      name: name,
      groupingType: groupingType,
      timingProtocol: timingProtocol,
      timingConfig: timingConfig,
      exercises: exercises ?? this.exercises,
    );
  }

  Map<String, dynamic> toInputJson(int index) {
    return {
      'name': name,
      'order_index': index,
      'grouping_type': groupingType,
      'timing_protocol': timingProtocol,
      'timing_config': timingConfig,
      'exercises': [
        for (var i = 0; i < exercises.length; i++) exercises[i].toInputJson(i),
      ],
    };
  }

  factory WorkoutBlockModel.fromJson(Map<String, dynamic> json) {
    final rawExercises = (json['exercises'] as List<dynamic>?) ?? const [];
    return WorkoutBlockModel(
      id: json['id'] as String,
      orderIndex: (json['order_index'] as int?) ?? 0,
      name: json['name'] as String?,
      groupingType: json['grouping_type'] as String,
      timingProtocol: json['timing_protocol'] as String,
      timingConfig: Map<String, dynamic>.from(
        (json['timing_config'] as Map<String, dynamic>?) ?? const {},
      ),
      exercises: rawExercises
          .map((e) => BlockExerciseModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class RoutineModel {
  const RoutineModel({
    required this.id,
    required this.userId,
    required this.name,
    this.description,
    this.blocks = const [],
  });

  final String id;
  final String userId;
  final String name;
  final String? description;
  final List<WorkoutBlockModel> blocks;

  int get totalExercises =>
      blocks.fold<int>(0, (sum, block) => sum + block.exercises.length);

  /// Distinct training protocols & groupings included in this routine.
  List<String> get trainingTypeTags {
    final seen = <String>{};
    final result = <String>[];
    for (final block in blocks) {
      for (final tag in [block.groupingLabel, block.protocolLabel]) {
        if (seen.add(tag)) result.add(tag);
      }
    }
    return result;
  }

  RoutineModel copyWith({List<WorkoutBlockModel>? blocks}) {
    return RoutineModel(
      id: id,
      userId: userId,
      name: name,
      description: description,
      blocks: blocks ?? this.blocks,
    );
  }

  factory RoutineModel.fromJson(Map<String, dynamic> json) {
    final rawBlocks = (json['blocks'] as List<dynamic>?) ?? const [];
    return RoutineModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      blocks: rawBlocks
          .map((b) => WorkoutBlockModel.fromJson(b as Map<String, dynamic>))
          .toList(),
    );
  }
}

String _formatEnum(String value) {
  return value
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}
