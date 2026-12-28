import 'dart:convert';

import 'package:fontsource/src/api/constants.dart';
import 'package:fontsource/src/cli/font_asset.dart';
import 'package:fontsource/src/utils.dart';
import 'package:http/http.dart' as http;

class FontMetadata {
  new({
    required this.id,
    required this.family,
    required this.subsets,
    required this.weights,
    required this.styles,
    required this.defSubset,
    required this.variable,
    required this.npmVersion,
  });

  new fromJson(JsonMap json)
    : id = json['id']! as String,
      family = json['family']! as String,
      subsets = (json['subsets']! as List<dynamic>).cast<String>().toSet(),
      weights = (json['weights']! as List<dynamic>).cast<int>().toSet(),
      styles = (json['styles']! as List<dynamic>).cast<String>().toSet(),
      defSubset = json['defSubset']! as String,
      variable = json['variable']! as bool,
      npmVersion = json['npmVersion'] as String?;

  JsonMap toJson() => {
    'id': id,
    'family': family,
    'subsets': subsets.toList(),
    'weights': weights.toList(),
    'styles': styles.toList(),
    'defSubset': defSubset,
    'variable': variable,
    'npmVersion': npmVersion,
  };

  @override
  String toString() => toJson().toString();

  String id;
  String family;
  Set<String> subsets;
  Set<int> weights;
  Set<String> styles;
  String defSubset;
  bool variable;
  String? npmVersion;

  List<FontAssetVariant> makeVariants({
    required Set<String> subsets,
    required Set<int> weights,
    required Set<String> styles,
    required bool pinVersion,
  }) {
    final subsetsFinal = subsets.isEmpty
        ? this.subsets
        : this.subsets.intersection(subsets);
    final weightsFinal = weights.isEmpty
        ? this.weights
        : this.weights.intersection(weights);
    final stylesFinal = styles.isEmpty
        ? this.styles
        : this.styles.intersection(styles);

    final result = <FontAssetVariant>[];

    for (final subset in subsetsFinal) {
      for (final weight in weightsFinal) {
        for (final style in stylesFinal) {
          result.add(
            FontAssetVariant(
              id: id,
              version: pinVersion ? npmVersion : null,
              subset: subset,
              weight: weight,
              style: style,
            ),
          );
        }
      }
    }

    return result;
  }
}

Future<FontMetadata?> getFontMetadata(String id) async {
  final url = Uri.https(fontsourceApiHost, '/v1/fonts/$id');

  final response = await http.get(url);

  if (response.statusCode == 404) {
    return null;
  } else if (response.statusCode >= 400) {
    var message = 'Request failed with status ${response.statusCode}';

    if (response.reasonPhrase != null) {
      message = '$message: ${response.reasonPhrase}';
    }

    throw http.ClientException(message, url);
  }

  final json = jsonDecode(response.body) as JsonMap;

  return FontMetadata.fromJson(json);
}
