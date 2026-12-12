/// Service for storing drink photographs in the app's own storage.
///
/// Photos picked with the system image picker live in a temporary location
/// that the operating system may clear. This service copies a chosen photo
/// into the application documents directory so the database path stays valid.
library;

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Copies and removes drink photographs on the local file system.
class PhotoService {
  /// Sub-directory (inside the app documents directory) that holds photos.
  static const String photoDirectoryName = 'drink_photos';

  /// Returns the directory used for stored photos, creating it when needed.
  Future<Directory> _photoDirectory() async {
    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory(p.join(documents.path, photoDirectoryName));
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  /// Copies [source] into permanent app storage and returns the new path.
  ///
  /// A unique file name is generated so two photos never overwrite each other.
  Future<String> savePhoto(File source) async {
    final directory = await _photoDirectory();
    final extension = p.extension(source.path).isEmpty
        ? '.jpg'
        : p.extension(source.path);
    final fileName = '${const Uuid().v4()}$extension';
    final destination = File(p.join(directory.path, fileName));
    await source.copy(destination.path);
    return destination.path;
  }

  /// Deletes a stored photo, but only if it lives in the app's photo directory.
  ///
  /// The safety check prevents accidentally deleting a file the user chose
  /// elsewhere on their device.
  Future<void> deletePhoto(String? path) async {
    if (path == null) {
      return;
    }
    final directory = await _photoDirectory();
    final normalisedPath = p.normalize(path);
    if (!p.isWithin(p.normalize(directory.path), normalisedPath)) {
      return;
    }
    final file = File(normalisedPath);
    if (await file.exists()) {
      await file.delete();
    }
  }
}
