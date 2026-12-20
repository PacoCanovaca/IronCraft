import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/features/auth/auth_provider.dart';
import 'package:ironcraft/features/routines/routine_models.dart';
import 'package:ironcraft/features/routines/routine_repository.dart';

final routinesProvider = FutureProvider<List<RoutineModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return const [];
  return ref.watch(routineRepositoryProvider).listRoutines();
});

final routineDetailProvider =
    FutureProvider.family<RoutineModel, String>((ref, id) async {
  ref.watch(authProvider.select((s) => s.user?.id));
  return ref.watch(routineRepositoryProvider).getRoutine(id);
});
