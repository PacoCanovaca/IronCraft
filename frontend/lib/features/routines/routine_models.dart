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

class SetDetailModel {
  const SetDetailModel({this.reps, this.weightKg});

  final int? reps;
  final double? weightKg;

  SetDetailModel copyWith({
    int? reps,
    bool clearReps = false,
    double? weightKg,
    bool clearWeight = false,
  }) {
    return SetDetailModel(
      reps: clearReps ? null : (reps ?? this.reps),
      weightKg: clearWeight ? null : (weightKg ?? this.weightKg),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'reps': reps,
      'weight_kg': weightKg,
    };
  }

  factory SetDetailModel.fromJson(Map<String, dynamic> json) {
    final rawWeight = json['weight_kg'];
    double? parsedWeight;
    if (rawWeight is num) {
      parsedWeight = rawWeight.toDouble();
    } else if (rawWeight is String) {
      parsedWeight = double.tryParse(rawWeight);
    }
    return SetDetailModel(
      reps: (json['reps'] as num?)?.toInt(),
      weightKg: parsedWeight,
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
    this.setDetails = const [],
    this.notes,
    this.exercise,
  });

  final String id;
  final String exerciseId;
  final int orderIndex;
  final int sets;
  final int? reps;
  final double? weightKg;
  final List<SetDetailModel> setDetails;
  final String? notes;
  final RoutineExerciseSummary? exercise;

  List<SetDetailModel> get resolvedSetDetails {
    if (setDetails.isNotEmpty) return setDetails;
    final count = sets < 1 ? 1 : sets;
    return List.generate(
      count,
      (_) => SetDetailModel(reps: reps, weightKg: weightKg),
    );
  }

  BlockExerciseModel copyWith({
    int? orderIndex,
    int? sets,
    int? reps,
    bool clearReps = false,
    double? weightKg,
    bool clearWeight = false,
    List<SetDetailModel>? setDetails,
    String? notes,
  }) {
    final nextDetails = setDetails ?? this.setDetails;
    final nextSets =
        setDetails != null ? nextDetails.length : (sets ?? this.sets);
    final nextReps = setDetails != null && nextDetails.isNotEmpty
        ? nextDetails.first.reps
        : (clearReps ? null : (reps ?? this.reps));
    final nextWeight = setDetails != null && nextDetails.isNotEmpty
        ? nextDetails.first.weightKg
        : (clearWeight ? null : (weightKg ?? this.weightKg));
    return BlockExerciseModel(
      id: id,
      exerciseId: exerciseId,
      orderIndex: orderIndex ?? this.orderIndex,
      sets: nextSets,
      reps: nextReps,
      weightKg: nextWeight,
      setDetails: nextDetails,
      notes: notes ?? this.notes,
      exercise: exercise,
    );
  }

  Map<String, dynamic> toInputJson(int index) {
    final details = resolvedSetDetails;
    return {
      'exercise_id': exerciseId,
      'order_index': index,
      'sets': details.length,
      'reps': details.first.reps,
      'weight_kg': details.first.weightKg,
      'set_details': [for (final s in details) s.toJson()],
      'notes': notes,
    };
  }

  static String _fmtWeight(double value) =>
      value % 1 == 0 ? value.toStringAsFixed(0) : value.toStringAsFixed(1);

  String get compactMetrics {
    final details = resolvedSetDetails;
    final count = details.length;

    final repsValues = details.map((s) => s.reps).whereType<int>().toList();
    String repsPart;
    if (repsValues.isEmpty) {
      repsPart = '$count sets';
    } else {
      final minR = repsValues.reduce((a, b) => a < b ? a : b);
      final maxR = repsValues.reduce((a, b) => a > b ? a : b);
      repsPart = minR == maxR ? '$count × $minR' : '$count × $minR-$maxR';
    }

    final weightValues =
        details.map((s) => s.weightKg).whereType<double>().toList();
    if (weightValues.isEmpty || weightValues.every((w) => w <= 0)) {
      return repsPart;
    }
    final minW = weightValues.reduce((a, b) => a < b ? a : b);
    final maxW = weightValues.reduce((a, b) => a > b ? a : b);
    final weightPart = minW == maxW
        ? '${_fmtWeight(minW)} kg'
        : '${_fmtWeight(minW)}-${_fmtWeight(maxW)} kg';
    return '$repsPart · $weightPart';
  }

  factory BlockExerciseModel.fromJson(Map<String, dynamic> json) {
    final rawWeight = json['weight_kg'];
    double? parsedWeight;
    if (rawWeight is num) {
      parsedWeight = rawWeight.toDouble();
    } else if (rawWeight is String) {
      parsedWeight = double.tryParse(rawWeight);
    }

    final parsedSets = (json['sets'] as int?) ?? 1;
    final parsedReps = json['reps'] as int?;
    final rawDetails = json['set_details'];
    final List<SetDetailModel> parsedDetails;
    if (rawDetails is List && rawDetails.isNotEmpty) {
      parsedDetails = rawDetails
          .map((e) => SetDetailModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      parsedDetails = List.generate(
        parsedSets < 1 ? 1 : parsedSets,
        (_) => SetDetailModel(reps: parsedReps, weightKg: parsedWeight),
      );
    }

    return BlockExerciseModel(
      id: json['id'] as String,
      exerciseId: json['exercise_id'] as String,
      orderIndex: (json['order_index'] as int?) ?? 0,
      sets: parsedDetails.length,
      reps: parsedReps ?? parsedDetails.first.reps,
      weightKg: parsedWeight ?? parsedDetails.first.weightKg,
      setDetails: parsedDetails,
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

  /// Total set budget dictated by the timing protocol for EMOM and Tabata.
  int? get maxTotalSets {
    switch (timingProtocol) {
      case 'emom':
        final interval =
            (timingConfig['interval_seconds'] as num?)?.toInt() ?? 60;
        final totalMin =
            (timingConfig['total_minutes'] as num?)?.toInt() ?? 10;
        final safeInterval = interval > 0 ? interval : 60;
        return ((totalMin * 60) ~/ safeInterval).clamp(1, 500);
      case 'tabata':
        final rounds = (timingConfig['rounds'] as num?)?.toInt() ?? 8;
        return rounds.clamp(1, 50);
      default:
        return null;
    }
  }

  int get assignedSets =>
      exercises.fold<int>(0, (sum, ex) => sum + ex.resolvedSetDetails.length);

  int? get remainingSets =>
      maxTotalSets == null ? null : maxTotalSets! - assignedSets;

  /// Trims exercise sets from the end if protocol changes lower [maxTotalSets].
  WorkoutBlockModel clampedToProtocolBudget() {
    final cap = maxTotalSets;
    if (cap == null || assignedSets <= cap) return this;
    var remaining = cap;
    final trimmed = <BlockExerciseModel>[];
    for (final ex in exercises) {
      if (remaining <= 0) break;
      final details = ex.resolvedSetDetails;
      final take = details.length <= remaining ? details.length : remaining;
      trimmed.add(ex.copyWith(setDetails: details.sublist(0, take)));
      remaining -= take;
    }
    return copyWith(exercises: trimmed);
  }

  WorkoutBlockModel copyWith({
    String? name,
    bool clearName = false,
    String? groupingType,
    String? timingProtocol,
    Map<String, dynamic>? timingConfig,
    List<BlockExerciseModel>? exercises,
  }) {
    return WorkoutBlockModel(
      id: id,
      orderIndex: orderIndex,
      name: clearName ? null : (name ?? this.name),
      groupingType: groupingType ?? this.groupingType,
      timingProtocol: timingProtocol ?? this.timingProtocol,
      timingConfig: timingConfig ?? this.timingConfig,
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

  RoutineModel copyWith({
    String? name,
    String? description,
    bool clearDescription = false,
    List<WorkoutBlockModel>? blocks,
  }) {
    return RoutineModel(
      id: id,
      userId: userId,
      name: name ?? this.name,
      description: clearDescription ? null : (description ?? this.description),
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
