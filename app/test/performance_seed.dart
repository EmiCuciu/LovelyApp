import 'dart:math';

import 'package:drift/drift.dart';
import 'package:image/image.dart' as img;
import 'package:lovely_app/data/local/database.dart';
import 'package:lovely_app/data/models.dart';

const seedEntryCount = 1500;
const seedPhotoCount = 4000;
const _seedDays = 3 * 365;
const _entriesPerCapsule = 50;
const _entriesPerMilestone = 75;
const _daysPerPerspective = 3;

final seedFirstDay = DateTime.utc(2024, 1, 1);

String _date(int offset) =>
    seedFirstDay.add(Duration(days: offset)).toIso8601String().substring(0, 10);

Uint8List _thumbnail() {
  final random = Random(1);
  final image = img.Image(width: 320, height: 240);
  for (final pixel in image) {
    final noise = random.nextInt(32);
    pixel.setRgb(pixel.x % 224 + noise, pixel.y % 224 + noise, 128 + noise);
  }
  return img.encodeJpg(image, quality: 75);
}

Future<void> seedYears(AppDatabase db) async {
  final thumb = _thumbnail();
  final stamp = seedFirstDay;
  await db.batch((batch) {
    batch.insert(
      db.profiles,
      ProfilesCompanion.insert(
        id: localProfileId,
        createdAt: stamp,
        updatedAt: stamp,
      ),
    );
    for (var day = 0; day < _seedDays; day++) {
      batch.insert(
        db.dayPages,
        DayPagesCompanion.insert(
          id: 'day-$day',
          createdAt: stamp,
          updatedAt: stamp,
          coupleId: localCoupleId,
          localDate: _date(day),
        ),
      );
      if (day % _daysPerPerspective != 0) continue;
      batch.insert(
        db.perspectives,
        PerspectivesCompanion.insert(
          id: 'perspective-$day',
          createdAt: stamp,
          updatedAt: stamp,
          dayId: 'day-$day',
          coupleId: localCoupleId,
          authorId: localProfileId,
          body: const Value('A quiet walk by the river and warm coffee.'),
        ),
      );
    }
    for (var i = 0; i < seedEntryCount; i++) {
      final day = i * _seedDays ~/ seedEntryCount;
      final created = stamp.add(Duration(days: day, seconds: i));
      final kind = i % _entriesPerMilestone == 0
          ? EntryKind.milestone
          : i % _entriesPerCapsule == 0
          ? EntryKind.capsule
          : EntryKind.note;
      batch.insert(
        db.memoryEntries,
        MemoryEntriesCompanion.insert(
          id: 'entry-$i',
          createdAt: created,
          updatedAt: created,
          dayId: 'day-$day',
          coupleId: localCoupleId,
          authorId: localProfileId,
          kind: kind,
          visibility: Visibility.shared,
          title: Value('Moment $i'),
          revealDate: Value(kind == EntryKind.capsule ? _date(day + 30) : null),
        ),
      );
      batch.insert(
        db.entryBodies,
        EntryBodiesCompanion.insert(
          entryId: 'entry-$i',
          body: Value('We took the long way home and talked, number $i.'),
          updatedAt: created,
        ),
      );
      if (kind == EntryKind.milestone) {
        batch.insert(
          db.milestones,
          MilestonesCompanion.insert(
            id: 'entry-$i',
            createdAt: created,
            updatedAt: created,
            coupleId: localCoupleId,
            title: 'Moment $i',
            localDate: _date(day),
          ),
        );
      }
    }
    for (var i = 0; i < seedPhotoCount; i++) {
      batch.insert(
        db.mediaAttachments,
        MediaAttachmentsCompanion.insert(
          id: 'photo-$i',
          createdAt: stamp,
          updatedAt: stamp,
          coupleId: localCoupleId,
          entryId: Value('entry-${i % seedEntryCount}'),
          position: Value(i ~/ seedEntryCount),
          checksum: Value('checksum-$i'),
          thumbPath: Value('thumb/$i.jpg'),
          storagePath: Value('display/$i.jpg'),
        ),
      );
      batch.insert(
        db.mediaBlobs,
        MediaBlobsCompanion.insert(
          mediaId: 'photo-$i',
          variant: MediaVariant.thumb.name,
          bytes: thumb,
          byteSize: thumb.length,
          lastUsedAt: stamp,
        ),
      );
    }
  });
}
