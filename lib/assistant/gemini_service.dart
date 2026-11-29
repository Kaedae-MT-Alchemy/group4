import 'dart:convert';

import 'package:http/http.dart' as http;

import '../content/site_content.dart';

/// One message sent to Gemini.
class ChatTurn {
  final bool fromUser;
  final String text;
  const ChatTurn(this.fromUser, this.text);
}

/// Calls Google's Gemini API directly from the browser.
///
/// IMPORTANT: a key used in a web app can be read by anyone who opens the
/// browser's developer tools. Protect it in Google AI Studio / Google Cloud
/// by restricting it to your website address (HTTP referrers) and to the
/// "Generative Language API" only. Never use a key that has billing attached.
///
/// If there is no key, or Gemini fails for any reason, [ask] returns null and
/// the assistant falls back to its built-in FAQ answers.
class GeminiService {
  GeminiService._();

  // Supplied at build time:  --dart-define=GEMINI_API_KEY=...
  static const String _key = String.fromEnvironment('GEMINI_API_KEY');
  static const String _model =
      String.fromEnvironment('GEMINI_MODEL', defaultValue: 'gemini-3.5-flash');

  // Tried in order if the first model is busy or unavailable.
  static const List<String> _backups = [
    'gemini-3.5-flash-lite',
    'gemini-2.5-flash',
  ];

  static bool get enabled => _key.isNotEmpty;

  static String get _systemPrompt => '''
You are "MT Alchemy Assistant", the help chat on the MT Alchemy website.
MT Alchemy is a people-development consultancy (founder: $founderName,
$founderTitle) that has impacted $participantsImpacted participants.

What the website offers:
- Services: ${serviceCategories.map((s) => s.title).join('; ')}.
- Upskilling: online courses with lessons, an assessment and a certificate
  (PDF with QR code that anyone can verify). Free courses start immediately;
  paid courses are paid by card (demo payment) and an administrator confirms
  the payment before the course unlocks.
- Store: digital products (downloadable after payment is confirmed) and
  physical products (shipped; flat shipping fee shown at checkout).
- Employers: register as Employer, add employees (one by one or by importing
  a list), buy course seats, assign courses with deadlines, track progress and
  download reports. Team members register as Individuals using the same email.
- Corporate enquiries and quotes: through the Organizations, Services and
  Corporate Programmes pages, or the Contact page.
- Free EQ check-in quiz, Insights (articles), Impact Stories.
- Public sign-up creates only Individual or Employer accounts. Trainer and
  Admin accounts are created by MT Alchemy.
- Demo payment test card: 4242 4242 4242 4242, any future date, any CVC.

Rules:
- Answer in the same language as the user, in 1 to 4 short sentences.
- Only state facts listed above. NEVER invent prices, discounts, phone
  numbers, addresses, dates or company claims. If you do not know, say so
  and suggest the Contact page.
- Stay on topic (MT Alchemy, its courses, store, accounts). Politely decline
  anything else.
- You are an AI assistant, not a human. Do not give medical, legal or
  financial advice.
''';

  /// Returns Gemini's answer, or null if it could not be reached.
  static Future<String?> ask(List<ChatTurn> history, String question) async {
    if (!enabled) return null;

    // Keep the request small: the last 8 turns only.
    var recent =
        history.length > 8 ? history.sublist(history.length - 8) : history;
    // Gemini wants the conversation to start with the user's turn.
    while (recent.isNotEmpty && !recent.first.fromUser) {
      recent = recent.sublist(1);
    }
    final contents = <Map<String, dynamic>>[
      for (final t in recent)
        {
          'role': t.fromUser ? 'user' : 'model',
          'parts': [
            {'text': t.text}
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': question}
        ],
      },
    ];

    final body = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': _systemPrompt}
        ],
      },
      'contents': contents,
      'generationConfig': {'temperature': 0.4, 'maxOutputTokens': 400},
    });

    for (final model in [_model, ..._backups]) {
      try {
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/'
          '$model:generateContent',
        );
        final res = await http
            .post(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': _key,
              },
              body: body,
            )
            .timeout(const Duration(seconds: 20));
        if (res.statusCode != 200) continue; // busy / wrong model: try next
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final candidates = data['candidates'] as List?;
        if (candidates == null || candidates.isEmpty) continue;
        final parts = (candidates.first as Map)['content']?['parts'] as List?;
        final text = parts == null
            ? ''
            : parts.map((p) => (p as Map)['text'] ?? '').join().trim();
        if (text.isNotEmpty) return text;
      } catch (_) {
        // network error or timeout: try the next model
      }
    }
    return null;
  }
}
