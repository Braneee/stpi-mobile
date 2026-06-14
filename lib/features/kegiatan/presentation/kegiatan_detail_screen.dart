import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/supabase_service.dart';

class KegiatanDetailScreen extends ConsumerStatefulWidget {
  final String id;
  const KegiatanDetailScreen({super.key, required this.id});

  @override
  ConsumerState<KegiatanDetailScreen> createState() => _KegiatanDetailScreenState();
}

class _KegiatanDetailScreenState extends ConsumerState<KegiatanDetailScreen> {
  Map<String, dynamic>? _kegiatan;
  List<Map<String, dynamic>> _materi = [];
  List<Map<String, dynamic>> _dokumentasi = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchDetailData();
  }

  Future<void> _fetchDetailData() async {
    setState(() => _isLoading = true);
    try {
      final supabase = ref.read(supabaseServiceProvider);
      // Fetch kegiatan detail
      final response = await supabase.client
          .from('kegiatan_sosial')
          .select('id, judul, tanggal, jam_mulai, jam_selesai, lokasi, status, deskripsi, banner')
          .eq('id', widget.id)
          .single();

      if (response != null) {
        setState(() {
          _kegiatan = Map<String, dynamic>.from(response);
        });

        // Fetch materi
        final matResponse = await supabase.client
            .from('materi_kegiatan')
            .select('judul, konten, icon, urutan')
            .eq('kegiatan_id', widget.id)
            .order('urutan');
        if (matResponse != null) {
          setState(() {
            _materi = List<Map<String, dynamic>>.from(matResponse);
          });
        }

        // Fetch dokumentasi
        final dokResponse = await supabase.client
            .from('dokumentasi_kegiatan')
            .select('file_path, caption')
            .eq('kegiatan_id', widget.id)
            .order('urutan');
        if (dokResponse != null) {
          setState(() {
            _dokumentasi = List<Map<String, dynamic>>.from(dokResponse);
          });
        }
      } else {
        _setMockDetails();
      }
    } catch (_) {
      _setMockDetails();
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _setMockDetails() {
    _kegiatan = {
      'id': widget.id,
      'judul': 'Penyelamatan Nyawa di Desa "Kantong TB"',
      'tanggal': '2026-06-20',
      'jam_mulai': '08:00:00',
      'jam_selesai': '12:00:00',
      'lokasi': 'Balai Desa Cihideung Udik, Cisarua, Bogor',
      'status': 'published',
      'deskripsi': 'Skrining X-Ray massal, sosialisasi TBC, dan investigasi kontak serumah di daerah desa rawan penularan kaki Gunung Salak.',
      'banner': null,
    };

    _materi = [
      {
        'judul': 'Apa itu TBC?',
        'konten': 'Tuberkulosis (TBC) adalah penyakit menular paru-paru yang disebabkan oleh bakteri Mycobacterium tuberculosis.',
        'icon': 'info',
      },
      {
        'judul': 'Gejala Utama TBC',
        'konten': 'Batuk terus menerus ≥ 2 minggu, demam, keringat malam tanpa aktivitas, dan penurunan berat badan secara signifikan.',
        'icon': 'warning',
      }
    ];

    _dokumentasi = [
      {'file_path': AppAssets.news1, 'caption': 'Skrining X-ray warga'},
      {'file_path': AppAssets.news2, 'caption': 'Konsultasi medis'},
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    if (_kegiatan == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Kegiatan tidak ditemukan')),
      );
    }

    final String title = _kegiatan!['judul'] ?? '';
    final String location = _kegiatan!['lokasi'] ?? '';
    final String desc = _kegiatan!['deskripsi'] ?? '';
    final String status = _kegiatan!['status'] ?? 'draft';
    final isCompleted = status == 'completed';

    final DateTime parsedDate = DateTime.tryParse(_kegiatan!['tanggal'] ?? '') ?? DateTime.now();
    final String formattedDate = DateFormat('dd MMMM yyyy').format(parsedDate);
    final String jam = '${_kegiatan!['jam_mulai'] ?? ''} - ${_kegiatan!['jam_selesai'] ?? 'Selesai'}';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // Elegant Sliver Bar with Image Banner
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Image.asset(
                AppAssets.heroBg,
                fit: BoxFit.cover,
                color: Colors.black.withOpacity(0.3),
                colorBlendMode: BlendMode.darken,
              ),
            ),
            leading: CircleAvatar(
              backgroundColor: Colors.white,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.text),
                onPressed: () => context.pop(),
              ),
            ),
          ),
          
          SliverList(
            delegate: SliverChildListDelegate([
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Status Badge
                    Row(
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
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isCompleted ? Colors.purple : AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    
                    // Title
                    Text(
                      title,
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Meta items
                    _buildMetaItem(Icons.calendar_today_outlined, formattedDate),
                    const SizedBox(height: 8),
                    _buildMetaItem(Icons.access_time, jam),
                    const SizedBox(height: 8),
                    _buildMetaItem(Icons.location_on_outlined, location),
                    const Divider(height: 32, thickness: 1),

                    // Description
                    const Text(
                      'Tentang Kegiatan',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      desc,
                      style: const TextStyle(color: AppColors.textLight, height: 1.5, fontSize: 14),
                    ),
                    const SizedBox(height: 24),

                    // Materi Edukasi list
                    if (_materi.isNotEmpty) ...[
                      const Text(
                        'Materi Edukasi TBC',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      ..._materi.map((mat) {
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ExpansionTile(
                            leading: const Icon(Icons.menu_book, color: AppColors.primary),
                            title: Text(
                              mat['judul'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  mat['konten'] ?? '',
                                  style: const TextStyle(color: AppColors.textLight, height: 1.4),
                                ),
                              )
                            ],
                          ),
                        );
                      }).toList(),
                      const SizedBox(height: 24),
                    ],

                    // Galeri Dokumentasi
                    if (_dokumentasi.isNotEmpty) ...[
                      const Text(
                        'Dokumentasi Kegiatan',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.3,
                        ),
                        itemCount: _dokumentasi.length,
                        itemBuilder: (context, index) {
                          final img = _dokumentasi[index];
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              img['file_path'] ?? AppAssets.news1,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(color: AppColors.border),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 32),
                    ],

                    // Action buttons
                    if (!isCompleted) ...[
                      ElevatedButton(
                        onPressed: () => context.push('/screening/kegiatan/${_kegiatan!['id']}'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Text('Mulai Sesi Skrining'),
                      ),
                      const SizedBox(height: 12),
                    ],
                    OutlinedButton(
                      onPressed: () => context.push('/rekap/${_kegiatan!['id']}'),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: Text(
                        isCompleted ? 'Lihat Rekap Sosialisasi' : 'Isi Rekap Sosialisasi (Report A)',
                        style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              )
            ]),
          )
        ],
      ),
    );
  }

  Widget _buildMetaItem(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14, color: AppColors.textLight, height: 1.2),
          ),
        )
      ],
    );
  }
}
