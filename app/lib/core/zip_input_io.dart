import 'package:archive/archive_io.dart';
import 'package:file_selector/file_selector.dart';

Future<InputStream> openZipInput(XFile file) async =>
    InputFileStream(file.path);
