import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';

Future<String?> saveCsv(String csv, String filename) async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/$filename');
  await file.writeAsBytes(utf8.encode('\uFEFF$csv'));
  return file.path;
}
