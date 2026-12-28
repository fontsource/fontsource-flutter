import 'dart:typed_data';

import 'package:fontsource/src/api/constants.dart';
import 'package:fontsource/src/cli/font_asset.dart';
import 'package:http/http.dart' as http;

Future<Uint8List> downloadFontFile(FontAssetVariant variant) async {
  final response = await http.get(
    Uri.https(
      fontsourceApiHost,
      '/fonts/${variant.id}@${variant.version ?? 'latest'}/${variant.subset}-${variant.weight}-${variant.style}.ttf',
    ),
  );

  return response.bodyBytes;
}
