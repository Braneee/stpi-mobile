import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/supabase_service.dart';

class KegiatanView extends ConsumerStatefulWidget {
  const KegiatanView({super.key});

  @override
  ConsumerState<KegiatanView> createState() => _KegiatanViewState();
}

class _KegiatanViewState extends ConsumerState<KegiatanView> {
  List<Map<String, dynamic>> _kegiatanList = [];
  bool _isLoading = false;
  String _selectedFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    _fetchKegiatan();
  }

  Future<void> _fetchKegiatan() async {
    setState(() => _isLoading = true);
    try {
      final supabase = ref.read(supabaseServiceProvider);
      // Fetch kegiatan from Supabase
      var query = supabase.client
          .from('kegiatan_sosial')
          .select('id, judul, tanggal, lokasi, status, deskripsi');
      
      final response = await query.order('tanggal', ascending: false);

      if (response != null && response is List && response.isNotEmpty) {
        setState(() {
          _kegiatanList = List<Map<String, dynamic>>.from(response);
        });
      } else {
        _setMockKegiatan();
      }
    } catch (_) {
      _setMockKegiatan();
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _setMockKegiatan() {
    _kegiatanList = [
      {
        'id': 1,
        'judul': 'Penyelamatan Nyawa di Desa "Kantong TB"',
        'tanggal': '2026-06-20',
        'lokasi': 'Balai Desa Cihideung Udik, Bogor',
        'status': 'published',
        'deskripsi': 'Skrining X-Ray massal dan edukasi pencegahan TBC untuk warga kaki gunung.',
      },
      {
        'id': 2,
        'judul': 'PPM Penanggulangan TBC Komunitas',
        'tanggal': '2026-06-25',
        'lokasi': 'Kecamatan Cisarua, Bogor',
        'status': 'published',
        'deskripsi': 'Sosialisasi dan investigasi kontak serumah di pemukiman padat.',
      },
      {
        'id': 3,
        'judul': 'Skrining Puskesmas Tamansari',
        'tanggal': '2026-05-15',
        'lokasi': 'Balai RT 02 Tamansari, Bogor',
        'status': 'completed',
        'deskripsi': 'Skrining dan rekap kasus TBC warga.',
      }
    ];
  }

  List<Map<String, dynamic>> get _filteredKegiatan {
    if (_selectedFilter == 'Semua') return _kegiatanList;
    if (_selectedFilter == 'Akan Datang') {
      return _kegiatanList.where((k) => k['status'] == 'published').toList();
    }
    if (_selectedFilter == 'Selesai') {
      return _kegiatanList.where((k) => k['status'] == 'completed').toList();
    }
    return _kegiatanList;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Jadwal Kegiatan'),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/create-event').then((_) => _fetchKegiatan()),
            icon: const Icon(Icons.add, color: AppColors.primary, size: 18),
            label: const Text(
              'Usulkan',
              style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchKegiatan,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterTabs(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _buildList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabs() {
    final filters = ['Semua', 'Akan Datang', 'Selesai'];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.backgroundSoft,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: filters.map((filter) {
          final isSelected = _selectedFilter == filter;
          return ChoiceChip(
            label: Text(
              filter,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.text,
                fontWeight: FontWeight.bold,
              ),
            ),
            selected: isSelected,
            selectedColor: AppColors.primary,
            backgroundColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: isSelected ? AppColors.primary : AppColors.border),
            ),
            onSelected: (selected) {
              if (selected) {
                setState(() => _selectedFilter = filter);
              }
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildList() {
    final list = _filteredKegiatan;
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.event_busy, size: 60, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(
              'Tidak ada kegiatan ditemukan',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: list.length,
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemBuilder: (context, index) {
        final kegiatan = list[index];
        final String status = kegiatan['status'] ?? 'draft';
        final isCompleted = status == 'completed';
        
        final DateTime parsedDate = DateTime.tryParse(kegiatan['tanggal'] ?? '') ?? DateTime.now();
        final String formattedDate = DateFormat('dd MMMM yyyy').format(parsedDate);

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? Colors.purple.withOpacity(0.1)
                            : AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isCompleted ? 'Selesai' : 'Akan Datang',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isCompleted ? Colors.purple : AppColors.primary,
                        ),
                      ),
                    ),
                    Text(
                      formattedDate,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  kegiatan['judul'] ?? '',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  kegiatan['deskripsi'] ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textLight, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 16, color: AppColors.textMuted),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        kegiatan['lokasi'] ?? '',
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24, thickness: 1),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => context.push('/kegiatan/${kegiatan['id']}'),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: const Text('Detail', style: TextStyle(color: AppColors.text)),
                      ),
                    ),
                    if (!isCompleted) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => context.push('/screening/kegiatan/${kegiatan['id']}'),
                          child: const Text('Skrining'),
                        ),
                      ),
                    ],
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }
}
