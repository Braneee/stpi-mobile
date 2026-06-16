import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/supabase_service.dart';

class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key});

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  final _searchController = TextEditingController();
  String _selectedTab = 'Semua';
  String _searchQuery = '';
  
  List<Map<String, dynamic>> _activityReports = [];
  bool _isLoadingReports = false;

  final List<Map<String, dynamic>> _annualReports = [
    {
      'judul': 'Laporan Tahunan STPI 2025',
      'kategori': 'Tahunan',
      'tanggal': '2025-12-31',
      'ukuran': '4.8 MB',
      'deskripsi': 'Ringkasan capaian eliminasi TBC tingkat nasional, program pendampingan, dan laporan keuangan 2025.',
    },
    {
      'judul': 'Laporan Tahunan STPI 2024',
      'kategori': 'Tahunan',
      'tanggal': '2024-12-31',
      'ukuran': '4.2 MB',
      'deskripsi': 'Laporan kinerja kader TB komunitas, screening massal, dan perluasan jangkauan klinik jejaring.',
    },
    {
      'judul': 'Rencana Strategis STPI Eliminasi TBC 2023-2030',
      'kategori': 'Tahunan',
      'tanggal': '2023-10-15',
      'ukuran': '8.5 MB',
      'deskripsi': 'Buku panduan strategi jangka panjang penanggulangan dan eliminasi TBC di Indonesia.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _fetchActivityReports();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchActivityReports() async {
    setState(() => _isLoadingReports = true);
    try {
      final supabase = ref.read(supabaseServiceProvider);
      final response = await supabase.client
          .from('report_a')
          .select('topik, jumlah_peserta, catatan, dibuat_pada')
          .order('dibuat_pada', ascending: false);

      if (response != null && response is List && response.isNotEmpty) {
        setState(() {
          _activityReports = response.map((r) => {
            'judul': 'Laporan Kegiatan: ${r['topik'] ?? 'Sosialisasi TBC'}',
            'kategori': 'Kegiatan',
            'tanggal': r['dibuat_pada'] != null ? r['dibuat_pada'].toString().substring(0, 10) : DateTime.now().toString().substring(0, 10),
            'ukuran': '15 KB',
            'deskripsi': 'Jumlah peserta: ${r['jumlah_peserta'] ?? 0} orang. Catatan: ${r['catatan'] ?? "-"}',
          }).toList();
        });
      } else {
        _setMockActivityReports();
      }
    } catch (_) {
      _setMockActivityReports();
    } finally {
      if (mounted) {
        setState(() => _isLoadingReports = false);
      }
    }
  }

  void _setMockActivityReports() {
    _activityReports = [
      {
        'judul': 'Laporan Kegiatan: Penyuluhan TB Cihideung',
        'kategori': 'Kegiatan',
        'tanggal': '2026-06-12',
        'ukuran': '12 KB',
        'deskripsi': 'Jumlah peserta: 25 orang. Topik: Gejala Utama TBC & etika batuk.',
      },
      {
        'judul': 'Laporan Kegiatan: Investigasi Kontak Cisarua',
        'kategori': 'Kegiatan',
        'tanggal': '2026-05-28',
        'ukuran': '18 KB',
        'deskripsi': 'Jumlah peserta: 8 orang. Topik: Pelacakan kontak erat pasien positif TBC aktif.',
      },
    ];
  }

  List<Map<String, dynamic>> get _allDocuments {
    return [..._annualReports, ..._activityReports];
  }

  List<Map<String, dynamic>> get _filteredDocuments {
    List<Map<String, dynamic>> list = _allDocuments;
    
    // Filter by tab
    if (_selectedTab == 'Laporan Tahunan') {
      list = _annualReports;
    } else if (_selectedTab == 'Laporan Kegiatan') {
      list = _activityReports;
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      list = list.where((doc) {
        final title = doc['judul'].toString().toLowerCase();
        final desc = doc['deskripsi'].toString().toLowerCase();
        return title.contains(_searchQuery.toLowerCase()) || desc.contains(_searchQuery.toLowerCase());
      }).toList();
    }

    return list;
  }

  Future<void> _simulateDownload(Map<String, dynamic> doc) async {
    double progress = 0.0;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future.delayed(const Duration(milliseconds: 150), () {
              if (progress < 1.0) {
                setDialogState(() {
                  progress += 0.1;
                });
              } else {
                Navigator.of(context).pop(); // Dismiss download dialog
                _showSuccessDownload(doc['judul']);
              }
            });

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Mengunduh Dokumen', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    doc['judul'],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, color: AppColors.textLight),
                  ),
                  const SizedBox(height: 20),
                  LinearProgressIndicator(
                    value: progress,
                    color: AppColors.primary,
                    backgroundColor: AppColors.border,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${(progress * 100).toInt()}% selesai',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSuccessDownload(String documentName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Berhasil mengunduh: $documentName'),
        backgroundColor: AppColors.riskLow,
        action: SnackBarAction(
          label: 'Buka',
          textColor: Colors.white,
          onPressed: () {
            // Simulated opening
            showModalBottomSheet(
              context: context,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              builder: (context) {
                return Container(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.picture_as_pdf, color: AppColors.primary, size: 32),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              documentName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 32),
                      const Text(
                        'Konten Laporan',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Ini adalah pratinjau dokumen laporan resmi Stop TB Partnership Indonesia (STPI). Dokumen ini berisi data pencapaian program, evaluasi kader, dan analisis skrining warga di wilayah intervensi.',
                        style: TextStyle(color: AppColors.textLight, height: 1.5, fontSize: 13),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Tutup Pratinjau'),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final docs = _filteredDocuments;

    return Scaffold(
      backgroundColor: AppColors.backgroundSoft,
      appBar: AppBar(
        title: const Text('Dokumen Laporan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchActivityReports,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search & Filters Panel
          Container(
            color: AppColors.background,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                // Search Bar
                TextField(
                  controller: _searchController,
                  onChanged: (v) {
                    setState(() {
                      _searchQuery = v;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Cari nama dokumen...',
                    prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
                const SizedBox(height: 12),
                
                // Tabs
                Row(
                  children: ['Semua', 'Laporan Tahunan', 'Laporan Kegiatan'].map((tab) {
                    final isSelected = _selectedTab == tab;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _selectedTab = tab;
                            });
                          },
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.primaryLight : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected ? AppColors.primary : AppColors.border,
                              ),
                            ),
                            child: Text(
                              tab.replaceAll('Laporan ', ''),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isSelected ? AppColors.primary : AppColors.textLight,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          // Documents List
          Expanded(
            child: _isLoadingReports
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : docs.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.folder_open, size: 60, color: AppColors.textMuted),
                            const SizedBox(height: 12),
                            Text(
                              'Dokumen tidak ditemukan',
                              style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final isTahunan = doc['kategori'] == 'Tahunan';
                          
                          final parsedDate = DateTime.tryParse(doc['tanggal'] ?? '') ?? DateTime.now();
                          final formattedDate = DateFormat('dd MMM yyyy').format(parsedDate);

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(color: AppColors.border),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // File Icon
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: isTahunan 
                                          ? AppColors.primaryLight 
                                          : Colors.blue.withOpacity(0.08),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      isTahunan ? Icons.picture_as_pdf : Icons.analytics_outlined,
                                      color: isTahunan ? AppColors.primary : Colors.blue,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  
                                  // Details
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: isTahunan 
                                                    ? AppColors.primaryLight 
                                                    : Colors.blue.withOpacity(0.08),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                isTahunan ? 'Tahunan' : 'Kegiatan',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                  color: isTahunan ? AppColors.primary : Colors.blue,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              doc['ukuran'],
                                              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          doc['judul'],
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          doc['deskripsi'],
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 12, color: AppColors.textLight, height: 1.4),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              formattedDate,
                                              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                            ),
                                            InkWell(
                                              onTap: () => _simulateDownload(doc),
                                              borderRadius: BorderRadius.circular(8),
                                              child: const Padding(
                                                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                child: Row(
                                                  children: [
                                                    Icon(Icons.download, size: 16, color: AppColors.primary),
                                                    SizedBox(width: 4),
                                                    Text(
                                                      'Unduh',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: AppColors.primary,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
