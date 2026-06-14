import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';

class ArticleDetailScreen extends StatelessWidget {
  final String slug;

  const ArticleDetailScreen({super.key, required this.slug});

  @override
  Widget build(BuildContext context) {
    // Look up article info from StpiData equivalent definitions
    final article = _getArticleBySlug(slug);

    final String title = article['title'] ?? 'Artikel STPI';
    final String author = article['author'] ?? 'Tim STPI';
    final String date = article['date'] ?? '15 Jan 2026';
    final String category = article['category'] ?? 'Seputar TBC';
    final String img = article['img'] ?? AppAssets.news1;
    final List<Map<String, dynamic>> content = article['content'] ?? [];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(category),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image Cover
            Image.asset(
              img,
              height: 220,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 220,
                color: AppColors.border,
                child: const Icon(Icons.image_outlined, size: 60, color: AppColors.textMuted),
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Meta Info
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          category.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        date,
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Title
                  Text(
                    title,
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Author
                  Row(
                    children: [
                      const Icon(Icons.edit_note, size: 16, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        'Penulis: $author',
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  const Divider(height: 32, thickness: 1),

                  // Paragraph Blocks
                  ...content.map((block) {
                    final String type = block['type'] ?? 'paragraph';
                    final String text = block['text'] ?? '';
                    
                    if (type == 'heading') {
                      return Padding(
                        padding: const EdgeInsets.only(top: 16, bottom: 8),
                        child: Text(
                          text,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                      );
                    }
                    
                    if (type == 'quote') {
                      final String? authorText = block['author'];
                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundSoft,
                          border: const Border(left: BorderSide(color: AppColors.primary, width: 4)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '"$text"',
                              style: const TextStyle(
                                fontStyle: FontStyle.italic,
                                color: AppColors.textLight,
                                height: 1.4,
                              ),
                            ),
                            if (authorText != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                '— $authorText',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.text,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }

                    if (type == 'list') {
                      final List<String> items = List<String>.from(block['items'] ?? []);
                      return Column(
                        children: items.map((item) {
                          return Padding(
                            padding: const EdgeInsets.only(left: 12, bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
                                Expanded(
                                  child: Text(
                                    item,
                                    style: const TextStyle(height: 1.4, color: AppColors.textLight),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    }

                    // Default Paragraph
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        text,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.textLight,
                          height: 1.5,
                        ),
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, dynamic> _getArticleBySlug(String slug) {
    // Mock exact database content matching Laravel StpiData
    final data = {
      'penyelamatan-nyawa-desa-kantong-tb': {
        'title': 'Penyelamatan Nyawa di Desa "Kantong TB": X-Ray Di Kaki Gunung, Di Derasnya Hujan',
        'category': 'Seputar TBC',
        'date': '15 Jan 2026',
        'author': 'Tim Lapangan STPI',
        'img': AppAssets.news1,
        'content': [
          {
            'type': 'paragraph',
            'text': 'Hujan di kaki gunung Bogor sering turun tanpa aba-aba. Jalanan menjadi licin, udara menggigil, dan rumah-rumah berdiri berjauhan mengikuti kontur perbukitan. Namun bagi Ibu Sari, kader komunitas STPI di Kecamatan Cisarua, cuaca bukan alasan untuk melewatkan kunjungan rutin ke pasien binaannya.',
          },
          {
            'type': 'paragraph',
            'text': '"Pak Asep sudah tiga hari tidak minum obat. Katanya pusing, katanya mual. Tapi saya tahu itu bukan alasan sesungguhnya — dia hampir menyerah," cerita Ibu Sari. Hari itu, ia mendaki lereng selama 40 menit untuk sampai ke rumah Pak Asep.',
          },
          {
            'type': 'heading',
            'text': 'Kunjungan yang Menyelamatkan',
          },
          {
            'type': 'quote',
            'text': 'Pasien TBC tidak butuh ceramah. Mereka butuh teman yang mau duduk dan mendengarkan. Obat bisa diberikan kapan saja, tapi kepercayaan dibangun pelan-pelan.',
            'author': 'Ibu Sari, Kader Komunitas STPI — Cisarua, Bogor',
          }
        ]
      },
      'rekrutmen-data-inputter-stpi': {
        'title': 'Rekrutmen Data Inputter Life-saving Facility and Community-based Service Delivery',
        'category': 'Karir',
        'date': '10 Feb 2026',
        'author': 'Tim HR STPI',
        'img': AppAssets.news2,
        'content': [
          {
            'type': 'paragraph',
            'text': 'Stop TB Partnership Indonesia (STPI) membuka rekrutmen untuk posisi Data Inputter dalam program Life-saving Facility and Community-based Service Delivery.',
          },
          {
            'type': 'heading',
            'text': 'Kualifikasi Utama',
          },
          {
            'type': 'list',
            'items': [
              'Minimal D3/S1 semua jurusan (diutamakan Kesehatan Masyarakat)',
              'Mampu mengoperasikan Microsoft Excel / Google Sheets',
              'Teliti dan mampu bekerja di bawah tekanan',
            ]
          }
        ]
      }
    };

    return data[slug] ?? {
      'title': 'Artikel TBC',
      'category': 'Kesehatan',
      'date': '13 Jun 2026',
      'author': 'Admin STPI',
      'img': AppAssets.news1,
      'content': [
        {'type': 'paragraph', 'text': 'Konten artikel edukasi TBC.'}
      ]
    };
  }
}
