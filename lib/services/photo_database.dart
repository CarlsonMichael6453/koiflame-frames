import 'package:sembast/sembast.dart';

import 'photo_database_stub.dart'
    if (dart.library.io) 'photo_database_io.dart'
    if (dart.library.html) 'photo_database_web.dart';

Future<Database> openPhotoDatabase() => openPhotoDatabaseImpl();
