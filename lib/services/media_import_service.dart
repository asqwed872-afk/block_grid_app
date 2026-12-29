import 'dart:io';
import 'dart:math' show max, min;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show compute, visibleForTesting;
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum MediaImportError { tooLarge, unsupportedFormat, invalidFile, writeFailed }

class MediaImportException implements Exception {
  final MediaImportError error;
  const MediaImportException(this.error);
}

class MediaImportService {
  static const maxAudioBytes = 5 * 1024 * 1024;
  static const maxImageBytes = 10 * 1024 * 1024;
  static const maxBackgroundDimension = 1600;
  static const maxBackgroundPixels = 40 * 1000 * 1000;

  static const List<String> audioExtensions = ['mp3', 'wav', 'ogg', 'm4a'];
  static const List<String> imageExtensions = ['jpg', 'jpeg', 'png', 'webp'];

  const MediaImportService();

  static bool hasValidAudioHeader(Uint8List bytes, String extension) {
    final ext = extension.toLowerCase();
    if (bytes.isEmpty) return false;
    switch (ext) {
      case 'wav':
        return bytes.length >= 12 &&
            String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
            String.fromCharCodes(bytes.sublist(8, 12)) == 'WAVE';
      case 'ogg':
        return bytes.length >= 4 &&
            String.fromCharCodes(bytes.sublist(0, 4)) == 'OggS';
      case 'm4a':
        return bytes.length >= 12 &&
            String.fromCharCodes(bytes.sublist(4, 8)) == 'ftyp';
      case 'mp3':
        if (bytes.length >= 3 &&
            String.fromCharCodes(bytes.sublist(0, 3)) == 'ID3') {
          return true;
        }
        return bytes.length >= 2 &&
            bytes[0] == 0xFF &&
            (bytes[1] & 0xE0) == 0xE0;
      default:
        return false;
    }
  }

  static int _shortSide(int width, int height) => max(
    1,
    (min(width, height) * maxBackgroundDimension / max(width, height)).round(),
  );

  static Uint8List prepareBackgroundBytes(Uint8List bytes) {
    if (bytes.isEmpty || bytes.length > maxImageBytes) {
      throw MediaImportException(
        bytes.length > maxImageBytes
            ? MediaImportError.tooLarge
            : MediaImportError.invalidFile,
      );
    }
    img.Image? decoded;
    int? jpegShortSide;
    try {
      // The file picker filters names. Only probe the formats offered in the UI.
      final decoder = <img.Decoder>[
        img.JpegDecoder(),
        img.PngDecoder(),
        img.WebPDecoder(),
      ].where((candidate) => candidate.isValidFile(bytes)).firstOrNull;
      if (decoder == null) {
        throw const MediaImportException(MediaImportError.invalidFile);
      }
      final info = decoder.startDecode(bytes);
      if (info == null || info.width <= 0 || info.height <= 0) {
        throw const MediaImportException(MediaImportError.invalidFile);
      }
      if (info.width * info.height > maxBackgroundPixels) {
        throw const MediaImportException(MediaImportError.tooLarge);
      }
      // Check the original pixel budget before downsampling.
      final longest = max(info.width, info.height);
      if (decoder is img.JpegDecoder && longest >= 2 * maxBackgroundDimension) {
        final scale = const [
          8,
          4,
          2,
        ].firstWhere((factor) => longest >= factor * maxBackgroundDimension);
        // The decoder rounds both edges up. Keep the original aspect ratio
        // when fitting odd-sized photos to the final resolution.
        jpegShortSide = _shortSide(info.width, info.height);
        decoded = img.JpegDecoder(
          scale: scale,
          maxPixels: maxBackgroundPixels,
        ).decode(bytes);
      } else {
        decoded = decoder.decodeFrame(0);
      }
    } on MediaImportException {
      rethrow;
    } catch (_) {
      decoded = null;
    }
    if (decoded == null || decoded.width <= 0 || decoded.height <= 0) {
      throw const MediaImportException(MediaImportError.invalidFile);
    }
    try {
      var output = decoded;
      final orientation = decoded.exif.imageIfd.orientation ?? 1;
      final rotated = orientation >= 5 && orientation <= 8;
      final width = rotated ? decoded.height : decoded.width;
      final height = rotated ? decoded.width : decoded.height;
      final longest = width > height ? width : height;
      if (longest > maxBackgroundDimension) {
        final shortest = jpegShortSide ?? _shortSide(width, height);
        // copyResize applies any outstanding EXIF rotation itself.
        output = img.copyResize(
          decoded,
          width: width >= height ? maxBackgroundDimension : shortest,
          height: width >= height ? shortest : maxBackgroundDimension,
          interpolation: img.Interpolation.average,
        );
      } else if (orientation != 1) {
        output = img.bakeOrientation(decoded);
      }
      // The game needs only the picture, not location or camera metadata.
      output.exif = img.ExifData();
      // The background copy is JPEG. Flatten transparency onto the dark
      // game surface instead of the JPEG encoder's default white.
      output.backgroundColor = img.ColorRgb8(0x17, 0x23, 0x2B);
      return img.encodeJpg(output, quality: 82);
    } catch (_) {
      throw const MediaImportException(MediaImportError.invalidFile);
    }
  }

  Future<Directory> _ownedDirectory(String name) async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      return await Directory('${docs.path}${Platform.pathSeparator}$name')
          .create(recursive: true);
    } on Exception {
      throw const MediaImportException(MediaImportError.writeFailed);
    }
  }

  @visibleForTesting
  static Future<String> writeNewCopy(File target, Uint8List bytes) async {
    var created = false;
    try {
      // Even if a generated name collides, never overwrite a previous import.
      await target.create(exclusive: true);
      created = true;
      await target.writeAsBytes(bytes, flush: true);
      return target.path;
    } on FileSystemException {
      if (created) {
        try {
          await target.delete();
        } on FileSystemException {
          // Keep the original write failure if cleanup is also unavailable.
        }
      }
      throw const MediaImportException(MediaImportError.writeFailed);
    }
  }

  Future<String?> pickAndImportSound(String actionKey) async {
    if (!const {'place', 'clear', 'lose'}.contains(actionKey)) {
      throw ArgumentError.value(actionKey, 'actionKey');
    }
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: audioExtensions,
    );
    if (picked == null) return null;
    final sourcePath = picked.path;
    if (sourcePath == null) {
      throw const MediaImportException(MediaImportError.invalidFile);
    }
    final source = File(sourcePath);
    final size = await source.length();
    if (size > maxAudioBytes) {
      throw const MediaImportException(MediaImportError.tooLarge);
    }
    if (size == 0) {
      throw const MediaImportException(MediaImportError.invalidFile);
    }
    final ext = (picked.extension ?? sourcePath.split('.').last).toLowerCase();
    if (!audioExtensions.contains(ext)) {
      throw const MediaImportException(MediaImportError.unsupportedFormat);
    }
    final bytes = await source.readAsBytes();
    if (!hasValidAudioHeader(bytes, ext)) {
      throw const MediaImportException(MediaImportError.unsupportedFormat);
    }
    final dir = await _ownedDirectory('custom_sounds');
    final target = File(
      '${dir.path}${Platform.pathSeparator}'
      '${actionKey}_${DateTime.now().microsecondsSinceEpoch}.$ext',
    );
    return writeNewCopy(target, bytes);
  }

  Future<String?> pickAndImportBackground() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: imageExtensions,
    );
    if (picked == null) return null;
    final sourcePath = picked.path;
    if (sourcePath == null) {
      throw const MediaImportException(MediaImportError.invalidFile);
    }
    final source = File(sourcePath);
    final size = await source.length();
    if (size > maxImageBytes) {
      throw const MediaImportException(MediaImportError.tooLarge);
    }
    final ext = (picked.extension ?? sourcePath.split('.').last).toLowerCase();
    if (!imageExtensions.contains(ext)) {
      throw const MediaImportException(MediaImportError.unsupportedFormat);
    }
    final bytes = await source.readAsBytes();
    final jpg = await prepareBackground(bytes);
    final dir = await _ownedDirectory('backgrounds');
    final target = File(
      '${dir.path}${Platform.pathSeparator}'
      'background_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    return writeNewCopy(target, jpg);
  }

  // Decoding and resizing phone photos must not block Flutter's UI isolate.
  static Future<Uint8List> prepareBackground(Uint8List bytes) => compute(
    prepareBackgroundBytes,
    bytes,
    debugLabel: 'Prepare game background',
  );

  @visibleForTesting
  static bool isImportedCopy(File file, Directory docs) {
    final segments = file.absolute.uri.pathSegments;
    if (segments.length < 2 ||
        file.absolute.parent.parent.path != docs.absolute.path) {
      return false;
    }
    final folder = segments[segments.length - 2];
    final name = segments.last;
    return switch (folder) {
      'backgrounds' => RegExp(r'^background_[0-9]+\.jpg$').hasMatch(name),
      'custom_sounds' => RegExp(
        r'^(place|clear|lose)_[0-9]+\.(mp3|wav|ogg|m4a)$',
      ).hasMatch(name),
      _ => false,
    };
  }

  Future<void> deleteOwnedCopy(String path) async {
    if (path.isEmpty) return;
    try {
      final docs = await getApplicationDocumentsDirectory();
      final file = File(path);
      if (!isImportedCopy(file, docs)) return;
      if (await FileSystemEntity.type(file.parent.path, followLinks: false) !=
          FileSystemEntityType.directory) {
        return;
      }
      if (await FileSystemEntity.type(path, followLinks: false) ==
          FileSystemEntityType.file) {
        await file.delete();
      }
    } catch (_) {
      // Best effort cleanup only.
    }
  }
}
