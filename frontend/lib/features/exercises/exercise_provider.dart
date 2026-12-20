import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/features/exercises/exercise_models.dart';
import 'package:ironcraft/features/exercises/exercise_repository.dart';

final exercisesProvider = FutureProvider<List<Exercise>>((ref) async {
  return ref.watch(exerciseRepositoryProvider).listExercises();
});

class ExerciseFiltersState {
  const ExerciseFiltersState({
    this.search = '',
    this.exerciseTypes = const {},
    this.muscleGroups = const {},
    this.equipments = const {},
  });

  final String search;
  final Set<String> exerciseTypes;
  final Set<String> muscleGroups;
  final Set<String> equipments;

  int get activeSelectionCount =>
      exerciseTypes.length + muscleGroups.length + equipments.length;

  bool get hasActiveFilters =>
      search.trim().isNotEmpty || activeSelectionCount > 0;

  ExerciseFiltersState copyWith({
    String? search,
    Set<String>? exerciseTypes,
    Set<String>? muscleGroups,
    Set<String>? equipments,
  }) {
    return ExerciseFiltersState(
      search: search ?? this.search,
      exerciseTypes: exerciseTypes ?? this.exerciseTypes,
      muscleGroups: muscleGroups ?? this.muscleGroups,
      equipments: equipments ?? this.equipments,
    );
  }
}

class ExerciseFiltersNotifier extends Notifier<ExerciseFiltersState> {
  @override
  ExerciseFiltersState build() => const ExerciseFiltersState();

  void setSearch(String value) => state = state.copyWith(search: value);

  void toggleExerciseType(String value) {
    state = state.copyWith(
      exerciseTypes: _toggleInSet(state.exerciseTypes, value),
    );
  }

  void toggleMuscleGroup(String value) {
    state = state.copyWith(
      muscleGroups: _toggleInSet(state.muscleGroups, value),
    );
  }

  void toggleEquipment(String value) {
    state = state.copyWith(
      equipments: _toggleInSet(state.equipments, value),
    );
  }

  void clearAll() => state = const ExerciseFiltersState();

  Set<String> _toggleInSet(Set<String> current, String value) {
    final next = Set<String>.from(current);
    if (!next.remove(value)) {
      next.add(value);
    }
    return Set.unmodifiable(next);
  }
}

final exerciseFiltersProvider =
    NotifierProvider<ExerciseFiltersNotifier, ExerciseFiltersState>(
  ExerciseFiltersNotifier.new,
);

List<Exercise> applyExerciseFilters(
  List<Exercise> exercises,
  ExerciseFiltersState filters,
) {
  final query = filters.search.trim().toLowerCase();
  return exercises.where((exercise) {
    if (filters.exerciseTypes.isNotEmpty &&
        !filters.exerciseTypes.contains(exercise.exerciseType)) {
      return false;
    }
    if (filters.muscleGroups.isNotEmpty &&
        !filters.muscleGroups.contains(exercise.muscleGroup)) {
      return false;
    }
    if (filters.equipments.isNotEmpty &&
        !filters.equipments.contains(exercise.equipment)) {
      return false;
    }
    if (query.isNotEmpty) {
      final matchesName =
          exercise.displayName.toLowerCase().contains(query) ||
              exercise.name.toLowerCase().contains(query);
      final matchesMuscle =
          exercise.muscleGroupLabel.toLowerCase().contains(query);
      final matchesEquipment =
          exercise.equipmentLabel.toLowerCase().contains(query);
      if (!matchesName && !matchesMuscle && !matchesEquipment) return false;
    }
    return true;
  }).toList();
}
