import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:fontsource/src/api/get_font_metadata.dart';
import 'package:fontsource/src/cli/font_asset.dart';
import 'package:yaml/yaml.dart';
import 'package:yaml_edit/yaml_edit.dart';

void main(List<String> arguments) {
  final runner =
      CommandRunner(
          'fontsource',
          'Easily add fontsource fonts to your Flutter application.',
        )
        ..addCommand(AddCommand())
        ..run(arguments);
}

class AddCommand extends Command {
  new() {
    argParser
      ..addMultiOption(
        'subsets',
        help: 'The font subsets to add (defaults to all)',
      )
      ..addMultiOption(
        'weights',
        help: 'The font weights to add (defaults to all)',
      )
      ..addMultiOption(
        'styles',
        help: 'The font styles to add (defaults to all)',
      )
      ..addFlag('pin', abbr: 'p', help: 'Pin font versions');
  }

  @override
  final name = 'add';
  @override
  final description = 'Add font';
  @override
  String get invocation =>
      '${runner!.executableName} $name [arguments] <fonts...>';

  @override
  Future<void> run() async {
    final results = argResults!;

    final fonts = results.rest.toSet();

    if (fonts.isEmpty) {
      usageException('Must specify at least one font to be added.');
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
    final pin = results.flag('pin');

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

    for (final font in fonts) {
      final fontMetadata = await getFontMetadata(font);
      if (fontMetadata == null) usageException('font `$font` does not exist');

      final newVariants = fontMetadata.makeVariants(
        subsets: subsets,
        weights: weights,
        styles: styles,
        pinVersion: pin,
      );
      if (newVariants.isEmpty) {
        usageException(
          'no variant exists for `$font` under the given arguments; consider'
          ' using the following options that are available for `$font`:\n'
          '\tsubsets: ${fontMetadata.subsets}\n'
          '\tweights: ${fontMetadata.weights}\n'
          '\tstyles: ${fontMetadata.styles}',
        );
      }

      int? existingFamilyIndex;
      final existingVariants = <int, FontAssetVariant>{};

      for (var i = 0; i < pubspecFonts.length; i++) {
        final pubspecFont = pubspecFonts[i];
        if (fontMetadata.family == pubspecFont.family) {
          existingFamilyIndex = i;
          for (var j = 0; j < pubspecFont.fonts.length; j++) {
            final pubspecFontAsset = pubspecFont.fonts[j];
            final variant = FontAssetVariant.fromPath(pubspecFontAsset.asset);
            if (variant != null) existingVariants[j] = variant;
          }
          break;
        }
      }

      if (existingFamilyIndex != null) {
        for (final i in existingVariants.keys) {
          final existingVariant = existingVariants[i]!;

          for (final newVariant in newVariants.toList()) {
            if (existingVariant.isCongruent(newVariant)) {
              newVariants.remove(newVariant);
              modAssetQueue.add((
                PubspecFontAsset.fromFontAssetVariant(newVariant),
                familyIndex: existingFamilyIndex,
                assetIndex: i,
              ));
            }
          }
        }
        for (final newVariant in newVariants) {
          modAssetQueue.add((
            PubspecFontAsset.fromFontAssetVariant(newVariant),
            familyIndex: existingFamilyIndex,
            assetIndex: null,
          ));
        }
      } else {
        newFamilyQueue.add(
          PubspecFont(
            family: fontMetadata.family,
            fonts: newVariants
                .map(PubspecFontAsset.fromFontAssetVariant)
                .toList(),
          ),
        );
      }
    }

    if (pubspecFonts.isEmpty) {
      assert(
        modAssetQueue.isEmpty,
        'mod queue should be empty, as there are no existing fonts to modify',
      );

      final yamlFonts = YamlList.wrap(
        newFamilyQueue.map((q) => q.toYaml()).toList(),
        style: CollectionStyle.BLOCK,
      );

      if (yamlEditor.parseAt([
            'flutter',
          ], orElse: () => YamlScalar.wrap(null)).value ==
          null) {
        yamlEditor.update([
          'flutter',
        ], YamlMap.wrap({'fonts': yamlFonts}, style: CollectionStyle.BLOCK));
      } else {
        yamlEditor.update(['flutter', 'fonts'], yamlFonts);
      }
    } else {
      for (final q in modAssetQueue) {
        if (q.assetIndex != null) {
          yamlEditor.update([
            'flutter',
            'fonts',
            q.familyIndex,
            'fonts',
            q.assetIndex,
          ], q.$1.toYaml());
        } else {
          yamlEditor.appendToList([
            'flutter',
            'fonts',
            q.familyIndex,
            'fonts',
          ], q.$1.toYaml());
        }
      }
      for (final q in newFamilyQueue) {
        yamlEditor.appendToList(['flutter', 'fonts'], q.toYaml());
      }
    }

    pubspecFile.writeAsStringSync(yamlEditor.toString());
  }
}
