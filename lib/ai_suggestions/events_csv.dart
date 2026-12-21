import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../events/event_model.dart';


class EventCSVExporter {
  static Future<void> exportEventsToCSV() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('events').get();

      final rows = <List<dynamic>>[];
      rows.add([
        'ID',
        'Title',
        'Description',
        'Short Description',
        'DateTime',
        'Location',
        'Category',
        'Image URL',
        'Charity ID',
        'Is Live',
        'Is Ended',
        'Max Participants',
        'Current Participants',
        'Donation Goal',
        'Current Donations',
        'Creator ID',
      ]);

      for (final doc in snapshot.docs) {
        final data = doc.data();
        rows.add([
          doc.id,
          data['title'] ?? '',
          data['description'] ?? '',
          data['shortDescription'] ?? '',
          (data['dateTime'] is Timestamp)
              ? (data['dateTime'] as Timestamp).toDate().toIso8601String()
              : '',
          data['location'] ?? '',
          data['category'] ?? '',
          data['imageUrl'] ?? '',
          data['charityId'] ?? '',
          data['isLive'] ?? false,
          data['isEnded'] ?? false,
          data['maxParticipants'] ?? 0,
          data['currentParticipants'] ?? 0,
          data['donationGoal'] ?? 0.0,
          data['currentDonations'] ?? 0.0,
          data['creatorId'] ?? '',
        ]);
      }

      final csv = const ListToCsvConverter().convert(rows);
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/events.csv');
      await file.writeAsString(csv);
      print('✅ CSV exported to ${file.path}');
    } catch (e) {
      print('❌ Failed to export CSV: $e');
    }
  }

  static Future<void> exportFromList(List<Event> events) async {
    final directory = await getApplicationDocumentsDirectory();
    final filePath = '${directory.path}/events.csv';
    final file = File(filePath);

    final csvBuffer = StringBuffer();
    csvBuffer.writeln(
      'ID,Title,Description,Short Description,DateTime,Location,Category,Image URL,Charity ID,Is Live,Is Ended,Max Participants,Current Participants,Donation Goal,Current Donations,Creator ID',
    );

    for (final event in events) {
      csvBuffer.writeln(
        [
          event.id,
          event.title,
          event.description,
          event.shortDescription,
          event.dateTime.toIso8601String(),
          event.location,
          event.category,
          event.imageUrl,
          event.charityId,
          event.isLive,
          event.isEnded,
          event.maxParticipants,
          event.currentParticipants,
          event.donationGoal,
          event.currentDonations,
          event.creatorId,
        ].map((e) => '"$e"').join(','),
      );
    }

    await file.writeAsString(csvBuffer.toString());
    print('✅ CSV re-exported from in-memory list: $filePath');
  }
}
