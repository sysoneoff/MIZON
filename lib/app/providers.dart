import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/repository.dart';
import '../core/services/notification_service.dart';

final repositoryProvider = Provider<MizonRepository>(
  (ref) => throw StateError('Repository was not initialized'),
);
final notificationProvider = Provider<NotificationService>(
  (ref) => NotificationService(),
);
final changesProvider = StreamProvider<int>(
  (ref) => ref.watch(repositoryProvider).changes.stream,
);
final localeProvider = StateProvider<String>((ref) => 'uz');
final themeProvider = StateProvider<String>((ref) => 'system');
final reduceMotionProvider = StateProvider<bool>((ref) => false);
final hiddenBalanceProvider = StateProvider<bool>((ref) => false);
final lockedProvider = StateProvider<bool>((ref) => false);
final formatPreferencesProvider = StateProvider<Map<String, String>>(
  (ref) => {},
);
final profilesProvider = FutureProvider<List<DbRow>>((ref) {
  ref.watch(changesProvider);
  return ref.watch(repositoryProvider).listProfiles();
});
