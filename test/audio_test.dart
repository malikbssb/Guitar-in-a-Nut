import 'dart:io' show File;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:projet_ecole/audio/click_samples.dart';
import 'package:projet_ecole/audio/click_voice.dart';
import 'package:projet_ecole/audio/pluck_clip.dart';
import 'package:projet_ecole/tuner/pitch_detector.dart';

void main() {
  group('pitch detection', () {
    test('a pure 110 Hz sine reads as 110 Hz', () {
      final samples = List<double>.generate(
        4410,
        (i) => 0.4 * math.sin(2 * math.pi * 110 * i / 44100),
        growable: false,
      );

      final reading = PitchDetector().analyze(samples);

      expect(reading.isUsable, isTrue);
      expect(reading.frequency, closeTo(110.0, 2.0));
    });

    test('a window too short returns no pitch', () {
      expect(PitchDetector().analyze(const [0.1, -0.1, 0.2]).frequency, 0);
    });

    test('silence is reported as unusable', () {
      final reading = PitchDetector().analyze(
        List<double>.filled(PitchDetector.window * 2, 0),
      );
      expect(reading.isUsable, isFalse);
    });
  });

  group('pluck synth', () {
    double peak(List<double> samples) {
      var highest = 0.0;
      for (final sample in samples) {
        highest = math.max(highest, sample.abs());
      }
      return highest;
    }

    test('a single pluck has the requested length and a full signal', () {
      final samples = PluckClip.single(110, seconds: 0.5);

      expect(samples.length, (0.5 * PluckClip.sampleRate).round());
      expect(peak(samples), greaterThan(0.6));
      expect(peak(samples), lessThan(1.0));
    });

    test('a strummed chord layers every string without clipping', () {
      final samples = PluckClip.chord([82.4, 110.0, 146.8, 196.0]);

      expect(samples.length, greaterThan(PluckClip.single(82.4).length));
      expect(peak(samples), lessThanOrEqualTo(0.9));
    });

    test('every click voice renders a usable beat', () {
      for (final voice in ClickVoice.values) {
        final samples = PluckClip.click(voice, accent: true);
        expect(samples, isNotEmpty, reason: voice.label);

        var highest = 0.0;
        for (final sample in samples) {
          highest = math.max(highest, sample.abs());
        }
        expect(highest, greaterThan(0.5), reason: voice.label);
        expect(highest, lessThanOrEqualTo(1.0), reason: voice.label);
      }
    });

    test('the borrowed voices are the only ones read at another speed', () {
      const borrowed = {ClickVoice.tomLow, ClickVoice.crash};
      for (final voice in borrowed) {
        expect(voice.rate, lessThan(1), reason: voice.label);
      }
      for (final voice in ClickVoice.values) {
        if (borrowed.contains(voice)) continue;
        expect(voice.rate, 1, reason: voice.label);
      }
    });

    test('the metronome spaces its clicks by the tempo', () {
      final clicks = PluckClip.metronome(60, beats: 4);

      expect(clicks.length, closeTo(4.4 * PluckClip.sampleRate, 4410));
      expect(peak(clicks), greaterThan(0.5));
    });

    test('the encoded file is a 16-bit mono wav', () {
      final samples = PluckClip.single(220, seconds: 0.05);
      final wav = encodeWavMono(samples);

      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
      expect(String.fromCharCodes(wav.sublist(36, 40)), 'data');
      expect(wav.length, 44 + samples.length * 2);
    });
  });

  group('recorded clicks', () {
    // Only the web layer plays these files, so the tests read the bytes
    // behind the paths instead.
    test('every sampled voice ships a short, audible pcm file', () {
      // Only the stick is rendered by PluckClip; every other voice is cut
      // from a recording and has a file behind it.
      const synthesised = [ClickVoice.stick];
      for (final voice in synthesised) {
        expect(clickSamplePaths.keys, isNot(contains(voice)));
      }
      expect(
        clickSamplePaths.length,
        ClickVoice.values.length - synthesised.length,
      );

      final lengths = <ClickVoice, double>{};
      for (final entry in clickSamplePaths.entries) {
        final bytes = File(entry.value).readAsBytesSync();
        final wav = ByteData.sublistView(bytes);

        expect(
          String.fromCharCodes(bytes.sublist(0, 4)),
          'RIFF',
          reason: entry.key.label,
        );
        expect(
          wav.getUint16(20, Endian.little),
          1,
          reason: '${entry.value}: pcm',
        );
        expect(
          wav.getUint16(22, Endian.little),
          1,
          reason: '${entry.value}: mono',
        );
        expect(wav.getUint32(24, Endian.little), 44100, reason: entry.value);
        expect(wav.getUint16(34, Endian.little), 16, reason: entry.value);
        expect(bytes.length, lessThan(150 * 1024), reason: entry.value);

        // Tight enough that one beat does not hide the next, and the ride is
        // the one voice allowed to keep ringing.
        lengths[entry.key] = (bytes.length - 44) / 2 / 44100;
        expect(lengths[entry.key], lessThan(1.2), reason: entry.value);

        var peak = 0;
        for (var i = 44; i + 1 < bytes.length; i += 2) {
          peak = math.max(peak, wav.getInt16(i, Endian.little).abs());
        }
        expect(peak, greaterThan(8000), reason: '${entry.value}: silent');
      }
      expect(
        lengths[ClickVoice.cymbal],
        greaterThan(lengths[ClickVoice.snare]!),
      );
      // Both cymbals outlast the drum cuts; the bell is the shorter of the
      // two, which is what makes it read as a ping and not a wash.
      expect(lengths[ClickVoice.bell], greaterThan(lengths[ClickVoice.snare]!));
      expect(lengths[ClickVoice.bell], lessThan(lengths[ClickVoice.cymbal]!));
      expect(lengths[ClickVoice.kick], greaterThan(lengths[ClickVoice.clap]!));

      // The three hats are one instrument with the pedal in three positions,
      // so the ringing order is fixed by the playing, not by the cut.
      expect(
        lengths[ClickVoice.hatSemi],
        lessThan(lengths[ClickVoice.hatClosed]!),
      );
      expect(
        lengths[ClickVoice.hatClosed],
        lessThan(lengths[ClickVoice.hatOpen]!),
      );
      // Long enough to hear the metal ring rather than a tick — the first cut
      // of this voice stopped at 151 ms and lost the decay — and short enough
      // that a sixteenth at 200 bpm does not stack into a wash.
      expect(lengths[ClickVoice.hatClosed], greaterThan(0.18));
      expect(lengths[ClickVoice.hatClosed], lessThan(0.35));

      // The low tom is not a twelfth recording. It is the tom's own file read
      // back slower, so the two must point at the same bytes.
      expect(
        clickSamplePaths[ClickVoice.tomLow],
        clickSamplePaths[ClickVoice.tom],
      );
      expect(
        clickSamplePaths[ClickVoice.crash],
        clickSamplePaths[ClickVoice.cymbal],
      );
    });

    test('the closed hat keeps ringing after its attack', () {
      final bytes = File(clickSamplePaths[ClickVoice.hatClosed]!)
          .readAsBytesSync();
      final wav = ByteData.sublistView(bytes);
      final samples = (bytes.length - 44) ~/ 2;
      int loudness(int from, int to) {
        var highest = 0;
        for (var i = from; i < to; i++) {
          highest = math.max(
            highest,
            wav.getInt16(44 + i * 2, Endian.little).abs(),
          );
        }
        return highest;
      }

      final loudest = loudness(0, samples);
      // Two thirds of the way through the metal is still audible. A cut that
      // stopped at the click would read silent in the same window.
      expect(loudness(samples * 2 ~/ 3, samples), greaterThan(loudest ~/ 20));
    });

    test('the pubspec carries the folder the loader reads', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();

      expect(pubspec, contains('- assets/clicks/'));
      for (final path in clickSamplePaths.values) {
        expect(path, startsWith('assets/clicks/'));
      }
    });
  });
}
