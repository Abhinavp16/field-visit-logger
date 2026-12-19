import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

Future<Uint8List> downloadFonts() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final url = Uri.parse(
      'https://api.fontshare.com/v2/fonts/download/cabinet-grotesk',
    );
    final response = await (await client.getUrl(url)).close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('Fontshare returned ${response.statusCode}', uri: url);
    }
    final data = BytesBuilder(copy: false);
    await response.forEach(data.add);
    return data.takeBytes();
  } finally {
    client.close(force: true);
  }
}

Future<void> main(List<String> args) async {
  if (args.isNotEmpty && (args.length != 2 || args.first != '--archive')) {
    stderr.writeln('Usage: dart run tool/fetch_fonts.dart [--archive PATH]');
    exitCode = 64;
    return;
  }

  final bytes = args.isEmpty
      ? await downloadFonts()
      : await File(args.last).readAsBytes();
  final zip = ZipDecoder().decodeBytes(bytes, verify: true);
  final files = <String, List<int>>{};
  for (final name in [
    for (final weight in ['Regular', 'Medium', 'Bold', 'Extrabold'])
      'CabinetGrotesk-$weight.otf',
    'FFL.txt',
  ]) {
    final entry = zip.files.firstWhere(
      (file) => file.isFile && file.name.split('/').last == name,
      orElse: () => throw FormatException('Missing $name in Fontshare ZIP'),
    );
    files[name] = entry.content as List<int>;
  }

  final folder = await Directory('assets/fonts').create(recursive: true);
  for (final file in files.entries) {
    await File('${folder.path}/${file.key}').writeAsBytes(file.value);
  }
}
