// Turns an mp3 into a wav so the other tools, which read pcm, can take it.
//
// Dart has no mp3 decoder, so this borrows Chrome's: the file goes to a
// headless tab as base64, `decodeAudioData` renders it, and the mono 44.1 kHz
// result comes back as a wav. No conversion is lost on the way - the browser
// decodes the same frames the app will play.
//
//   dart run tool/decode_mp3.dart <source.mp3> <out.wav>
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

const _port = 9344;
const _chrome = r'C:\Program Files\Google\Chrome\Application\chrome.exe';
const _rate = 44100;

Future<void> main(List<String> args) async {
  if (args.length != 2) {
    stderr.writeln('usage: decode_mp3.dart <source.mp3> <out.wav>');
    exit(64);
  }
  final wav = await decodeToWav(File(args[0]).readAsBytesSync());
  File(args[1]).writeAsBytesSync(wav);
  stdout.writeln(
    '${args[1]} ${((wav.length - 44) / 2 / _rate * 1000).round()} ms',
  );
}

/// The mp3 in [bytes], as a mono 16-bit wav at [_rate].
Future<Uint8List> decodeToWav(Uint8List bytes) async {
  final profile = Directory.systemTemp.createTempSync('decode_profile');
  final chrome = await Process.start(_chrome, [
    '--headless=new',
    '--remote-debugging-port=$_port',
    '--user-data-dir=${profile.path}',
    '--no-sandbox',
    '--mute-audio',
    'about:blank',
  ]);
  chrome.stdout.drain<void>().ignore();
  chrome.stderr.drain<void>().ignore();

  try {
    final socket = await _connect();
    socket.add(
      jsonEncode({
        'id': 1,
        'method': 'Runtime.evaluate',
        'params': {
          'expression': _script(base64Encode(bytes)),
          'awaitPromise': true,
          'returnByValue': true,
        },
      }),
    );
    final reply = await _replyFor(socket, 1);
    await socket.close();

    final value = reply['result']?['result'];
    if (reply['wasThrown'] == true || value == null) {
      final detail = value?['description'] ?? reply;
      throw StateError('the browser refused the file: $detail');
    }
    return base64Decode(value['value'] as String);
  } finally {
    chrome.kill(ProcessSignal.sigterm);
    await chrome.exitCode.timeout(
      const Duration(seconds: 5),
      onTimeout: () {
        chrome.kill(ProcessSignal.sigkill);
        return 1;
      },
    );
    profile.deleteSync(recursive: true);
  }
}

/// The page-side work: decode, fold to mono, resample, wrap in a wav.
String _script(String source) =>
    '''
(async () => {
  const raw = Uint8Array.from(atob('$source'), (c) => c.charCodeAt(0));
  const ctx = new OfflineAudioContext(1, 1024, $_rate);
  const buf = await ctx.decodeAudioData(raw.buffer);
  const hop = buf.sampleRate / $_rate;
  const frames = Math.floor(buf.length / hop);
  const pcm = new Int16Array(frames);
  const tracks = [];
  for (let c = 0; c < buf.numberOfChannels; c++) tracks.push(buf.getChannelData(c));
  for (let i = 0; i < frames; i++) {
    const at = i * hop;
    const low = Math.floor(at);
    const high = Math.min(low + 1, buf.length - 1);
    const mix = at - low;
    let sum = 0;
    for (const track of tracks) {
      sum += track[low] * (1 - mix) + track[high] * mix;
    }
    const one = (sum / tracks.length) * 32767;
    pcm[i] = Math.max(-32768, Math.min(32767, one));
  }
  const out = new DataView(new ArrayBuffer(44 + pcm.length * 2));
  const tag = (at, text) => {
    for (let i = 0; i < text.length; i++) out.setUint8(at + i, text.charCodeAt(i));
  };
  tag(0, 'RIFF');
  out.setUint32(4, 36 + pcm.length * 2, true);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  out.setUint32(16, 16, true);
  out.setUint16(20, 1, true);
  out.setUint16(22, 1, true);
  out.setUint32(24, $_rate, true);
  out.setUint32(28, $_rate * 2, true);
  out.setUint16(32, 2, true);
  out.setUint16(34, 16, true);
  tag(36, 'data');
  out.setUint32(40, pcm.length * 2, true);
  for (let i = 0; i < pcm.length; i++) out.setInt16(44 + i * 2, pcm[i], true);
  const bytes = new Uint8Array(out.buffer);
  let text = '';
  for (let i = 0; i < bytes.length; i += 8192) {
    text += String.fromCharCode.apply(null, bytes.subarray(i, i + 8192));
  }
  return btoa(text);
})()
''';

Future<WebSocket> _connect() async {
  final client = HttpClient();
  try {
    for (var try_ = 0; try_ < 60; try_++) {
      try {
        final request = await client.getUrl(
          Uri.parse('http://127.0.0.1:$_port/json/list'),
        );
        final response = await request.close();
        final targets = jsonDecode(
          await response.transform(utf8.decoder).join(),
        ) as List<dynamic>;
        for (final target in targets) {
          final url = target['webSocketDebuggerUrl'] as String?;
          if (target['type'] == 'page' && url != null) {
            return await WebSocket.connect(url);
          }
        }
      } catch (_) {
        // Chrome is still coming up.
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    throw StateError('no debuggable Chrome page on port $_port');
  } finally {
    client.close(force: true);
  }
}

Future<Map<String, dynamic>> _replyFor(WebSocket socket, int id) async {
  await for (final data in socket) {
    final reply = jsonDecode(data as String) as Map<String, dynamic>;
    if (reply['id'] == id) return reply;
  }
  throw StateError('the browser closed before answering');
}
