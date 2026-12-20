import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/features/auth/auth_provider.dart';
import 'package:ironcraft/features/dashboard/dashboard_models.dart';
import 'package:ironcraft/features/dashboard/dashboard_repository.dart';

class DashboardSummaryNotifier extends AsyncNotifier<DashboardSummaryModel> {
  @override
  Future<DashboardSummaryModel> build() async {
    final userId = ref.watch(authProvider.select((s) => s.user?.id));
    if (userId == null) {
      return const DashboardSummaryModel(topExercises: [], recentRoutines: []);
    }
    return ref.watch(dashboardRepositoryProvider).getSummary();
  }
}

final dashboardSummaryProvider =
    AsyncNotifierProvider<DashboardSummaryNotifier, DashboardSummaryModel>(
  DashboardSummaryNotifier.new,
);
