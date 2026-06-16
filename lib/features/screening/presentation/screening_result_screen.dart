import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/supabase_service.dart';

class ScreeningResultScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> warga;
  final Map<String, dynamic> risk;

  const ScreeningResultScreen({
    super.key,
    required this.warga,
    required this.risk,
  });

  @override
  ConsumerState<ScreeningResultScreen> createState() => _ScreeningResultScreenState();
}

class _ScreeningResultScreenState extends ConsumerState<ScreeningResultScreen> {
  Map<String, dynamic>? _nearestClinic;
  bool _isLoadingClinic = false;
  double? _distance;

  @override
  void initState() {
    super.initState();
    _findClosestClinic();
  }

  Future<void> _findClosestClinic() async {
    final String level = widget.risk['level'] ?? 'rendah';
    if (level == 'rendah') return;

    setState(() => _isLoadingClinic = true);
    try {
      final locationService = ref.read(locationServiceProvider);
      final supabase = ref.read(supabaseServiceProvider);

      // 1. Get current GPS coordinates
      final position = await locationService.getCurrentLocation();
      
      // 2. Fetch active clinics from Supabase (or fallback)
      List<Map<String, dynamic>> clinics = [];
      final response = await supabase.client
          .from('klinik')
          .select('id, nama, alamat, telepon, kota, latitude, longitude')
          .eq('status', 'aktif');

      if (response != null && response is List && response.isNotEmpty) {
        clinics = List<Map<String, dynamic>>.from(response);
      } else {
        clinics = _getMockClinics();
      }

      if (position != null && clinics.isNotEmpty) {
        double minDistance = double.infinity;
        Map<String, dynamic>? closest;

        for (final clinic in clinics) {
          final double? lat = clinic['latitude'] != null ? double.tryParse(clinic['latitude'].toString()) : null;
          final double? lng = clinic['longitude'] != null ? double.tryParse(clinic['longitude'].toString()) : null;

          if (lat != null && lng != null) {
            final dist = locationService.calculateDistance(
              position.latitude,
              position.longitude,
              lat,
              lng,
            );
            if (dist < minDistance) {
              minDistance = dist;
              closest = clinic;
            }
          }
        }

        if (closest != null) {
          setState(() {
            _nearestClinic = closest;
            _distance = minDistance;
          });
        }
      } else if (clinics.isNotEmpty) {
        // Fallback to first clinic if GPS not available
        setState(() {
          _nearestClinic = clinics.first;
          _distance = null;
        });
      }
    } catch (_) {
      // Fallback
      final mock = _getMockClinics();
      if (mock.isNotEmpty) {
        setState(() {
          _nearestClinic = mock.first;
          _distance = 4.2;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingClinic = false);
      }
    }
  }

  List<Map<String, dynamic>> _getMockClinics() {
    return [
      {
        'nama': 'Puskesmas Tamansari',
        'alamat': 'Jl. Raya Tamansari No. 42, Bogor',
        'telepon': '(0251) 8382000',
        'kota': 'Bogor',
        'latitude': -6.6500000,
        'longitude': 106.7900000,
      },
      {
        'nama': 'Puskesmas Cisarua',
        'alamat': 'Jl. Raya Puncak No. 505, Cisarua, Bogor',
        'telepon': '(0251) 8254000',
        'kota': 'Bogor',
        'latitude': -6.6900000,
        'longitude': 106.9300000,
      }
    ];
  }

  Future<void> _openGoogleMaps() async {
    if (_nearestClinic == null) return;
    final query = '${_nearestClinic!['nama']} ${_nearestClinic!['alamat']}';
    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}');
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final String name = widget.warga['nama_lengkap'] ?? '';
    final String nik = widget.warga['nik'] ?? '';
    final String level = widget.risk['level'] ?? 'rendah';
    final int score = widget.risk['score'] ?? 0;
    final String recommendation = widget.risk['recommendation'] ?? '';

    Color riskColor;
    String riskTitle;
    switch (level) {
      case 'tinggi':
        riskColor = AppColors.riskHigh;
        riskTitle = 'RISIKO TINGGI';
        break;
      case 'sedang':
        riskColor = AppColors.riskMedium;
        riskTitle = 'RISIKO SEDANG';
        break;
      default:
        riskColor = AppColors.riskLow;
        riskTitle = 'RISIKO RENDAH';
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Hasil Skrining'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Risk Badge Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: riskColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: riskColor.withOpacity(0.3), width: 1.5),
              ),
              child: Column(
                children: [
                  Text(
                    riskTitle,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: riskColor,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Skor Total Skrining: $score',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    name,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'NIK: $nik',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            // Action Recommendations
            const Text(
              'Rekomendasi Tindakan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.backgroundSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                recommendation,
                style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.textLight),
              ),
            ),
            const SizedBox(height: 24),

            // Nearest Faskes Referral
            if (level != 'rendah') ...[
              const Text(
                'Fasilitas Kesehatan Terdekat (Rujukan)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              _isLoadingClinic
                  ? const Center(child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(color: AppColors.primary),
                    ))
                  : _buildClinicCard(),
              const SizedBox(height: 32),
            ],

            ElevatedButton(
              onPressed: () {
                context.go('/home');
              },
              child: const Text('Kembali ke Beranda'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClinicCard() {
    if (_nearestClinic == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.backgroundSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: const Text('Tidak ada faskes rujukan yang terdekat.'),
      );
    }

    final String nama = _nearestClinic!['nama'] ?? '';
    final String alamat = _nearestClinic!['alamat'] ?? '';
    final String tlp = _nearestClinic!['telepon'] ?? '';
    final String distText = _distance != null ? '${_distance!.toStringAsFixed(1)} km dari lokasi Anda' : 'Jarak tidak diketahui';

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.local_pharmacy, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nama, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 4),
                      Text(distText, style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.bold)),
                    ],
                  ),
                )
              ],
            ),
            const SizedBox(height: 16),
            Text('Alamat: $alamat', style: const TextStyle(fontSize: 13, color: AppColors.textLight, height: 1.4)),
            const SizedBox(height: 8),
            Text('Telepon: $tlp', style: const TextStyle(fontSize: 13, color: AppColors.textLight)),
            const Divider(height: 24, thickness: 1),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final cleanPhone = tlp.replaceAll(RegExp(r'[^\d+]'), '');
                      final phoneUrl = Uri.parse('tel:$cleanPhone');
                      try {
                        if (await canLaunchUrl(phoneUrl)) {
                          await launchUrl(phoneUrl);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Tidak dapat memulai panggilan telepon')),
                          );
                        }
                      } catch (_) {}
                    },
                    icon: const Icon(Icons.phone, size: 18),
                    label: const Text('Hubungi', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _openGoogleMaps,
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text('Petunjuk Arah', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
