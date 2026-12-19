import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ironcraft/features/dashboard/dashboard_models.dart';
import 'package:ironcraft/features/dashboard/dashboard_repository.dart';

class DashboardSummaryNotifier extends AsyncNotifier<DashboardSummaryModel> {
  @override
  Future<DashboardSummaryModel> build() {
    return ref.watch(dashboardRepositoryProvider).getSummary();
  }
}

final dashboardSummaryProvider =
    AsyncNotifierProvider<DashboardSummaryNotifier, DashboardSummaryModel>(
  DashboardSummaryNotifier.new,
);
