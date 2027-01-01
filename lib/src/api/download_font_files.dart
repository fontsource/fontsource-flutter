import 'dart:async';
import 'dart:io';

import 'package:fontsource/src/api/constants.dart';
import 'package:fontsource/src/cli/font_asset.dart';
import 'package:fontsource/src/utils.dart';
import 'package:http/http.dart' as http;
import 'package:pool/pool.dart';

Future<void> downloadBatchFontFiles(List<FontAssetVariant> variants) async {
  const maxConcurrency = 8;

  final client = http.Client();
  final pool = Pool(maxConcurrency);

  var completed = 0;
  final failedVariants = <(FontAssetVariant, Object)>[];

  void updateProgress() {
    stdout.write(
      '\rDownloading: $completed/${variants.length} '
      '(Failed: ${failedVariants.length})',
    );
  }

  try {
    await Future.wait(
      variants.map(
        (variant) => pool.withResource(() async {
          try {
            await _downloadFontWithRetry(variant, client);
          } catch (e) {
            failedVariants.add((variant, e));
          } finally {
            completed++;
            updateProgress();
          }
        }),
      ),
    );
  } finally {
    client.close();
    stdout.writeln();
  }

  if (failedVariants.isNotEmpty) {
    stderr.writeln('\nCompleted with ${failedVariants.length} error(s):');
    for (final failedVariant in failedVariants) {
      stderr.writeln('${failedVariant.$1}\n${failedVariant.$2}\n');
    }
  }
}

Future<void> _downloadFontWithRetry(
  FontAssetVariant variant,
  http.Client client,
) async {
  const maxRetries = 3;

  final url = Uri.https(
    fontsourceApiHost,
    '/fonts/${variant.id}@${variant.version ?? 'latest'}/${variant.subset}-${variant.weight}-${variant.style}.ttf',
  );

  var attempt = 0;
  while (true) {
    final response = await client.get(url);

    if (response.statusCode < 400) {
      final path = variant.toPath();
      mkParentDir(path);
      final file = File(path);
      await file.writeAsBytes(response.bodyBytes);
      return;
    }

    if (response.statusCode == 404 || attempt > maxRetries) {
      checkResponseSuccess(url, response);
    }

    await Future.delayed(Duration(seconds: 1 << attempt));

    attempt++;
  }
}
