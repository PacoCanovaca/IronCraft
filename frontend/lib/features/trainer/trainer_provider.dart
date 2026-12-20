import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/features/auth/auth_provider.dart';
import 'package:ironcraft/features/trainer/trainer_models.dart';
import 'package:ironcraft/features/trainer/trainer_repository.dart';

final clientsProvider = FutureProvider.autoDispose<List<ClientModel>>(
  (ref) async {
    final userId = ref.watch(authProvider.select((s) => s.user?.id));
    if (userId == null) return const [];
    return ref.watch(trainerRepositoryProvider).listClients();
  },
);

final clientGroupsProvider = FutureProvider.autoDispose<List<ClientGroupModel>>(
  (ref) async {
    final userId = ref.watch(authProvider.select((s) => s.user?.id));
    if (userId == null) return const [];
    return ref.watch(trainerRepositoryProvider).listGroups();
  },
);
