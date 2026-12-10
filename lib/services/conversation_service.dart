import 'package:flutter/foundation.dart';

import '../core/sign_vocabulary.dart';

enum Speaker {
  /// The deaf user, through the glove or the phrasebook.
  signer,

  /// The hearing person, through the microphone.
  speaker,
}

class ConversationMessage {
  ConversationMessage.sign(Sign this.sign, {this.fromPhrasebook = false})
    : speaker = Speaker.signer,
      text = sign.en,
      tokens = const [],
      time = DateTime.now();

  ConversationMessage.speech(this.text)
    : speaker = Speaker.speaker,
      sign = null,
      fromPhrasebook = false,
      tokens = sentenceToSigns(text),
      time = DateTime.now();

  final Speaker speaker;
  final String text;
  final Sign? sign;
  final bool fromPhrasebook;

  /// For speech: the sentence split into signs and plain words.
  final List<SignToken> tokens;
  final DateTime time;
}

/// The running conversation between the two people.
class ConversationService extends ChangeNotifier {
  ConversationService._();
  static final ConversationService instance = ConversationService._();

  final List<ConversationMessage> messages = [];

  void add(ConversationMessage m) {
    messages.add(m);
    notifyListeners();
  }

  void clear() {
    messages.clear();
    notifyListeners();
  }
}
