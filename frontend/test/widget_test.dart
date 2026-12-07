import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironcraft/core/config/app_config.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';
import 'package:ironcraft/core/network/api_exception.dart';
import 'package:ironcraft/core/network/dio_client.dart';
import 'package:ironcraft/features/health/health_provider.dart';
import 'package:ironcraft/main.dart';

void main() {
  testWidgets('renders home screen with online API badge and refresh button', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthProvider.overrideWith(
            (ref) async => const HealthStatus(
              status: 'ok',
              environment: 'development',
            ),
          ),
        ],
        child: const IronCraftApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.appTitle), findsOneWidget);
    expect(find.text('${AppStrings.apiStatusOnline} (development)'), findsOneWidget);
    expect(find.byKey(const Key('refresh_health_button')), findsOneWidget);
  });

  test('dioProvider defaults to localhost:8000', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final dio = container.read(dioProvider);
    expect(dio.options.baseUrl, AppConfig.apiBaseUrl);
    expect(dio.options.baseUrl, 'http://localhost:8000');
  });

  test('ApiException parses FastAPI error envelope', () {
    final exception = ApiException.fromResponse(
      {
        'error': {
          'code': 'NOT_FOUND',
          'message': 'Routine not found',
          'details': [],
        },
      },
      404,
    );

    expect(exception.code, 'NOT_FOUND');
    expect(exception.message, 'Routine not found');
    expect(exception.statusCode, 404);
  });
}
