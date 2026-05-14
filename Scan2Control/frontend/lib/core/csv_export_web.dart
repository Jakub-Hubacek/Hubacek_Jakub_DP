import 'dart:convert';
import 'dart:js_interop';
import 'package:web/web.dart' as web;

Future<String?> saveCsv(String csv, String filename) async {
  final bytes = utf8.encode('\uFEFF$csv');
  final array = bytes.toJS;
  final blob = web.Blob([array].toJS, web.BlobPropertyBag(type: 'text/csv;charset=utf-8'));
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..setAttribute('download', filename)
    ..click();
  web.URL.revokeObjectURL(url);
  return null;
}
