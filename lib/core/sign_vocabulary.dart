// The signs the glove knows, in English and Arabic, and the matcher that
// turns spoken sentences back into signs for the deaf user.

class Sign {
  const Sign({required this.id, required this.en, required this.ar, required this.emoji, this.aliases = const []});

  /// Exactly the label the model outputs (assets/gesture_labels.txt).
  final String id;
  final String en;
  final String ar;
  final String emoji;

  /// Other ways people say the same thing, in English or Arabic
  /// (including Egyptian dialect), used when matching speech.
  final List<String> aliases;

  /// Optional photo of the real gesture: drop a PNG with this name in
  /// assets/signs/ and the app shows it instead of the emoji.
  String get imageAsset => 'assets/signs/${slug(id)}.png';

  String text(String languageCode) => languageCode == 'ar' ? ar : en;

  static String slug(String id) =>
      id.toLowerCase().replaceAll("'", '').replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '');
}

const List<Sign> kSigns = [
  Sign(
    id: 'Hello',
    en: 'Hello',
    ar: 'مرحبًا',
    emoji: '👋',
    aliases: ['hi', 'hey', 'أهلا', 'اهلا', 'اهلا وسهلا', 'السلام عليكم', 'مرحبا', 'هاي'],
  ),
  Sign(
    id: 'Goodbye',
    en: 'Goodbye',
    ar: 'مع السلامة',
    emoji: '🤚',
    aliases: ['bye', 'see you', 'باي', 'سلام', 'مع السلامه'],
  ),
  Sign(
    id: 'Thank You',
    en: 'Thank you',
    ar: 'شكرًا',
    emoji: '🫶',
    aliases: ['thanks', 'thank you very much', 'شكرا', 'متشكر', 'شكرا جزيلا', 'ميرسي'],
  ),
  Sign(id: 'Please', en: 'Please', ar: 'من فضلك', emoji: '🙏', aliases: ['لو سمحت', 'من فضلك', 'لو سمحتي']),
  Sign(
    id: "I'm Sorry",
    en: "I'm sorry",
    ar: 'أنا آسف',
    emoji: '🙇',
    aliases: ['sorry', 'i am sorry', 'آسف', 'اسف', 'معلش', 'انا اسف'],
  ),
  Sign(
    id: 'Yes',
    en: 'Yes',
    ar: 'نعم',
    emoji: '👍',
    aliases: ['yeah', 'yep', 'sure', 'أيوه', 'ايوه', 'ايوا', 'اه', 'نعم'],
  ),
  Sign(id: 'No', en: 'No', ar: 'لا', emoji: '👎', aliases: ['nope', 'لأ', 'لا', 'لاء']),
  Sign(
    id: 'Ok',
    en: 'OK',
    ar: 'حسنًا',
    emoji: '👌',
    aliases: ['okay', 'ok', 'alright', 'تمام', 'اوكي', 'ماشي', 'حاضر', 'حسنا'],
  ),
  Sign(id: 'Stop', en: 'Stop', ar: 'توقف', emoji: '✋', aliases: ['wait', 'استنى', 'استني', 'بس', 'وقف', 'توقف']),
  Sign(
    id: 'Come Here',
    en: 'Come here',
    ar: 'تعال هنا',
    emoji: '🫴',
    aliases: ['come', 'تعالى', 'تعالي', 'تعال', 'تعالى هنا'],
  ),
  Sign(id: 'You', en: 'You', ar: 'أنت', emoji: '👉', aliases: ['انت', 'انتي', 'إنت']),
  Sign(id: 'I Love You', en: 'I love you', ar: 'أحبك', emoji: '🤟', aliases: ['love you', 'بحبك', 'احبك']),
  Sign(
    id: 'I Need Help',
    en: 'I need help',
    ar: 'أحتاج مساعدة',
    emoji: '🆘',
    aliases: ['help', 'help me', 'ساعدني', 'محتاج مساعدة', 'محتاجة مساعدة', 'الحقوني', 'مساعدة'],
  ),
  Sign(
    id: "I'm Hungry",
    en: "I'm hungry",
    ar: 'أنا جائع',
    emoji: '🍽️',
    aliases: ['hungry', 'i am hungry', 'جعان', 'جعانة', 'انا جعان', 'جائع'],
  ),
  Sign(
    id: "I'm Thirsty",
    en: "I'm thirsty",
    ar: 'أنا عطشان',
    emoji: '🥤',
    aliases: ['thirsty', 'i am thirsty', 'عطشان', 'عطشانة', 'انا عطشان'],
  ),
  Sign(
    id: "I'm Sick",
    en: "I'm sick",
    ar: 'أنا مريض',
    emoji: '🤒',
    aliases: ['sick', 'i am sick', 'i feel sick', 'تعبان', 'تعبانة', 'عيان', 'مريض', 'انا تعبان'],
  ),
  Sign(
    id: 'Sleep',
    en: 'Sleep',
    ar: 'أريد أن أنام',
    emoji: '😴',
    aliases: ['tired', 'go to sleep', 'نام', 'عايز انام', 'نعسان'],
  ),
  Sign(id: 'What?', en: 'What?', ar: 'ماذا؟', emoji: '🤷', aliases: ['what', 'ايه', 'إيه', 'ماذا']),
  Sign(id: 'Why?', en: 'Why?', ar: 'لماذا؟', emoji: '🤔', aliases: ['why', 'ليه', 'لماذا']),
];

Sign? signById(String id) {
  for (final s in kSigns) {
    if (s.id.toLowerCase() == id.toLowerCase()) return s;
  }
  return null;
}

/// The sign for a model label. A gesture that was trained but has no entry
/// in [kSigns] yet still works: it is shown and spoken with its label.
Sign signForLabel(String label) => signById(label) ?? Sign(id: label, en: label, ar: label, emoji: '🤚');

/// One piece of a spoken sentence: either a known sign or a plain word.
class SignToken {
  const SignToken.sign(Sign this.sign, this.text) : word = null;
  const SignToken.word(String this.word) : sign = null, text = word;

  final Sign? sign;
  final String? word;

  /// The words from the sentence that this token covers.
  final String text;

  bool get isSign => sign != null;
}

/// Lower-case, drop punctuation and Arabic diacritics, and unify the Arabic
/// letters speech recognisers spell inconsistently (أ/إ/آ, ة/ه, ى/ي).
String normalizeForMatch(String input) {
  var s = input.toLowerCase();
  s = s.replaceAll(RegExp('[ً-ْـ]'), ''); // tashkeel, tatweel
  s = s
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي');
  s = s.replaceAll("'", '').replaceAll('’', '');
  s = s.replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ');
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

class _Phrase {
  _Phrase(this.sign, this.words);
  final Sign sign;
  final List<String> words;
}

final List<_Phrase> _phrases = () {
  final list = <_Phrase>[];
  for (final sign in kSigns) {
    for (final p in {sign.id, sign.en, sign.ar, ...sign.aliases}) {
      final words = normalizeForMatch(p).split(' ').where((w) => w.isNotEmpty).toList();
      if (words.isNotEmpty) list.add(_Phrase(sign, words));
    }
  }
  // Try longer phrases first, so "thank you" wins over "you".
  list.sort((a, b) => b.words.length.compareTo(a.words.length));
  return list;
}();

/// Splits a recognised sentence into signs and leftover words, keeping order.
/// "Hello, thank you very much" -> [👋 Hello] [🫶 Thank you].
List<SignToken> sentenceToSigns(String sentence) {
  final original = sentence.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  final words = original.map(normalizeForMatch).toList();
  final tokens = <SignToken>[];

  var i = 0;
  while (i < words.length) {
    if (words[i].isEmpty) {
      i++;
      continue;
    }
    _Phrase? match;
    for (final p in _phrases) {
      if (i + p.words.length > words.length) continue;
      var ok = true;
      for (var k = 0; k < p.words.length; k++) {
        if (words[i + k] != p.words[k]) {
          ok = false;
          break;
        }
      }
      if (ok) {
        match = p;
        break;
      }
    }
    if (match != null) {
      tokens.add(SignToken.sign(match.sign, original.sublist(i, i + match.words.length).join(' ')));
      i += match.words.length;
    } else {
      tokens.add(SignToken.word(original[i]));
      i++;
    }
  }
  return tokens;
}
