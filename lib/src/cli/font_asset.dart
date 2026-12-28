import 'package:fontsource/src/utils.dart';
import 'package:yaml/yaml.dart';
import 'package:yaml_edit/yaml_edit.dart';

class PubspecFont {
  new({required this.family, required this.fonts});

  new fromYaml(YamlMap yaml)
    : family = yaml['family']! as String,
      fonts = (yaml['fonts']! as YamlList)
          .map((asset) => PubspecFontAsset.fromYaml(asset as YamlMap))
          .toList();

  new fromJson(JsonMap json)
    : family = json['family']! as String,
      fonts = (json['fonts']! as List<dynamic>)
          .map((asset) => PubspecFontAsset.fromJson(asset as JsonMap))
          .toList();

  JsonMap toJson() => {
    'family': family,
    'fonts': fonts.map((asset) => asset.toJson()).toList(),
  };

  YamlMap toYaml() => YamlMap.wrap({
    'family': family,
    'fonts': YamlList.wrap(
      fonts.map((asset) => asset.toYaml()).toList(),
      style: CollectionStyle.BLOCK,
    ),
  }, style: CollectionStyle.BLOCK);

  @override
  String toString() => toJson().toString();

  String family;
  List<PubspecFontAsset> fonts;
}

class PubspecFontAsset {
  new({required this.asset, required this.style, required this.weight});

  new fromFontAssetVariant(FontAssetVariant variant)
    : asset = variant.toPath(),
      style = variant.style == 'normal' ? null : variant.style,
      weight = variant.weight;

  new fromYaml(YamlMap yaml)
    : asset = yaml['asset']! as String,
      style = yaml['style'] as String?,
      weight = yaml['weight'] as int?;

  new fromJson(JsonMap json)
    : asset = json['asset']! as String,
      style = json['style'] as String?,
      weight = json['weight'] as int?;

  JsonMap toJson() => {'asset': asset, 'style': style, 'weight': weight};

  YamlMap toYaml() => YamlMap.wrap({
    'asset': asset,
    if (style != null) 'style': style,
    if (weight != null) 'weight': weight,
  }, style: CollectionStyle.BLOCK);

  @override
  String toString() => toJson().toString();

  String asset;
  String? style;
  int? weight;
}

class FontAssetVariant {
  new({
    required this.id,
    required this.version,
    required this.subset,
    required this.weight,
    required this.style,
  });

  new fromYaml(YamlMap yaml)
    : id = yaml['id']! as String,
      version = yaml['version'] as String?,
      subset = yaml['subset']! as String,
      weight = yaml['weight']! as int,
      style = yaml['style']! as String;

  new fromJson(JsonMap json)
    : id = json['id']! as String,
      version = json['version'] as String?,
      subset = json['subset']! as String,
      weight = json['weight']! as int,
      style = json['style']! as String;

  JsonMap toJson() => {
    'id': id,
    'version': version,
    'subset': subset,
    'weight': weight,
    'style': style,
  };

  @override
  String toString() => toJson().toString();

  String id;
  String? version;
  String subset;
  int weight;
  String style;

  static FontAssetVariant? fromPath(String path) {
    final pathSegments = path.split('/');

    final pathSegmentFontsource = pathSegments.elementAtOrNull(0);
    if (pathSegmentFontsource != '.fontsource') return null;

    final pathSegmentType = pathSegments.elementAtOrNull(1);
    if (pathSegmentType != 'static') return null;

    final pathSegmentTag = pathSegments.elementAtOrNull(2);
    if (pathSegmentTag == null) return null;

    final pathSegmentTagSplit = pathSegmentTag.split('@');

    final fontId = pathSegmentTagSplit.first;
    if (fontId.isEmpty) return null;

    final fontVersion = pathSegmentTagSplit.elementAtOrNull(1);
    if (fontVersion != null && fontVersion.isEmpty) return null;

    final pathSegmentFile = pathSegments.elementAtOrNull(3);
    if (pathSegmentFile == null || pathSegmentFile.isEmpty) return null;

    final [...fileNameRest, fileExt] = pathSegmentFile.split('.');
    final fileNameRestStr = fileNameRest.join('.');

    if (fileExt != 'ttf') return null;

    final fileNameSplit = fileNameRestStr.split('-');
    print(fileNameSplit);
    if (fileNameSplit.length < 3) return null;

    // Some subsets contain hyphens in their ids
    final fontSubset = fileNameSplit
        .getRange(0, fileNameSplit.length - 2)
        .toList()
        .join('-');
    if (fontSubset.isEmpty) return null;

    final fontWeightStr = fileNameSplit[fileNameSplit.length - 2];
    if (fontWeightStr.isEmpty) return null;
    final fontWeight = int.tryParse(fontWeightStr);
    if (fontWeight == null) return null;

    final fontStyle = fileNameSplit[fileNameSplit.length - 1];
    if (fontStyle.isEmpty) return null;

    return FontAssetVariant(
      id: fontId,
      version: fontVersion,
      subset: fontSubset,
      weight: fontWeight,
      style: fontStyle,
    );
  }

  String toPath() {
    return [
      '.fontsource',
      'static',
      if (version != null) '$id@$version' else id,
      '$subset-$weight-$style.ttf',
    ].join('/');
  }

  bool isCongruent(FontAssetVariant other) =>
      id == other.id &&
      subset == other.subset &&
      weight == other.weight &&
      style == other.style;
}
