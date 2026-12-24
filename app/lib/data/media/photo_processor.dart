import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../../core/app_error.dart';
import 'media_config.dart';

const _dateTimeOriginalTag = 0x9003;
const _dateTimeTag = 0x0132;
final _exifDate = RegExp(r'^(\d{4}):(\d{2}):(\d{2}) (\d{2}):(\d{2}):(\d{2})');

class ProcessedPhoto {
  const ProcessedPhoto({
    required this.display,
    required this.thumb,
    required this.width,
    required this.height,
    this.takenAt,
  });

  final Uint8List display;
  final Uint8List thumb;
  final int width;
  final int height;
  final DateTime? takenAt;
}

/// Turns a picked photo into the display and thumbnail JPEGs. Both are encoded
/// from raw pixels, so no metadata of the original (location included) survives.
class PhotoProcessor {
  const PhotoProcessor({this.config = const MediaConfig()});

  final MediaConfig config;

  Future<ProcessedPhoto> process(Uint8List source) async {
    try {
      var width = 0;
      var height = 0;
      final codec = await ui.instantiateImageCodecWithSize(
        await ui.ImmutableBuffer.fromUint8List(source),
        getTargetSize: (sourceWidth, sourceHeight) {
          width = sourceWidth;
          height = sourceHeight;
          final edge = config.displayEdge;
          if (sourceWidth <= edge && sourceHeight <= edge) {
            return const ui.TargetImageSize();
          }
          return sourceWidth >= sourceHeight
              ? ui.TargetImageSize(width: edge)
              : ui.TargetImageSize(height: edge);
        },
      );
      final image = (await codec.getNextFrame()).image;
      codec.dispose();
      final rgba = await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      final pixelWidth = image.width;
      final pixelHeight = image.height;
      image.dispose();
      final encoded = await compute(_encode, (
        rgba: rgba!.buffer.asUint8List(rgba.offsetInBytes, rgba.lengthInBytes),
        width: pixelWidth,
        height: pixelHeight,
        config: config,
      ));
      final rotated = (pixelWidth > pixelHeight) != (width > height);
      return ProcessedPhoto(
        display: encoded.display,
        thumb: encoded.thumb,
        width: rotated ? height : width,
        height: rotated ? width : height,
        takenAt: _takenAt(source),
      );
    } catch (error) {
      throw AppException(AppErrorCode.invalidData, cause: error);
    }
  }

  DateTime? _takenAt(Uint8List source) {
    try {
      final exif = img.decodeJpgExif(source);
      if (exif == null) return null;
      final raw =
          exif.exifIfd[_dateTimeOriginalTag]?.toString() ??
          exif.imageIfd[_dateTimeTag]?.toString();
      final match = raw == null ? null : _exifDate.firstMatch(raw);
      if (match == null) return null;
      final parts = [for (var i = 1; i <= 6; i++) int.parse(match.group(i)!)];
      if (parts[0] == 0) return null;
      return DateTime(
        parts[0],
        parts[1],
        parts[2],
        parts[3],
        parts[4],
        parts[5],
      ).toUtc();
    } catch (_) {
      return null;
    }
  }
}

({Uint8List display, Uint8List thumb}) _encode(
  ({Uint8List rgba, int width, int height, MediaConfig config}) input,
) {
  final config = input.config;
  final image = img.Image.fromBytes(
    width: input.width,
    height: input.height,
    bytes: Uint8List.fromList(input.rgba).buffer,
    numChannels: 4,
  );
  final landscape = input.width >= input.height;
  final small =
      input.width <= config.thumbEdge && input.height <= config.thumbEdge;
  final thumb = img.encodeJpg(
    small
        ? image
        : img.copyResize(
            image,
            width: landscape ? config.thumbEdge : null,
            height: landscape ? null : config.thumbEdge,
            interpolation: img.Interpolation.average,
          ),
    quality: config.thumbQuality,
  );
  var quality = config.displayQuality;
  var display = img.encodeJpg(image, quality: quality);
  while (display.length + thumb.length >= config.derivativeBudget &&
      quality > config.minQuality) {
    quality -= 8;
    display = img.encodeJpg(image, quality: quality);
  }
  return (display: display, thumb: thumb);
}
