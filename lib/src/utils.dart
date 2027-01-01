import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:http/http.dart' as http;

String cwdJoin(String path) {
  return p.join(Directory.current.path, path);
}

void mkParentDir(String filePath) =>
    Directory(p.dirname(filePath)).createSync(recursive: true);

void clearDirectory(String path) {
  final dir = Directory(path);
  if (dir.existsSync()) dir.deleteSync(recursive: true);
  dir.createSync(recursive: true);
}

typedef JsonMap = Map<String, Object?>;

/// Throws an error if [response] is not successful.
void checkResponseSuccess(Uri url, http.Response response) {
  if (response.statusCode < 400) return;

  var message = 'Request failed with status ${response.statusCode}';

  if (response.reasonPhrase != null) {
    message = '$message: ${response.reasonPhrase}';
  }

  throw http.ClientException(message, url);
}
