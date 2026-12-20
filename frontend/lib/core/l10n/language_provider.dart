import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ironcraft/core/l10n/app_strings.dart';

enum AppLanguage {
  en('en', 'English'),
  es('es', 'Español');

  const AppLanguage(this.code, this.nativeName);

  final String code;
  final String nativeName;

  static AppLanguage fromCode(String? code) {
    return switch (code?.toLowerCase()) {
      'es' => AppLanguage.es,
      _ => AppLanguage.en,
    };
  }
}

abstract interface class LanguageStorage {
  Future<String?> read();
  Future<void> write(String code);
}

class SecureLanguageStorage implements LanguageStorage {
  SecureLanguageStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _languageKey = 'ironcraft_language';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: _languageKey);

  @override
  Future<void> write(String code) =>
      _storage.write(key: _languageKey, value: code);
}

final languageStorageProvider = Provider<LanguageStorage>(
  (ref) => SecureLanguageStorage(),
);

class LanguageNotifier extends Notifier<AppLanguage> {
  @override
  AppLanguage build() {
    AppStrings.setLanguage(AppLanguage.en);
    Future.microtask(_restore);
    return AppLanguage.en;
  }

  Future<void> _restore() async {
    try {
      final saved = await ref.read(languageStorageProvider).read();
      if (saved != null && saved.isNotEmpty) {
        final lang = AppLanguage.fromCode(saved);
        AppStrings.setLanguage(lang);
        if (state != lang) {
          state = lang;
        }
      }
    } catch (_) {
      // Fall back silently to current language if storage is unavailable.
    }
  }

  Future<void> setLanguage(AppLanguage lang) async {
    AppStrings.setLanguage(lang);
    state = lang;
    try {
      await ref.read(languageStorageProvider).write(lang.code);
    } catch (_) {
      // Keep in-memory selection even if persistence fails.
    }
  }
}

final languageProvider = NotifierProvider<LanguageNotifier, AppLanguage>(
  LanguageNotifier.new,
);
