import 'package:flutter/material.dart';

import '../../core/voice_commands.dart';
import '../../services/voice_service.dart';

/// A microphone button for app bars. Tap it and say a command; the matching
/// action from [commands] runs. Tap again to stop listening.
class VoiceCommandButton extends StatelessWidget {
  const VoiceCommandButton({
    super.key,
    required this.commands,
    required this.onCommand,
    this.onHeard,
    this.tooltip = 'Voice command',
  });

  /// Action name → phrases that trigger it, such as `'skip': ['skip']`.
  final Map<String, List<String>> commands;
  final ValueChanged<String> onCommand;

  /// Runs first with what was heard; return true if it was handled, for
  /// example as an answer.
  final bool Function(String heard)? onHeard;
  final String tooltip;

  Future<void> _listen(BuildContext context) async {
    final voice = VoiceService.instance;
    if (voice.isListening) {
      await voice.stopListening();
      return;
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    void tell(String message) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }

    String? heard;
    try {
      heard = await voice.listenOnce();
    } on VoiceUnavailable catch (error) {
      tell(error.message);
      return;
    }
    if (!context.mounted) return;
    if (heard == null) {
      tell('I didn’t hear anything. Tap the microphone and try again.');
      return;
    }
    if (onHeard?.call(heard) ?? false) return;
    final action = matchVoiceCommand(heard, commands);
    if (action == null) {
      final examples = commands.values
          .map((phrases) => '“${phrases.first}”')
          .join(', ');
      tell('Heard “$heard”. Try $examples.');
      return;
    }
    onCommand(action);
  }

  @override
  Widget build(BuildContext context) {
    final voice = VoiceService.instance;
    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) => IconButton(
        tooltip: voice.isListening ? 'Stop listening' : tooltip,
        isSelected: voice.isListening,
        icon: const Icon(Icons.mic_none),
        selectedIcon: const Icon(Icons.mic),
        onPressed: () => _listen(context),
      ),
    );
  }
}

/// A speaker button that turns reading questions aloud on and off.
class ReadAloudButton extends StatelessWidget {
  const ReadAloudButton({super.key, this.onEnabled});

  /// Called when reading aloud is switched on, to read the current screen.
  final VoidCallback? onEnabled;

  @override
  Widget build(BuildContext context) {
    final voice = VoiceService.instance;
    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) => IconButton(
        tooltip: voice.readAloud ? 'Stop reading aloud' : 'Read aloud',
        isSelected: voice.readAloud,
        icon: const Icon(Icons.volume_off_outlined),
        selectedIcon: const Icon(Icons.volume_up),
        onPressed: () {
          voice.readAloud = !voice.readAloud;
          if (voice.readAloud) onEnabled?.call();
        },
      ),
    );
  }
}
