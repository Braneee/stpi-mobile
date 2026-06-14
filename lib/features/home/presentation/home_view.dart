import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/supabase_service.dart';

class HomeView extends ConsumerStatefulWidget {
  const HomeView({super.key});

  @override
  ConsumerState<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends ConsumerState<HomeView> {
  final PageController _carouselController = PageController();
  int _currentCarouselIndex = 0;
  List<Map<String, dynamic>> _kegiatanList = [];
  bool _isLoadingKegiatan = false;

  final List<Map<String, String>> _banners = [
    {
      'title': 'Satu Kolaborasi, Berjuta Harapan Sehat',
      'image': AppAssets.heroCard1,
    },
    {
      'title': 'Lindungi Keluarga, Putus Rantai Penularan TBC',
      'image': AppAssets.heroCard2,
    },
    {
      'title': 'Indonesia Bebas TBC, Mulai Dari Kita.',
      'image': AppAssets.heroCard3,
    },
  ];

  final List<Map<String, String>> _stats = [
    {'num': '158', 'label': 'Daerah Intervensi'},
    {'num': '2.3jt+', 'label': 'Orang Terjangkau'},
    {'num': '5,000+', 'label': 'Kader Terlatih'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchUpcomingKegiatan();
  }

  @override
  void dispose() {
    _carouselController.dispose();
    super.dispose();
  }

  Future<void> _fetchUpcomingKegiatan() async {
    setState(() => _isLoadingKegiatan = true);
    try {
      final supabase = ref.read(supabaseServiceProvider);
      // Fetch upcoming activities from Supabase (if online), otherwise use mock data
      final response = await supabase.client
          .from('kegiatan_sosial')
          .select('id, judul, tanggal, lokasi, status, deskripsi')
          .eq('status', 'published')
          .order('tanggal', ascending: true)
          .limit(2);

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
        setState(() => _isLoadingKegiatan = false);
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
      }
    ];
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          _buildHeader(),
          
          // Banner Carousel
          _buildBannerCarousel(),

          // Stats Counters
          _buildStatsCounters(),

          // Quick Action for Screening
          _buildQuickActionCard(),

          // Upcoming Activities Section
          _buildSectionHeader('Kegiatan Akan Datang', () => context.go('/home?tab=1')),
          _buildUpcomingKegiatanList(),

          // Recent Articles Section
          _buildSectionHeader('Artikel & Edukasi', () => context.go('/home?tab=2')),
          _buildRecentArticles(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final supabase = ref.read(supabaseServiceProvider);
    final user = supabase.currentUser;
    final String name = user?.email?.split('@').first ?? 'Kader STPI';

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      decoration: const BoxDecoration(
        color: AppColors.backgroundSoft,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, Selamat Bekerja!',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                name.toUpperCase(),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
              ),
            ],
          ),
          CircleAvatar(
            backgroundColor: AppColors.primaryLight,
            radius: 22,
            child: const Icon(
              Icons.person_outline,
              color: AppColors.primary,
            ),
          )
        ],
      ),
    );
  }

  Widget _buildBannerCarousel() {
    return SizedBox(
      height: 180,
      child: Stack(
        children: [
          PageView.builder(
            controller: _carouselController,
            onPageChanged: (index) {
              setState(() => _currentCarouselIndex = index);
            },
            itemCount: _banners.length,
            itemBuilder: (context, index) {
              final banner = _banners[index];
              return Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  image: DecorationImage(
                    image: AssetImage(banner['image']!),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Colors.black.withOpacity(0.4),
                      BlendMode.darken,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Text(
                      banner['title']!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          Positioned(
            bottom: 24,
            right: 32,
            child: Row(
              children: List.generate(_banners.length, (index) {
                return Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(left: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _currentCarouselIndex == index
                        ? AppColors.primary
                        : Colors.white.withOpacity(0.5),
                  ),
                );
              }),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildStatsCounters() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.backgroundSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: _stats.map((stat) {
          return Column(
            children: [
              Text(
                stat['num']!,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                stat['label']!,
                style: const TextStyle(
                  color: AppColors.textLight,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildQuickActionCard() {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      color: AppColors.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Skrining TB Mandiri',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Lakukan pemeriksaan gejala TBC warga binaan Anda secara cepat & terstruktur.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // If there's an active kegiatan, start screening
                if (_kegiatanList.isNotEmpty) {
                  final kegiatanId = _kegiatanList.first['id'];
                  context.push('/screening/kegiatan/$kegiatanId');
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Tidak ada kegiatan aktif untuk skrining saat ini.')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_moderator),
                  SizedBox(width: 8),
                  Text('Mulai Skrining Baru'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.text,
            ),
          ),
          TextButton(
            onPressed: onTap,
            child: const Text(
              'Lihat Semua',
              style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildUpcomingKegiatanList() {
    if (_isLoadingKegiatan) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    return Column(
      children: _kegiatanList.map((kegiatan) {
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.event, color: AppColors.primary),
            ),
            title: Text(
              kegiatan['judul'] ?? '',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      kegiatan['lokasi'] ?? '',
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
            onTap: () => context.push('/kegiatan/${kegiatan['id']}'),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRecentArticles() {
    // Top articles based on StpiData
    final articles = [
      {
        'slug': 'penyelamatan-nyawa-desa-kantong-tb',
        'title': 'Penyelamatan Nyawa di Desa "Kantong TB": X-Ray Di Kaki Gunung',
        'date': '15 Jan 2026',
        'img': AppAssets.news1,
      },
      {
        'slug': 'rekrutmen-data-inputter-stpi',
        'title': 'Rekrutmen Data Inputter Life-saving Facility',
        'date': '10 Feb 2026',
        'img': AppAssets.news2,
      }
    ];

    return Column(
      children: articles.map((art) {
        return Card(
          child: InkWell(
            onTap: () => context.push('/artikel/${art['slug']}'),
            borderRadius: BorderRadius.circular(16),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                  ),
                  child: Image.asset(
                    art['img']!,
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 100,
                      height: 100,
                      color: AppColors.border,
                      child: const Icon(Icons.image_outlined, color: AppColors.textMuted),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          art['title']!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          art['date']!,
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        )
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
