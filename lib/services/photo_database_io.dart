import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';

Future<Database> openPhotoDatabaseImpl() async {
  final directory = await getApplicationSupportDirectory();
  final path =
      '${directory.path}${Platform.pathSeparator}koiflame_photo_cache.db';
  return databaseFactoryIo.openDatabase(path);
}
