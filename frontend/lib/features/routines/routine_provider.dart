import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/features/routines/routine_models.dart';
import 'package:ironcraft/features/routines/routine_repository.dart';

final routinesProvider = FutureProvider<List<RoutineModel>>((ref) async {
  return ref.watch(routineRepositoryProvider).listRoutines();
});

final routineDetailProvider =
    FutureProvider.family<RoutineModel, String>((ref, id) async {
  return ref.watch(routineRepositoryProvider).getRoutine(id);
});
