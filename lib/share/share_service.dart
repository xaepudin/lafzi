import 'package:flutter/foundation.dart' show Uint8List, compute, kIsWeb;
import 'package:flutter/material.dart';
import 'package:image/image.dart' as image_lib;
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_strings.dart';
import '../models/ayat_quran.dart';
import '../widgets/share_image_card.dart';
import 'image_download.dart';
import 'share_image_file.dart';

class ShareService {
  ShareService._();

  static final ShareService instance = ShareService._();

  Future<void> shareText({
    required String suratAyat,
    required String arabic,
    required String translation,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        title: AppStrings.shareUsing,
        text: '$suratAyat\n\n$arabic\n$translation',
      ),
    );
  }

  Future<void> shareImage({
    required BuildContext context,
    required AyatQuran ayat,
    ShareCardStyle style = ShareCardStyle.paper,
    bool showTranslation = true,
  }) async {
    final jpeg = await _renderJpeg(
      context: context,
      ayat: ayat,
      style: style,
      showTranslation: showTranslation,
    );
    final file = await shareImageFile(jpeg, name: _imageName());

    await SharePlus.instance.share(
      ShareParams(title: AppStrings.shareUsing, files: [file]),
    );
  }

  /// Downloads the rendered image instead of opening the share sheet.
  ///
  /// Returns false when the user cancels the native save dialog.
  Future<bool> saveImage({
    required BuildContext context,
    required AyatQuran ayat,
    ShareCardStyle style = ShareCardStyle.paper,
    bool showTranslation = true,
  }) async {
    final jpeg = await _renderJpeg(
      context: context,
      ayat: ayat,
      style: style,
      showTranslation: showTranslation,
    );
    return downloadImage(jpeg, name: _imageName());
  }

  Future<Uint8List> _renderJpeg({
    required BuildContext context,
    required AyatQuran ayat,
    required ShareCardStyle style,
    required bool showTranslation,
  }) async {
    final media = MediaQuery.of(context);
    final theme = Theme.of(context);
    final cardWidth = media.size.width.clamp(320.0, 480.0);
    // Use the theme's body style rather than DefaultTextStyle.of(context):
    // the ambient default at the share entry point can be Flutter's error-box
    // style (monospace, yellow underline), which would leak into the image.
    final defaultTextStyle = (theme.textTheme.bodyMedium ?? const TextStyle())
        .copyWith(
          decoration: TextDecoration.none,
          decorationColor: null,
          backgroundColor: null,
        );

    final card = Material(
      color: Colors.transparent,
      child: Theme(
        data: theme,
        child: DefaultTextStyle(
          style: defaultTextStyle,
          child: MediaQuery(
            data: media,
            child: ShareImageCard(
              ayat: ayat,
              width: cardWidth,
              style: style,
              showTranslation: showTranslation,
            ),
          ),
        ),
      ),
    );

    final bytes = await ScreenshotController().captureFromLongWidget(
      card,
      context: context,
      pixelRatio: media.devicePixelRatio.clamp(1.0, 3.0),
      delay: const Duration(milliseconds: 120),
    );

    // Offload pure-Dart PNG decode + JPEG encode to a background isolate on
    // native platforms so the progress dialog stays responsive.
    return kIsWeb
        ? _encodePngToJpeg(bytes)
        : compute(_encodePngToJpeg, bytes);
  }

  String _imageName() => 'IMG_${DateTime.now().millisecondsSinceEpoch}.jpg';
}

Uint8List _encodePngToJpeg(Uint8List pngBytes) {
  final decoded = image_lib.decodePng(pngBytes);
  if (decoded == null) {
    throw const FormatException('Unable to decode the rendered image');
  }
  return Uint8List.fromList(image_lib.encodeJpg(decoded, quality: 90));
}
