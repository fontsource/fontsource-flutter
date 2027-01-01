import 'package:args/command_runner.dart';
import 'package:fontsource/src/cli/commands/add.dart';
import 'package:fontsource/src/cli/commands/get.dart';
import 'package:fontsource/src/cli/commands/remove.dart';

void main(List<String> arguments) {
  final runner =
      CommandRunner(
          'fontsource',
          'Easily add fontsource fonts to your Flutter application.',
        )
        ..addCommand(AddCommand())
        ..addCommand(GetCommand())
        ..addCommand(RemoveCommand())
        ..run(arguments);
}
