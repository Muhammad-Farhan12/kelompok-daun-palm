import 'package:connectivity_plus/connectivity_plus.dart';
import 'offline_queue_service.dart';
import 'api_service.dart';

class SyncService {
  static Future<bool> isOnline() async {
    final results = await Connectivity().checkConnectivity();
    return !results.contains(ConnectivityResult.none);
  }

  static Future<int> syncPendingQueue() async {
    if (!await isOnline()) return 0;
    final queue = await OfflineQueueService.getQueue();
    final pending = queue.where((s) => !s.synced).toList();
    if (pending.isEmpty) return 0;

    try {
      await ApiService.syncHarvest(pending.map((s) => s.toApiJson()).toList());
      await OfflineQueueService.clear();
      return pending.length;
    } catch (_) {
      return 0;
    }
  }

  static Stream<List<ConnectivityResult>> get connectivityStream =>
      Connectivity().onConnectivityChanged;
}
