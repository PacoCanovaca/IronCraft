import 'package:ironcraft/features/routines/routine_models.dart';

class SessionLogModel {
  const SessionLogModel({
    required this.id,
    required this.sessionId,
    required this.exerciseId,
    required this.orderIndex,
    required this.setNumber,
    this.workoutBlockId,
    this.repsCompleted,
    this.weightKg,
    this.restSeconds,
    this.completed = false,
    this.notes,
    this.exercise,
  });

  final String id;
  final String sessionId;
  final String? workoutBlockId;
  final String exerciseId;
  final int orderIndex;
  final int setNumber;
  final int? repsCompleted;
  final double? weightKg;
  final int? restSeconds;
  final bool completed;
  final String? notes;
  final RoutineExerciseSummary? exercise;

  SessionLogModel copyWith({
    int? orderIndex,
    int? setNumber,
    int? repsCompleted,
    bool clearReps = false,
    double? weightKg,
    bool clearWeight = false,
    int? restSeconds,
    bool? completed,
    String? notes,
  }) {
    return SessionLogModel(
      id: id,
      sessionId: sessionId,
      workoutBlockId: workoutBlockId,
      exerciseId: exerciseId,
      orderIndex: orderIndex ?? this.orderIndex,
      setNumber: setNumber ?? this.setNumber,
      repsCompleted: clearReps ? null : (repsCompleted ?? this.repsCompleted),
      weightKg: clearWeight ? null : (weightKg ?? this.weightKg),
      restSeconds: restSeconds ?? this.restSeconds,
      completed: completed ?? this.completed,
      notes: notes ?? this.notes,
      exercise: exercise,
    );
  }

  factory SessionLogModel.fromJson(Map<String, dynamic> json) {
    final rawWeight = json['weight_kg'];
    double? parsedWeight;
    if (rawWeight is num) {
      parsedWeight = rawWeight.toDouble();
    } else if (rawWeight is String) {
      parsedWeight = double.tryParse(rawWeight);
    }
    return SessionLogModel(
      id: json['id'] as String,
      sessionId: json['session_id'] as String,
      workoutBlockId: json['workout_block_id'] as String?,
      exerciseId: json['exercise_id'] as String,
      orderIndex: (json['order_index'] as int?) ?? 0,
      setNumber: (json['set_number'] as int?) ?? 1,
      repsCompleted: (json['reps_completed'] as num?)?.toInt(),
      weightKg: parsedWeight,
      restSeconds: (json['rest_seconds'] as num?)?.toInt(),
      completed: (json['completed'] as bool?) ?? false,
      notes: json['notes'] as String?,
      exercise: json['exercise'] is Map<String, dynamic>
          ? RoutineExerciseSummary.fromJson(
              json['exercise'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

class WorkoutSessionModel {
  const WorkoutSessionModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.status,
    required this.startedAt,
    this.routineId,
    this.sessionMode = 'normal',
    this.clientId,
    this.groupId,
    this.clientName,
    this.groupName,
    this.completedAt,
    this.durationSeconds,
    this.notes,
    this.logs = const [],
  });

  final String id;
  final String userId;
  final String? routineId;
  final String sessionMode;
  final String? clientId;
  final String? groupId;
  final String? clientName;
  final String? groupName;
  final String name;
  final String status;
  final DateTime startedAt;
  final DateTime? completedAt;
  final int? durationSeconds;
  final String? notes;
  final List<SessionLogModel> logs;

  int get completedSetsCount => logs.where((log) => log.completed).length;

  WorkoutSessionModel copyWith({
    String? name,
    String? status,
    DateTime? completedAt,
    int? durationSeconds,
    String? notes,
    List<SessionLogModel>? logs,
  }) {
    return WorkoutSessionModel(
      id: id,
      userId: userId,
      routineId: routineId,
      sessionMode: sessionMode,
      clientId: clientId,
      groupId: groupId,
      clientName: clientName,
      groupName: groupName,
      name: name ?? this.name,
      status: status ?? this.status,
      startedAt: startedAt,
      completedAt: completedAt ?? this.completedAt,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      notes: notes ?? this.notes,
      logs: logs ?? this.logs,
    );
  }

  factory WorkoutSessionModel.fromJson(Map<String, dynamic> json) {
    final rawLogs = (json['logs'] as List<dynamic>?) ?? const [];
    final clientMap = json['client'] as Map<String, dynamic>?;
    final groupMap = json['group'] as Map<String, dynamic>?;
    return WorkoutSessionModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      routineId: json['routine_id'] as String?,
      sessionMode: (json['session_mode'] as String?) ?? 'normal',
      clientId: json['client_id'] as String?,
      groupId: json['group_id'] as String?,
      clientName: clientMap?['name'] as String?,
      groupName: groupMap?['name'] as String?,
      name: json['name'] as String,
      status: json['status'] as String,
      startedAt: DateTime.parse(json['started_at'] as String),
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
      durationSeconds: (json['duration_seconds'] as num?)?.toInt(),
      notes: json['notes'] as String?,
      logs: rawLogs
          .map((e) => SessionLogModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
