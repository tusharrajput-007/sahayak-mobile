/// One spoken sentence of a meeting.
class TranscriptLine {
  /// Its number in the meeting.
  final int seq;
  final String speaker;

  /// The speaker is a known SAHAYAK user.
  final bool isUser;
  final String language; // a key of kLanguageTags
  final String text;

  /// The words exactly as heard, when [text] was tidied.
  final String? rawText;

  /// False while the sentence may still grow.
  final bool isSettled;

  /// By language code.
  final Map<String, String> translations;
  final DateTime spokenAt;

  TranscriptLine.fromJson(Map<String, dynamic> json)
    : seq = json['seq'],
      speaker = json['speaker'],
      isUser = json['speakerUserId'] != null,
      language = json['language'],
      text = json['text'],
      rawText = json['rawText'],
      isSettled = json['settled'],
      translations = Map<String, String>.from(json['translations']),
      spokenAt = DateTime.parse(json['spokenAt']);
}

/// A sentence that is still being spoken; [text] may be empty.
class TranscriptDraft {
  final String speaker;
  final String language;
  final String text;

  TranscriptDraft.fromJson(Map<String, dynamic> json)
    : speaker = json['speaker'],
      language = json['language'],
      text = json['text'];
}
