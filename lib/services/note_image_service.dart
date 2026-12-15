import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class NoteImageService {
  NoteImageService._();

  static final instance = NoteImageService._();

  final ImagePicker _picker = ImagePicker();

  Future<String?> pickImage() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('Bạn chưa đăng nhập');
    }

    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );

    if (image == null) return null;

    if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
      throw StateError('Phiên đăng nhập đã thay đổi');
    }

    final root = await getApplicationDocumentsDirectory();

    final directory = Directory(
      p.join(root.path, 'note_images', Uri.encodeComponent(user.uid)),
    );

    await directory.create(recursive: true);

    final extension = p.extension(image.path);

    final fileName = 'note_${DateTime.now().microsecondsSinceEpoch}$extension';

    final destination = p.join(directory.path, fileName);

    await File(image.path).copy(destination);

    return destination;
  }

  Future<void> deleteUnusedImage(
    String? imagePath, {
    required String uid,
    required Set<String> referencedPaths,
  }) async {
    if (imagePath == null || imagePath.isEmpty) return;

    if (uid.isEmpty) return;

    if (FirebaseAuth.instance.currentUser?.uid != uid) return;

    final root = await getApplicationDocumentsDirectory();

    final directory = p.normalize(
      p.join(root.path, 'note_images', Uri.encodeComponent(uid)),
    );

    final target = p.normalize(p.absolute(imagePath));

    if (!p.isWithin(directory, target)) return;

    final usedPaths = referencedPaths
        .map((path) => p.normalize(p.absolute(path)))
        .toSet();

    if (usedPaths.contains(target)) return;

    final type = await FileSystemEntity.type(target, followLinks: false);

    if (type != FileSystemEntityType.file) return;

    if (FirebaseAuth.instance.currentUser?.uid != uid) return;

    await File(target).delete();
  }
}
