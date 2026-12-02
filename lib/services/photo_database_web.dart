import 'package:sembast_web/sembast_web.dart';

Future<Database> openPhotoDatabaseImpl() {
  return databaseFactoryWeb.openDatabase('koiflame_photo_cache');
}
