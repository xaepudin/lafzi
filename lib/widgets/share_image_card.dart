import 'package:flutter/material.dart';

import '../core/app_strings.dart';
import '../models/ayat_quran.dart';

/// Visual preset for exported ayat images.
enum ShareCardStyle {
  paper(
    label: 'Kertas',
    background: Color(0xFFFAF8F2),
    border: Color(0xFFE3DEC9),
    header: Color(0xFF0B5538),
    accent: Color(0xFFB88A2E),
    arabic: Color(0xFF1A1E1B),
    translation: Color(0xFF4B534C),
    footer: Color(0xFF7B837C),
  ),
  emerald(
    label: 'Zamrud',
    background: Color(0xFF0B4630),
    border: Color(0xFF1D6548),
    header: Color(0xFFDFB963),
    accent: Color(0xFFDFB963),
    arabic: Color(0xFFFAF8F2),
    translation: Color(0xFFD5E6DC),
    footer: Color(0xFF9AC0AD),
  ),
  night(
    label: 'Gelap',
    background: Color(0xFF141A16),
    border: Color(0xFF2B352F),
    header: Color(0xFF7DD8A4),
    accent: Color(0xFFDFB963),
    arabic: Color(0xFFF0EFEA),
    translation: Color(0xFFB8C0B9),
    footer: Color(0xFF7E8780),
  );

  const ShareCardStyle({
    required this.label,
    required this.background,
    required this.border,
    required this.header,
    required this.accent,
    required this.arabic,
    required this.translation,
    required this.footer,
  });

  final String label;
  final Color background;
  final Color border;
  final Color header;
  final Color accent;
  final Color arabic;
  final Color translation;
  final Color footer;
}

/// The branded card rendered off-screen when the user shares an ayat as an
/// image.
class ShareImageCard extends StatelessWidget {
  const ShareImageCard({
    super.key,
    required this.ayat,
    required this.width,
    this.style = ShareCardStyle.paper,
    this.showTranslation = true,
  });

  final AyatQuran ayat;
  final double width;
  final ShareCardStyle style;
  final bool showTranslation;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      color: style.background,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 3,
                height: 16,
                decoration: BoxDecoration(
                  color: style.accent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  AppStrings.suratAyat(
                    ayat.surahName,
                    ayat.surahNo,
                    ayat.ayatNo,
                  ),
                  style: TextStyle(
                    color: style.header,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            ayat.displayArabic,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: 'MeQuran',
              fontSize: 27,
              height: 1.75,
              color: style.arabic,
            ),
          ),
          if (showTranslation) ...[
            const SizedBox(height: 16),
            Container(height: 1, color: style.border),
            const SizedBox(height: 14),
            Text(
              ayat.ayatIndonesian,
              style: TextStyle(
                color: style.translation,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              AppStrings.appName,
              style: TextStyle(
                color: style.footer,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
