import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/features/sessions/workout_session_models.dart';
import 'package:ironcraft/features/sessions/workout_session_repository.dart';

final workoutSessionsProvider =
    FutureProvider.autoDispose<List<WorkoutSessionModel>>(
  (ref) => ref.watch(workoutSessionRepositoryProvider).listSessions(),
);

final workoutSessionProvider =
    FutureProvider.autoDispose.family<WorkoutSessionModel, String>(
  (ref, sessionId) =>
      ref.watch(workoutSessionRepositoryProvider).getSession(sessionId),
);
