import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

Future<String> persistServerAvatar(String serverId, XFile file) async {
  final root = await getApplicationDocumentsDirectory();
  final dir = Directory('${root.path}/avatars');
  await dir.create(recursive: true);
  final dot = file.path.lastIndexOf('.');
  final extension = dot >= 0 ? file.path.substring(dot) : '.jpg';
  final destination = File('${dir.path}/$serverId$extension');
  await File(file.path).copy(destination.path);
  return destination.path;
}
