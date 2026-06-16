import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_constants.dart';

class HelpFaqScreen extends StatelessWidget {
  const HelpFaqScreen({super.key});

  final List<Map<String, String>> _faqs = const [
    {
      'q': 'Bagaimana cara kerja skrining TBC?',
      'a': 'Kader menanyakan 4 gejala utama (Batuk ≥ 2 minggu, demam, keringat malam, BB turun) dan 5 faktor risiko. Jika tidak ada gejala utama, risiko otomatis rendah. Jika terdapat minimal 1 gejala utama, skor dihitung. Jika skor ≥ 8 maka dikategorikan Risiko Tinggi dan dirujuk ke faskes terdekat.'
    },
    {
      'q': 'Apa yang dilakukan jika warga terindikasi Risiko Tinggi?',
      'a': 'Aplikasi akan otomatis mencari klinik atau puskesmas terdekat menggunakan GPS. Kader disarankan mengarahkan warga ke puskesmas tersebut untuk pemeriksaan dahak (TCM) atau rontgen dada, serta mencatat data rujukan di aplikasi.'
    },
    {
      'q': 'Bagaimana cara kerja sinkronisasi data offline?',
      'a': 'Aplikasi ini menggunakan Hive untuk menyimpan data lokal saat tidak ada internet. Jika Anda melakukan skrining offline, data tersimpan di HP. Ketika internet aktif, buka menu "Skrining" dan klik tombol "Sinkron" di bagian atas untuk mengunggah data ke server Supabase.'
    },
    {
      'q': 'Bagaimana cara mengajukan usulan kegiatan sosial baru?',
      'a': 'Buka halaman "Jadwal", klik tombol "Usulkan Kegiatan" di pojok kanan atas, lalu isi formulir judul kegiatan, tanggal, waktu, lokasi, dan penjelasan singkat. Usulan Anda akan dikirim ke Super Admin untuk ditinjau dan disetujui.'
    },
    {
      'q': 'Akun kader saya masih berstatus verifikasi, kenapa?',
      'a': 'Setelah mendaftar, akun Anda harus disetujui terlebih dahulu oleh Super Admin STPI melalui web dashboard admin. Hubungi koordinator distrik Anda agar verifikasi dapat segera diselesaikan.'
    }
  ];

  Future<void> _contactSupport() async {
    final emailUri = Uri(
      scheme: 'mailto',
      path: 'support@stpi.or.id',
      queryParameters: {
        'subject': 'Bantuan Aplikasi STPI Mobile',
      },
    );
    try {
      if (await canLaunchUrl(emailUri)) {
        await launchUrl(emailUri);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundSoft,
      appBar: AppBar(
        title: const Text('Bantuan & FAQ'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Banner/Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ada pertanyaan?',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Temukan jawaban cepat atas pertanyaan umum seputar pendataan dan skrining TBC di bawah ini.',
                    style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Pertanyaan Sering Diajukan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.text),
            ),
            const SizedBox(height: 12),

            // FAQ accordion
            ..._faqs.map((faq) {
              return Card(
                elevation: 1,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: ExpansionTile(
                  title: Text(
                    faq['q']!,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.text),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  expandedAlignment: Alignment.topLeft,
                  children: [
                    Text(
                      faq['a']!,
                      style: const TextStyle(color: AppColors.textLight, height: 1.5, fontSize: 13),
                    )
                  ],
                ),
              );
            }).toList(),
            const SizedBox(height: 24),

            // Help Support Box
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  const Icon(Icons.support_agent, size: 48, color: AppColors.primary),
                  const SizedBox(height: 12),
                  const Text(
                    'Masih Butuh Bantuan?',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Hubungi tim support kami melalui email jika Anda mengalami kendala teknis lebih lanjut.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _contactSupport,
                    child: const Text('Hubungi Support'),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
