import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../features/pemilik/screens/dokumen_sertifikat_screen.dart';
import '../features/pemilik/screens/lahan_form_screen.dart';
import '../features/pemilik/widgets/status_verifikasi_badge.dart';
import '../models/lahan.dart';
import '../services/api_service.dart';

class KelolaLahanScreen extends StatefulWidget {
  const KelolaLahanScreen({super.key});

  @override
  State<KelolaLahanScreen> createState() => _KelolaLahanScreenState();
}

class _KelolaLahanScreenState extends State<KelolaLahanScreen> {
  List<Lahan> _lahanList = [];
  List<dynamic> _mandorInfo = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() { _loading = true; _error = null; });
    try {
      final lahanRaw = await ApiService.getLahan();
      final mandorInfo = await ApiService.getMandorInfo();
      setState(() {
        _lahanList = lahanRaw.map((e) => Lahan.fromJson(e)).toList();
        _mandorInfo = mandorInfo;
        _loading = false;
      });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  List<dynamic> _mandorForLahan(int lahanId) =>
      _mandorInfo.where((m) => m['lahan_id'] == lahanId).toList();

  Future<void> _openForm({Lahan? existing}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => LahanFormScreen(existing: existing)),
    );
    if (saved == true) await _loadData();
  }

  Future<void> _showAssignDialog(Lahan lahan) async {
    final usernameCtrl = TextEditingController();
    String? dialogError;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text('Assign Mandor ke ${lahan.nama}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: usernameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Username Mandor',
                  hintText: 'Username yang dipakai mandor saat daftar',
                  border: OutlineInputBorder(),
                ),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 8),
                Text(dialogError!, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ApiService.assignMandor(lahan.id, usernameCtrl.text.trim());
                  if (!dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
                  await _loadData();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Mandor berhasil di-assign')),
                    );
                  }
                } catch (e) {
                  setDialogState(() { dialogError = 'Akun mandor tidak ditemukan'; });
                }
              },
              child: const Text('Assign'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Lahan'),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: Text(AppStrings.btnTambahLahan),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)))
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _lahanList.length,
                    itemBuilder: (context, i) {
                      final lahan = _lahanList[i];
                      final mandors = _mandorForLahan(lahan.id);
                      final umurLabel = lahan.sudahDitanam
                          ? 'tahun tanam ${lahan.tahunTanam}'
                          : 'lahan kosong (belum ditanam)';
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(lahan.nama, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  ),
                                  StatusVerifikasiBadge(status: lahan.statusVerifikasi),
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 20),
                                    onPressed: () => _openForm(existing: lahan),
                                  ),
                                ],
                              ),
                              Text('${lahan.kode} · ${lahan.luasHa} ha · $umurLabel',
                                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
                              if (lahan.verifikasiCatatan != null && lahan.verifikasiCatatan!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text('${AppStrings.labelCatatanAdmin}: ${lahan.verifikasiCatatan}',
                                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.warning)),
                                ),
                              const SizedBox(height: 8),
                              const Text('Mandor bertugas:', style: TextStyle(fontWeight: FontWeight.w600)),
                              if (mandors.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.only(top: 4),
                                  child: Text('Belum ada mandor ditugaskan', style: TextStyle(color: Colors.grey)),
                                )
                              else
                                ...mandors.map((m) => Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Text('• ${m['mandor']?['full_name'] ?? m['mandor']?['username'] ?? '-'}'),
                                    )),
                              const SizedBox(height: AppSpacing.sm),
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.sm,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () => _showAssignDialog(lahan),
                                    icon: const Icon(Icons.person_add_alt),
                                    label: const Text('Assign Mandor'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => DokumenSertifikatScreen(lahan: lahan)),
                                    ),
                                    icon: const Icon(Icons.folder_open),
                                    label: Text(AppStrings.judulDokumenRiwayat),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
