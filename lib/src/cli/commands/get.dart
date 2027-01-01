import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:fontsource/src/api/download_font_files.dart';
import 'package:fontsource/src/cli/font_asset.dart';
import 'package:yaml/yaml.dart';
import 'package:yaml_edit/yaml_edit.dart';

class GetCommand extends Command {
  @override
  final name = 'get';
  @override
  final description = 'Get fonts';

  @override
  Future<void> run() async {
    final pubspecFile = File('pubspec.yaml');

    if (!pubspecFile.existsSync()) {
      usageException(
        'pubspec.yaml file not found. Expected to find project root in current working directory.',
      );
    }

    final yamlEditor = YamlEditor(pubspecFile.readAsStringSync());

    final pubspecFonts =
        (yamlEditor.parseAt([
                  'flutter',
                  'fonts',
                ], orElse: () => YamlScalar.wrap(null)).value
                as YamlList?)
            ?.map((font) => PubspecFont.fromYaml(font as YamlMap))
            .toList() ??
        [];

    final newVariants = <String, FontAssetVariant>{};

    for (final pubspecFont in pubspecFonts) {
      for (final pubspecFontAsset in pubspecFont.fonts) {
        if (newVariants.containsKey(pubspecFontAsset.asset)) continue;
        final variant = FontAssetVariant.fromPath(pubspecFontAsset.asset);
        if (variant != null) newVariants[pubspecFontAsset.asset] = variant;
      }
    }

    if (newVariants.isEmpty) {
      usageException(
        'no Fontsource fonts added yet; use the add command to get started.',
      );
    }

    final oldVariants = <String, FontAssetVariant>{};

    final fontsourceDir = Directory('.fontsource');
    if (fontsourceDir.existsSync()) {
      await for (final entity in fontsourceDir.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is File) {
          final path = entity.path;
          final variant = FontAssetVariant.fromPath(path);
          if (variant != null) {
            if (newVariants.containsKey(path)) {
              newVariants.remove(path);
            } else {
              oldVariants[path] = variant;
            }
          }
        }
      }
    }

    if (oldVariants.isEmpty && newVariants.isEmpty) {
      stdout.writeln('Nothing to do; all font variants already downloaded.');
    }

    if (newVariants.isNotEmpty) {
      stdout.writeln('Downloading ${newVariants.length} new variant(s)...');
      await downloadBatchFontFiles(newVariants.values.toList());
    }

    if (oldVariants.isNotEmpty) {
      stdout.writeln('Cleaning up ${oldVariants.length} old variant(s)...');

      final failedVariants = <(FontAssetVariant, Object)>[];

      for (final variant in oldVariants.values) {
        try {
          File(variant.toPath()).deleteSync();
        } catch (e) {
          failedVariants.add((variant, e));
        }
      }

      if (failedVariants.isNotEmpty) {
        stderr.writeln('\nCompleted with ${failedVariants.length} errors:\n');
        for (final failedVariant in failedVariants) {
          stderr.writeln('${failedVariant.$1}\n${failedVariant.$2}\n');
        }
      }
    }
  }
}
