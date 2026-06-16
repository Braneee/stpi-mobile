import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/hive_service.dart';
import '../../../core/services/supabase_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ScreeningHistoryView extends ConsumerStatefulWidget {
  const ScreeningHistoryView({super.key});

  @override
  ConsumerState<ScreeningHistoryView> createState() => _ScreeningHistoryViewState();
}

class _ScreeningHistoryViewState extends ConsumerState<ScreeningHistoryView> {
  List<Map<String, dynamic>> _resultsList = [];
  bool _isLoading = false;
  bool _isSyncing = false;
  int _offlineCount = 0;

  @override
  void initState() {
    super.initState();
    _loadScreenings();
  }

  Future<void> _loadScreenings() async {
    setState(() => _isLoading = true);
    
    // Check offline count from Hive
    final hive = ref.read(hiveServiceProvider);
    final offlineResults = hive.getResults();
    setState(() {
      _offlineCount = offlineResults.length;
    });

    try {
      final supabase = ref.read(supabaseServiceProvider);
      // Fetch screening results from Supabase if online
      final response = await supabase.client
          .from('screening_results')
          .select('id, diperiksa_pada, level_risiko, skor_total, catatan_kader, wargas(nama_lengkap, nik)')
          .order('diperiksa_pada', ascending: false);

      if (response != null && response is List) {
        setState(() {
          _resultsList = List<Map<String, dynamic>>.from(response);
        });
      } else {
        _setMockResults();
      }
    } catch (_) {
      _setMockResults();
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _setMockResults() {
    _resultsList = [
      {
        'id': 1,
        'diperiksa_pada': '2026-06-13T10:00:00Z',
        'level_risiko': 'tinggi',
        'skor_total': 8,
        'catatan_kader': '[STATUS: Sudah Cek Dahak] Warga sudah mendatangi Puskesmas Tamansari.',
        'wargas': {
          'nama_lengkap': 'Ahmad Fauzi',
          'nik': '3201010101010001',
        }
      },
      {
        'id': 2,
        'diperiksa_pada': '2026-06-12T15:30:00Z',
        'level_risiko': 'sedang',
        'skor_total': 5,
        'catatan_kader': 'Keluhan batuk musiman.',
        'wargas': {
          'nama_lengkap': 'Budi Santoso',
          'nik': '3201010101010002',
        }
      },
      {
        'id': 3,
        'diperiksa_pada': '2026-06-10T09:15:00Z',
        'level_risiko': 'rendah',
        'skor_total': 2,
        'catatan_kader': 'Kondisi fisik sehat.',
        'wargas': {
          'nama_lengkap': 'Siti Aminah',
          'nik': '3201010101010003',
        }
      }
    ];
  }

  Future<void> _syncOfflineData() async {
    setState(() => _isSyncing = true);
    final hive = ref.read(hiveServiceProvider);
    final supabase = ref.read(supabaseServiceProvider);

    final offlineWargas = hive.getWargas();
    final offlineResults = hive.getResults();

    if (offlineResults.isEmpty) {
      setState(() => _isSyncing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada data offline untuk disinkronisasi.')),
      );
      return;
    }

    try {
      final isDemoUrl = !dotenv.isInitialized || 
          (dotenv.env['SUPABASE_URL']?.contains('your-supabase-url') ?? true);
      
      if (isDemoUrl) {
        // Simulate network delay for demo sync
        await Future.delayed(const Duration(milliseconds: 1500));
      } else {
        // Sync warga records
        for (final warga in offlineWargas) {
          await supabase.client.from('wargas').upsert(warga);
        }

        // Sync screening result records
        for (final result in offlineResults) {
          await supabase.client.from('screening_results').upsert(result);
        }
      }

      // Clear Hive boxes after sync
      await hive.clearResults();
      await hive.clearWargas();
      
      setState(() {
        _offlineCount = 0;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isDemoUrl 
              ? 'Sinkronisasi berhasil disimulasikan (Demo Mode)!' 
              : 'Sinkronisasi data offline sukses!'),
          backgroundColor: AppColors.riskLow,
        ),
      );

      _loadScreenings();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal sinkronisasi: ${e.toString()}')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  String parseStatusRujukan(String? catatan) {
    if (catatan == null || catatan.isEmpty) return 'Dirujuk';
    final match = RegExp(r'^\[STATUS:\s*([^\]]+)\]').firstMatch(catatan);
    if (match != null) {
      return match.group(1) ?? 'Dirujuk';
    }
    return 'Dirujuk';
  }

  String removeStatusPrefix(String? catatan) {
    if (catatan == null || catatan.isEmpty) return '';
    return catatan.replaceFirst(RegExp(r'^\[STATUS:\s*[^\]]+\]\s*'), '');
  }

  String buildCatatanWithStatus(String status, String catatanText) {
    return '[STATUS: $status] $catatanText';
  }

  void _showFollowUpBottomSheet(Map<String, dynamic> result) {
    final String currentCatatan = result['catatan_kader'] ?? '';
    final String status = parseStatusRujukan(currentCatatan);
    final String cleanCatatan = removeStatusPrefix(currentCatatan);
    
    final controller = TextEditingController(text: cleanCatatan);
    String selectedStatus = status;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Update Status Rujukan',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      )
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 12),
                  const Text(
                    'Pilih Status Terbaru:',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['Dirujuk', 'Dalam Konfirmasi', 'Sudah Cek Dahak', 'Tolak Rujukan'].map((st) {
                      final isSelected = selectedStatus == st;
                      Color stColor = AppColors.riskMedium;
                      if (st == 'Sudah Cek Dahak') stColor = AppColors.riskLow;
                      if (st == 'Tolak Rujukan') stColor = AppColors.riskHigh;

                      return ChoiceChip(
                        label: Text(
                          st,
                          style: TextStyle(
                            color: isSelected ? Colors.white : AppColors.text,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: stColor,
                        backgroundColor: AppColors.backgroundSoft,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(color: isSelected ? stColor : AppColors.border),
                        ),
                        onSelected: (val) {
                          if (val) {
                            setModalState(() {
                              selectedStatus = st;
                            });
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Catatan Pemantauan / Tindak Lanjut:',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: controller,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Tuliskan catatan tindak lanjut warga...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      await _updateFollowUp(result, selectedStatus, controller.text.trim());
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Simpan Perubahan'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _updateFollowUp(Map<String, dynamic> result, String newStatus, String notes) async {
    final String fullCatatan = buildCatatanWithStatus(newStatus, notes);
    
    setState(() => _isLoading = true);

    try {
      final supabase = ref.read(supabaseServiceProvider);
      final hive = ref.read(hiveServiceProvider);
      final String wargaNik = result['wargas']?['nik'] ?? '';

      // Update in Supabase
      await supabase.client
          .from('screening_results')
          .update({'catatan_kader': fullCatatan})
          .eq('id', result['id']);

      // Try updating locally in Hive cache
      final localResults = hive.getResults();
      final localMatch = localResults.where((r) => r['warga_nik'] == wargaNik);
      if (localMatch.isNotEmpty) {
        final updatedData = Map<String, dynamic>.from(localMatch.first);
        updatedData['catatan_kader'] = fullCatatan;
        await hive.saveResult(wargaNik, updatedData);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status pemantauan rujukan berhasil diperbarui.')),
      );
      _loadScreenings();
    } catch (e) {
      // Offline fallback: save locally if remote update fails
      try {
        final hive = ref.read(hiveServiceProvider);
        final String wargaNik = result['wargas']?['nik'] ?? '';
        final localResults = hive.getResults();
        
        final updatedData = localResults.firstWhere(
          (r) => r['warga_nik'] == wargaNik,
          orElse: () => {
            'id': result['id'],
            'warga_nik': wargaNik,
            'level_risiko': result['level_risiko'],
            'skor_total': result['skor_total'],
            'diperiksa_pada': result['diperiksa_pada'],
          },
        );
        
        updatedData['catatan_kader'] = fullCatatan;
        await hive.saveResult(wargaNik, updatedData);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Koneksi terputus. Perubahan disimpan lokal (Offline).')),
        );
        _loadScreenings();
      } catch (_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memperbarui: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildDashboard() {
    final int total = _resultsList.length;
    final int tinggi = _resultsList.where((r) => r['level_risiko'] == 'tinggi').length;
    final int sedang = _resultsList.where((r) => r['level_risiko'] == 'sedang').length;
    final int rendah = _resultsList.where((r) => r['level_risiko'] == 'rendah').length;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ringkasan Skrining Komunitas',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.text),
          ),
          const SizedBox(height: 16),
          if (total > 0) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 10,
                child: Row(
                  children: [
                    if (rendah > 0)
                      Expanded(
                        flex: rendah,
                        child: Container(color: AppColors.riskLow),
                      ),
                    if (sedang > 0)
                      Expanded(
                        flex: sedang,
                        child: Container(color: AppColors.riskMedium),
                      ),
                    if (tinggi > 0)
                      Expanded(
                        flex: tinggi,
                        child: Container(color: AppColors.riskHigh),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildDashboardStatItem('Total', total.toString(), Colors.blue),
              _buildDashboardStatItem('Rendah', rendah.toString(), AppColors.riskLow),
              _buildDashboardStatItem('Sedang', sedang.toString(), AppColors.riskMedium),
              _buildDashboardStatItem('Tinggi', tinggi.toString(), AppColors.riskHigh),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildDashboardStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundSoft,
      appBar: AppBar(
        title: const Text('Riwayat Skrining Warga'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadScreenings,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_offlineCount > 0) _buildSyncBanner(),
          _buildDashboard(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _buildList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncBanner() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.riskMedium.withOpacity(0.08),
        border: const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, color: AppColors.riskMedium),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Terdapat $_offlineCount data skrining tersimpan lokal offline.',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          ElevatedButton(
            onPressed: _isSyncing ? null : _syncOfflineData,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              backgroundColor: AppColors.primary,
            ),
            child: _isSyncing
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.white),
                  )
                : const Text('Sinkron'),
          )
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_resultsList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.history_toggle_off, size: 60, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(
              'Belum ada riwayat skrining',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _resultsList.length,
      padding: const EdgeInsets.symmetric(vertical: 6),
      itemBuilder: (context, index) {
        final result = _resultsList[index];
        final String risk = result['level_risiko'] ?? 'rendah';
        final int score = result['skor_total'] ?? 0;
        final String name = result['wargas']?['nama_lengkap'] ?? 'Warga Anonim';
        final String nik = result['wargas']?['nik'] ?? '-';
        final String rawCatatan = result['catatan_kader'] ?? '';
        final String statusRujukan = parseStatusRujukan(rawCatatan);
        final String catatanClean = removeStatusPrefix(rawCatatan);
        final isTinggi = risk == 'tinggi';
        
        final DateTime parsedDate = DateTime.tryParse(result['diperiksa_pada'] ?? '') ?? DateTime.now();
        final String formattedDate = DateFormat('dd MMM yyyy, HH:mm').format(parsedDate.toLocal());

        Color riskColor;
        switch (risk) {
          case 'tinggi':
            riskColor = AppColors.riskHigh;
            break;
          case 'sedang':
            riskColor = AppColors.riskMedium;
            break;
          default:
            riskColor = AppColors.riskLow;
        }

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            onTap: isTinggi ? () => _showFollowUpBottomSheet(result) : null,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'NIK: $nik',
                              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              formattedDate,
                              style: const TextStyle(fontSize: 11, color: AppColors.textLight),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: riskColor.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              risk.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: riskColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Skor: $score',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          )
                        ],
                      )
                    ],
                  ),
                  if (isTinggi) ...[
                    const Divider(height: 24, thickness: 0.8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              statusRujukan == 'Sudah Cek Dahak'
                                  ? Icons.check_circle_outline
                                  : statusRujukan == 'Tolak Rujukan'
                                      ? Icons.cancel_outlined
                                      : Icons.access_time,
                              size: 16,
                              color: statusRujukan == 'Sudah Cek Dahak'
                                  ? AppColors.riskLow
                                  : statusRujukan == 'Tolak Rujukan'
                                      ? AppColors.riskHigh
                                      : AppColors.riskMedium,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Rujukan: $statusRujukan',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: statusRujukan == 'Sudah Cek Dahak'
                                    ? AppColors.riskLow
                                    : statusRujukan == 'Tolak Rujukan'
                                        ? AppColors.riskHigh
                                        : AppColors.riskMedium,
                              ),
                            ),
                          ],
                        ),
                        const Row(
                          children: [
                            Icon(Icons.edit_note, size: 16, color: AppColors.primary),
                            SizedBox(width: 4),
                            Text(
                              'Update Status',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        )
                      ],
                    ),
                    if (catatanClean.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Catatan: $catatanClean',
                          style: const TextStyle(fontSize: 12, color: AppColors.textLight, height: 1.4),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
