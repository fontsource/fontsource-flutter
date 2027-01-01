import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:fontsource/src/cli/font_asset.dart';
import 'package:yaml/yaml.dart';
import 'package:yaml_edit/yaml_edit.dart';

class RemoveCommand extends Command {
  new() {
    argParser
      ..addMultiOption(
        'subsets',
        help: 'The font subsets to remove (defaults to all)',
      )
      ..addMultiOption(
        'weights',
        help: 'The font weights to remove (defaults to all)',
      )
      ..addMultiOption(
        'styles',
        help: 'The font styles to remove (defaults to all)',
      );
  }

  @override
  final name = 'remove';
  @override
  final description = 'Remove fonts';
  @override
  String get invocation =>
      '${runner!.executableName} $name [arguments] <fonts...>';

  @override
  Future<void> run() async {
    final results = argResults!;

    final fonts = results.rest.toSet();

    if (fonts.isEmpty) {
      usageException('Must specify at least one font to be removed.');
    }

    final subsets = results.multiOption('subsets').toSet();
    final weights = results.multiOption('weights').map((weight) {
      final intWeight = int.tryParse(weight);
      if (intWeight == null) {
        usageException('Weights must be integer values');
      }
      return intWeight;
    }).toSet();
    final styles = results.multiOption('styles').toSet();

    final pubspecFile = File('pubspec.yaml');

    if (!pubspecFile.existsSync()) {
      usageException(
        'pubspec.yaml file not found. Expected to find project root in current working directory.',
      );
    }

    final yamlEditor = YamlEditor(pubspecFile.readAsStringSync());

    final newFamilyQueue = <PubspecFont>[];
    final modAssetQueue =
        <(PubspecFontAsset, {int familyIndex, int? assetIndex})>[];

    final pubspecFonts =
        (yamlEditor.parseAt([
                  'flutter',
                  'fonts',
                ], orElse: () => YamlScalar.wrap(null)).value
                as YamlList?)
            ?.map((font) => PubspecFont.fromYaml(font as YamlMap))
            .toList() ??
        [];

    var totalRemoveCount = 0;

    for (final font in fonts) {
      var fontRemoveCount = 0;

      for (var i = 0; i < pubspecFonts.length; i++) {
        final pubspecFont = pubspecFonts[i];

        final variants = <int, FontAssetVariant>{};

        for (var j = 0; j < pubspecFont.fonts.length; j++) {
          final pubspecFontAsset = pubspecFont.fonts[j];
          final variant = FontAssetVariant.fromPath(pubspecFontAsset.asset);
          if (variant != null &&
              variant.id == font &&
              (subsets.isEmpty || subsets.contains(variant.subset)) &&
              (weights.isEmpty || weights.contains(variant.weight)) &&
              (styles.isEmpty || styles.contains(variant.style))) {
            variants[j] = variant;
          }
        }

        if (variants.length == pubspecFont.fonts.length) {
          yamlEditor.remove(['flutter', 'fonts', i]);
          fontRemoveCount += pubspecFont.fonts.length;
        } else {
          for (final j in variants.keys.toList().reversed) {
            yamlEditor.remove(['flutter', 'fonts', i, 'fonts', j]);
            fontRemoveCount++;
          }
        }
      }

      if (fontRemoveCount == 0) {
        usageException('could not remove any variants for `$font`');
      }

      totalRemoveCount += fontRemoveCount;
    }

    pubspecFile.writeAsStringSync(yamlEditor.toString());

    stdout.writeln('Removed $totalRemoveCount variant(s)!');
  }
}
