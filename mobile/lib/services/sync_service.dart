import 'package:connectivity_plus/connectivity_plus.dart';
import 'offline_queue_service.dart';
import 'api_service.dart';

class SyncService {
  // connectivity_plus kadang mengirim >1 event "online" untuk satu transisi koneksi
  // yang sama — tanpa guard ini, dua panggilan syncPendingQueue() bisa berjalan
  // bersamaan, keduanya membaca antrian yang sama (belum sempat terhapus), dan
  // mengirim data yang sama dua kali ke backend (data dobel di dashboard Pemilik).
  static bool _syncing = false;

  static Future<bool> isOnline() async {
    final results = await Connectivity().checkConnectivity();
    return !results.contains(ConnectivityResult.none);
  }

  static Future<int> syncPendingQueue() async {
    if (_syncing) return 0; // sync lain sedang berjalan — cegah kirim ganda
    _syncing = true;
    try {
      if (!await isOnline()) return 0;
      final queue = await OfflineQueueService.getQueue();
      final pending = queue.where((s) => !s.synced).toList();
      if (pending.isEmpty) return 0;

      await ApiService.syncHarvest(pending.map((s) => s.toApiJson()).toList());
      await OfflineQueueService.clear();
      return pending.length;
    } catch (_) {
      return 0;
    } finally {
      _syncing = false;
    }
  }

  static Stream<List<ConnectivityResult>> get connectivityStream =>
      Connectivity().onConnectivityChanged;
}
