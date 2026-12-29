import 'package:archive/archive.dart';
import 'package:file_selector/file_selector.dart';

Future<InputStream> openZipInput(XFile file) async =>
    InputMemoryStream(await file.readAsBytes());
