import 'package:cloud_firestore/cloud_firestore.dart';
import '../events/event_model.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:collection/collection.dart';

class AIRecommendationService {
  static Future<List<Map<String, dynamic>>> getSuggestedEvents(
    String userId,
  ) async {
    final firestore = FirebaseFirestore.instance;

    try {
      // 1. Fetch user data
      final userDoc = await firestore.collection('users').doc(userId).get();
      final userData = userDoc.data();
      if (userData == null) throw Exception("User not found");

      final List<String> interests = List<String>.from(
        userData['interests'] ?? [],
      );
      final String? description = userData['description'];
      final List<String> historyIds = List<String>.from(
        userData['history'] ?? [],
      );

      // 2. Load registered events
      final registrationDocs =
          await firestore
              .collection('registrations')
              .where('userId', isEqualTo: userId)
              .get();

      final registeredIds =
          registrationDocs.docs.map((doc) => doc['eventId'] as String).toSet();

      // 3. Load history events
      List<Event> historyEvents = [];
      if (historyIds.isNotEmpty) {
        final historySnap =
            await firestore
                .collection('events')
                .where(FieldPath.documentId, whereIn: historyIds)
                .get();
        historyEvents =
            historySnap.docs.map((d) => Event.fromFirestore(d)).toList();
      }

      // 4. Load upcoming events not registered to
      final eventsSnap = await firestore.collection('events').get();
      final futureEvents =
          eventsSnap.docs
              .map((d) => Event.fromFirestore(d))
              .where((e) => !e.isEnded && !registeredIds.contains(e.id))
              .toList();

      if (futureEvents.isEmpty) {
        print("⚠️ No eligible future events.");
        return [];
      }

      // 5. Build prompt
      final historyText = historyEvents
          .map(
            (e) => '''
ID: ${e.id}
Title: ${e.title}
Short Description: ${e.shortDescription}
Category: ${e.category}
''',
          )
          .join('\n');

      final futureText = futureEvents
          .map(
            (e) => '''
ID: ${e.id}
Title: ${e.title}
Short Description: ${e.shortDescription}
Category: ${e.category}
''',
          )
          .join('\n');

      final prompt = '''
You are a smart assistant helping recommend upcoming charity events.

User interests: ${interests.join(', ')}
User description: ${description ?? "None"}

User history (attended past events):
$historyText

Upcoming events (user is NOT registered to these):
$futureText

From the upcoming events, suggest up to 3 that are a good match for the user's interests and history.

If fewer than 3 are a strong match, return as many as possible (at least 1 if available). Even partially relevant matches are acceptable.


IMPORTANT:
- Return ONLY a valid JSON array
- DO NOT include explanations, markdown, or backticks
- The response MUST start with [ and end with ]

Example format:
[
  {"id": "abc123", "title": "Art & Healing", "reason": "Matches your interest in meditation"},
  {"id": "def456", "title": "Comic Creation", "reason": "You like storytelling and comics"}
]
''';

      // 6. Call Gemini
      final url = Uri.parse(
        "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=YOUR_API_KEY_HERE",
      );

      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "contents": [
            {
              "parts": [
                {"text": prompt},
              ],
            },
          ],
        }),
      );

      if (response.statusCode != 200) {
        throw Exception("Gemini API failed: ${response.body}");
      }

      final data = jsonDecode(response.body);
      final rawText = data['candidates'][0]['content']['parts'][0]['text'];
      print("🔎 Gemini raw response:\n$rawText");

      final cleanedText =
          rawText
              .replaceAll(RegExp(r'```json'), '')
              .replaceAll(RegExp(r'```'), '')
              .trim();

      List suggestions = [];

      try {
        final parsed = jsonDecode(cleanedText);
        if (parsed is List) {
          suggestions = parsed;
        } else {
          print("⚠️ AI response wasn't a list. Ignored.");
          return [];
        }
      } catch (e) {
        print("❌ JSON parsing error: $e");
        print("📝 Gemini returned:\n$cleanedText");
        return [];
      }

      final List<Map<String, dynamic>> results = [];

      for (var suggestion in suggestions) {
        final String id = suggestion['id'];
        final String reason = suggestion['reason'] ?? '';
        final matchingEvent = futureEvents.firstWhereOrNull((e) => e.id == id);

        if (matchingEvent != null) {
          results.add({'event': matchingEvent, 'reason': reason});
        }
      }

      return results;
    } catch (e) {
      print("❌ AI suggestion error: $e");
      return [];
    }
  }
}
