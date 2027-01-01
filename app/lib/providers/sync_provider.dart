import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/remote/sync_api_client.dart';
import '../data/repositories/sync_repository.dart';
import 'database_provider.dart';
import 'settings_provider.dart';

enum SyncBadgeState { synced, pending, offline, syncing }

class SyncStatusInfo {
  const SyncStatusInfo({
    required this.badge,
    required this.pendingCount,
    this.lastError,
  });

  final SyncBadgeState badge;
  final int pendingCount;
  final String? lastError;
}

final syncApiClientProvider = Provider<SyncApiClient>((ref) => SyncApiClient());

final syncRepositoryProvider = Provider<SyncRepository>((ref) {
  return SyncRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(syncApiClientProvider),
  );
});

final pendingSyncCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final controller = StreamController<int>();
  int cyclesPending = 0;
  int expensesPending = 0;

  void emit() {
    if (!controller.isClosed) {
      controller.add(cyclesPending + expensesPending);
    }
  }

  final sub1 = db.cyclesDao.watchPendingCount().listen((count) {
    cyclesPending = count;
    emit();
  });
  final sub2 = db.expensesDao.watchPendingCount().listen((count) {
    expensesPending = count;
    emit();
  });

  ref.onDispose(() {
    sub1.cancel();
    sub2.cancel();
    controller.close();
  });

  return controller.stream;
});

class SyncController extends Notifier<SyncStatusInfo> {
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _periodicTimer;
  bool _isSyncing = false;
  bool _isOnline = true;
  String? _lastError;

  @override
  SyncStatusInfo build() {
    final pendingCount = ref.watch(pendingSyncCountProvider).valueOrNull ?? 0;

    _connectivitySub ??=
        Connectivity().onConnectivityChanged.listen((results) {
      final online = results.any((r) => r != ConnectivityResult.none);
      final wasOffline = !_isOnline;
      _isOnline = online;
      _refreshState(pendingCount);
      if (online && wasOffline) {
        syncNow(silent: true);
      }
    });

    _periodicTimer ??= Timer.periodic(
      const Duration(minutes: 2),
      (_) {
        if (_isOnline && !_isSyncing) {
          syncNow(silent: true);
        }
      },
    );

    ref.onDispose(() {
      _connectivitySub?.cancel();
      _connectivitySub = null;
      _periodicTimer?.cancel();
      _periodicTimer = null;
    });

    return _computeStatus(pendingCount);
  }

  SyncStatusInfo _computeStatus(int pendingCount) {
    if (_isSyncing) {
      return SyncStatusInfo(
        badge: SyncBadgeState.syncing,
        pendingCount: pendingCount,
      );
    }
    if (!_isOnline || _lastError != null) {
      return SyncStatusInfo(
        badge: SyncBadgeState.offline,
        pendingCount: pendingCount,
        lastError: _lastError,
      );
    }
    if (pendingCount > 0) {
      return SyncStatusInfo(
        badge: SyncBadgeState.pending,
        pendingCount: pendingCount,
      );
    }
    return const SyncStatusInfo(
      badge: SyncBadgeState.synced,
      pendingCount: 0,
    );
  }

  void _refreshState(int pendingCount) {
    state = _computeStatus(pendingCount);
  }

  Future<bool> syncNow({bool silent = false}) async {
    if (_isSyncing) return false;
    final settings = ref.read(settingsProvider);
    if (settings.serverUrl.isEmpty) return false;

    _isSyncing = true;
    _lastError = null;
    final currentPending = ref.read(pendingSyncCountProvider).valueOrNull ?? 0;
    _refreshState(currentPending);

    try {
      final serverTime = await ref.read(syncRepositoryProvider).syncNow(
            baseUrl: settings.serverUrl,
            lastSyncedAt: settings.lastSyncedAt,
          );
      await ref.read(settingsProvider.notifier).setLastSyncedAt(serverTime);
      _isOnline = true;
      _lastError = null;
      return true;
    } catch (e) {
      _lastError = silent ? null : e.toString();
      return false;
    } finally {
      _isSyncing = false;
      final afterPending =
          ref.read(pendingSyncCountProvider).valueOrNull ?? 0;
      _refreshState(afterPending);
    }
  }
}

final syncControllerProvider =
    NotifierProvider<SyncController, SyncStatusInfo>(SyncController.new);
