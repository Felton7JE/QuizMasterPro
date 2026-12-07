import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'package:quizmaster_pro/widgets/core/loading_logo.dart';

class LoadingHelper {
  /// Shows a loading indicator, executes [fetchData], pre-caches images from [extractImageUrls],
  /// and then navigates to [routeName].
  static Future<void> navigateWithPreload({
    required BuildContext context,
    required String routeName,
    required Future<void> Function() fetchData,
    required List<String?> Function() extractImageUrls,
    Object? arguments,
  }) async {
    // 1. Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black54,
      builder: (_) => const Center(
        child: LoadingLogo(size: 80),
      ),
    );

    try {
      // 2. Fetch data
      await fetchData();

      // 3. Extract and precache images (ignorar emojis, frases e chaves que não são imagens)
      if (context.mounted) {
        final urls = extractImageUrls()
            .where((url) {
              if (url == null || url.isEmpty) return false;
              final lower = url.toLowerCase();
              return lower.startsWith('http://') ||
                  lower.startsWith('https://') ||
                  lower.endsWith('.png') ||
                  lower.endsWith('.jpg') ||
                  lower.endsWith('.jpeg') ||
                  lower.endsWith('.webp') ||
                  lower.endsWith('.gif');
            })
            .cast<String>()
            .toList();
        final precacheFutures = urls.map((url) {
          final resolved = ApiService.resolveImageUrl(url);
          if (resolved != null) {
            return precacheImage(NetworkImage(resolved), context, onError: (e, stackTrace) {
              debugPrint('Error precaching image: $resolved - $e');
            });
          }
          return Future.value();
        });
        await Future.wait(precacheFutures);
      }
    } catch (e) {
      debugPrint('Error in navigateWithPreload: $e');
    } finally {
      if (context.mounted) {
        // 4. Pop loading dialog
        Navigator.of(context).pop();

        // 5. Navigate to the actual screen
        Navigator.pushNamed(context, routeName, arguments: arguments);
      }
    }
  }
}
