import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/services/voice_service.dart';

import '../helpers/question_harness.dart';

/// Replaces the speech plugins: [nextHeard] is what the player "says".
class FakeVoiceService extends VoiceService {
  String? nextHeard;
  bool available = true;
  final spoken = <String>[];

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stopSpeaking() async {}

  @override
  Future<void> stopListening() async {}

  @override
  Future<String?> listenOnce({
    Duration listenFor = const Duration(seconds: 8),
  }) async {
    if (!available) throw const VoiceUnavailable();
    return nextHeard;
  }
}

void main() {
  late FakeVoiceService voice;
  final original = VoiceService.instance;

  setUp(() {
    voice = FakeVoiceService();
    VoiceService.instance = voice;
  });

  tearDown(() => VoiceService.instance = original);

  Future<void> say(WidgetTester tester, String words) async {
    voice.nextHeard = words;
    await tester.tap(find.byTooltip('Answer by voice'));
    await tester.pump();
  }

  testWidgets('answers by saying the letter', (tester) async {
    await pumpQuestionScreen(tester);

    await say(tester, 'option B');

    expect(find.text('Correct! · Correct answer: Jupiter'), findsOneWidget);
    await closeScreen(tester);
  });

  testWidgets('answers by saying the answer text', (tester) async {
    await pumpQuestionScreen(tester);

    await say(tester, 'I think it is Mars');

    expect(find.text('Incorrect · Correct answer: Jupiter'), findsOneWidget);
    await closeScreen(tester);
  });

  testWidgets('voice commands use lifelines and move on', (tester) async {
    await pumpQuestionScreen(tester);

    await say(tester, 'fifty fifty');
    expect(find.text('B. Jupiter'), findsOneWidget);
    expect(find.text('Score 0'), findsOneWidget);

    await say(tester, 'skip');
    expect(find.text('Skipped · Correct answer: Jupiter'), findsOneWidget);

    await say(tester, 'next question');
    expect(find.text('Question 2 of 5'), findsOneWidget);
    await closeScreen(tester);
  });

  testWidgets('reads the question and options aloud', (tester) async {
    await pumpQuestionScreen(tester);

    await tester.tap(find.byTooltip('Read aloud'));
    await tester.pump();

    expect(
      voice.spoken.last,
      'Question 1. Which planet is the largest in our solar system? '
      'Option A: Mars. Option B: Jupiter. Option C: Venus. Option D: Earth.',
    );

    // With reading on, the next question is read by itself.
    await tester.tap(find.text('B. Jupiter'));
    await tester.pump();
    await tester.ensureVisible(find.text('Next question'));
    await tester.tap(find.text('Next question'));
    await tester.pump();
    expect(voice.spoken.last, startsWith('Question 2. '));
    await closeScreen(tester);
  });

  testWidgets('explains when nothing was heard', (tester) async {
    await pumpQuestionScreen(tester);

    voice.nextHeard = null;
    await tester.tap(find.byTooltip('Answer by voice'));
    await tester.pump();

    expect(find.textContaining('didn’t hear anything'), findsOneWidget);
    expect(find.text('20s left'), findsOneWidget);
    await closeScreen(tester);
  });

  testWidgets('explains when the microphone is unavailable', (tester) async {
    await pumpQuestionScreen(tester);

    voice.available = false;
    await tester.tap(find.byTooltip('Answer by voice'));
    await tester.pump();

    expect(find.textContaining('microphone permission'), findsOneWidget);
    await closeScreen(tester);
  });

  testWidgets('the speaker button switches reading on and off', (tester) async {
    await pumpQuestionScreen(tester);

    await tester.tap(find.byTooltip('Read aloud'));
    await tester.pump();
    expect(voice.readAloud, isTrue);
    expect(find.byTooltip('Stop reading aloud'), findsOneWidget);

    await tester.tap(find.byTooltip('Stop reading aloud'));
    await tester.pump();
    expect(voice.readAloud, isFalse);
    await closeScreen(tester);
  });

  testWidgets('the question screen shows the voice button', (tester) async {
    await pumpQuestionScreen(tester);

    expect(find.byIcon(Icons.mic_none), findsOneWidget);
    await closeScreen(tester);
  });
}
