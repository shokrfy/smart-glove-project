import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signbridge/core/gesture_stabilizer.dart';
import 'package:signbridge/core/glove_frame.dart';
import 'package:signbridge/core/scaler.dart';
import 'package:signbridge/core/sign_vocabulary.dart';

void main() {
  group('GloveFrameAssembler', () {
    const keys = GloveFrameAssembler.features;

    test('builds a frame from one notification per value', () {
      final a = GloveFrameAssembler();
      List<double>? frame;
      for (var i = 0; i < keys.length; i++) {
        frame = a.add('${keys[i]}:${i * 10}');
        if (i < keys.length - 1) expect(frame, isNull);
      }
      expect(frame, [for (var i = 0; i < keys.length; i++) i * 10.0]);
    });

    test('accepts a whole frame in one comma-separated packet', () {
      final packet = [for (var i = 0; i < keys.length; i++) '${keys[i]}:$i'].join(',');
      expect(GloveFrameAssembler().add('$packet,Temp:36.5'), hasLength(11));
    });

    test('drops a cut-short frame when a new one starts', () {
      final a = GloveFrameAssembler();
      a.add('Flex1:1');
      a.add('Flex2:2'); // the rest of this frame is lost
      List<double>? frame;
      for (final k in keys) {
        frame = a.add('$k:5');
      }
      expect(frame, everyElement(5.0));
    });

    test('ignores noise and unknown keys', () {
      final a = GloveFrameAssembler();
      expect(a.add('# phone connected'), isNull);
      expect(a.add('Temp:36.7'), isNull);
      expect(a.add('Flex1:abc'), isNull);
    });
  });

  group('FeatureScaler', () {
    test('matches the scaler exported by ai/train.py', () {
      final scaler = FeatureScaler.fromJson(File('assets/scaler.json').readAsStringSync());
      expect(scaler.features, GloveFrameAssembler.features);
      expect(scaler.transform(scaler.mean), everyElement(closeTo(0, 1e-9)));
    });

    test('never divides by zero for a sensor that did not move', () {
      final s = FeatureScaler(features: ['a', 'b'], mean: [1, 1], std: [0, 2]);
      expect(s.transform([3, 3]), [2, 1]);
    });
  });

  group('GestureStabilizer', () {
    var now = DateTime(2026);
    GestureStabilizer make() => GestureStabilizer(requiredStreak: 3, clock: () => now);

    test('needs the same confident gesture several frames in a row', () {
      final s = make();
      expect(s.add(const Prediction('Hello', 0.95)), isNull);
      expect(s.add(const Prediction('Hello', 0.95)), isNull);
      expect(s.add(const Prediction('Hello', 0.95)), 'Hello');
    });

    test('a low-confidence frame breaks the streak', () {
      final s = make();
      s.add(const Prediction('Yes', 0.9));
      s.add(const Prediction('Yes', 0.9));
      s.add(const Prediction('Yes', 0.4));
      expect(s.add(const Prediction('Yes', 0.9)), isNull);
    });

    test('says a held sign once, and again only after a pause', () {
      final s = make();
      String? last;
      for (var i = 0; i < 9; i++) {
        last = s.add(const Prediction('No', 0.9)) ?? last;
      }
      expect(last, 'No');
      // Still holding "No" right away: stays quiet.
      for (var i = 0; i < 3; i++) {
        expect(s.add(const Prediction('No', 0.9)), isNull);
      }
      // Held through the pause: announced again once repeatAfter has passed.
      now = now.add(const Duration(seconds: 4));
      expect(s.add(const Prediction('No', 0.9)), 'No');
    });

    test('a different sign is announced straight away', () {
      final s = make();
      for (var i = 0; i < 3; i++) {
        s.add(const Prediction('Yes', 0.9));
      }
      s.add(const Prediction('No', 0.9));
      s.add(const Prediction('No', 0.9));
      expect(s.add(const Prediction('No', 0.9)), 'No');
    });
  });

  group('sign vocabulary', () {
    test('has a sign for every label the model can output', () {
      final labels = File('assets/gesture_labels.txt').readAsLinesSync().where((l) => l.trim().isNotEmpty);
      for (final label in labels) {
        expect(signById(label), isNotNull, reason: 'no Sign for model label "$label"');
      }
    });

    test('turns an English sentence into signs, longest phrase first', () {
      final tokens = sentenceToSigns('Hello, thank you very much! I need help');
      final signs = tokens.where((t) => t.isSign).map((t) => t.sign!.id).toList();
      expect(signs, ['Hello', 'Thank You', 'I Need Help']);
    });

    test('understands Arabic and Egyptian dialect with spelling variants', () {
      final signs =
          sentenceToSigns(
            'السلام عليكم، أنا عطشانة ومحتاج مساعدة شكراً',
          ).where((t) => t.isSign).map((t) => t.sign!.id).toList();
      expect(signs, containsAll(['Hello', "I'm Thirsty", 'Thank You']));
    });

    test('keeps unknown words as plain text in order', () {
      final tokens = sentenceToSigns('please open the door');
      expect(tokens.first.sign?.id, 'Please');
      expect(tokens.skip(1).map((t) => t.word), ['open', 'the', 'door']);
    });

    test('a newly trained gesture without a vocabulary entry still shows up', () {
      final s = signForLabel('Water');
      expect(s.en, 'Water');
      expect(s.emoji, isNotEmpty);
      expect(signForLabel('Hello').emoji, '👋');
    });

    test('slug for optional gesture photos', () {
      expect(Sign.slug("I'm Thirsty"), 'im_thirsty');
      expect(Sign.slug('What?'), 'what');
    });
  });
}
