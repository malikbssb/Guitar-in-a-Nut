// Headless screenshot driver for the shots/ images in the README.
//
// It starts Chrome in headless mode, loads the pages that lib/preview.dart
// exposes through serve_preview.dart one at a time, forces the window size
// each image already has, and writes the PNG into shots/.
//
//   dart run serve_preview.dart build/preview 8099   # in another terminal
//   dart run capture_shots.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Page, window width and window height, matching the images already in the
/// README so a re-capture does not change the framing.
const _shots = <(String, int, int)>[
  ('', 1240, 1000),
  ('chords', 1240, 3400),
  ('neck', 1240, 1700),
  ('neck-scale', 1240, 1700),
  ('neck24', 1240, 1700),
  ('neck-zoom', 1240, 1700),
  // The strip and the corner buttons only collide at a laptop height, which no
  // wide shot can show. Only the shell fragments draw the rail.
  ('narrow', 390, 620),
  ('quiz', 1240, 1700),
  ('ear', 1240, 1700),
  ('metronome', 1240, 1000),
  ('drum', 676, 1260),
  ('drum-slots', 676, 1200),
  ('stats', 1240, 640),
  ('learn', 1240, 1000),
  ('learn-chord', 1240, 1000),
  ('learn-rhythm', 1240, 1700),
  ('learn-tabs', 1240, 1700),
  ('roadmap', 1240, 1030),
  ('theory', 1240, 1700),
  ('start', 1240, 1300),
  ('settings', 1240, 700),
  ('light', 1240, 1000),
  ('fr/home', 1240, 1000),
  ('fr/chords', 1240, 3400),
  ('fr/neck', 1240, 1700),
  ('fr/roadmap', 1240, 1120),
  ('fr/settings', 1240, 700),
];

const _port = 9333;
const _chrome = r'C:\Program Files\Google\Chrome\Application\chrome.exe';

Future<void> main(List<String> args) async {
  final url = args.isNotEmpty ? args[0] : 'http://127.0.0.1:8099';
  final profile = Directory.systemTemp.createTempSync('shots_profile');

  final chrome = await Process.start(_chrome, [
    '--headless=new',
    '--remote-debugging-port=$_port',
    '--user-data-dir=${profile.path}',
    '--hide-scrollbars',
    '--force-device-scale-factor=1',
    '--no-sandbox',
    'about:blank',
  ]);
  // The browser writes its own diagnostics; dropping them keeps the log
  // readable without swallowing the exit code.
  chrome.stdout.drain<void>().ignore();
  chrome.stderr.drain<void>().ignore();

  try {
    final client = await _connect();
    for (final (page, width, height) in _shots) {
      final name = page.isEmpty ? 'home' : page.replaceAll('/', '-');
      await client.shoot('$url/#/$page', width, height, 'shots/h_$name.png');
    }
    await client.close();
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

Future<_Page> _connect() async {
  final client = HttpClient();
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
          return _Page(await WebSocket.connect(url));
        }
      }
    } catch (_) {
      // Chrome is still coming up.
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
  client.close(force: true);
  throw StateError('no debuggable Chrome page on port $_port');
}

/// One CDP connection, driven with the handful of commands a screenshot needs.
class _Page {
  _Page(this._socket) {
    _socket.listen((data) {
      final reply = jsonDecode(data as String) as Map<String, dynamic>;
      if (reply['method'] == 'Page.loadEventFired') {
        final loaded = _loaded;
        if (loaded != null && !loaded.isCompleted) loaded.complete();
        return;
      }
      final waiter = _pending.remove(reply['id']);
      if (waiter != null) waiter.complete(reply);
    });
  }

  final WebSocket _socket;
  final _pending = <int, Completer<Map<String, dynamic>>>{};
  Completer<void>? _loaded;
  int _id = 0;

  Future<Map<String, dynamic>> _send(
    String method, [
    Map<String, dynamic>? params,
  ]) {
    final id = ++_id;
    final waiter = Completer<Map<String, dynamic>>();
    _pending[id] = waiter;
    _socket.add(
      jsonEncode({'id': id, 'method': method, 'params': params ?? {}}),
    );
    return waiter.future.timeout(const Duration(seconds: 30));
  }

  Future<String> _text(String expression) async {
    final reply = await _send('Runtime.evaluate', {
      'expression': expression,
      'returnByValue': true,
    });
    return '${reply['result']?['result']?['value']}';
  }

  Future<void> shoot(String url, int width, int height, String path) async {
    await _send('Page.enable');
    await _send('Emulation.setDeviceMetricsOverride', {
      'width': width,
      'height': height,
      'deviceScaleFactor': 1,
      'mobile': false,
    });
    // The page picks its screen from the URL fragment, and Chrome treats a
    // jump that only changes the fragment as the same document: the app would
    // never restart and would keep showing the previous screen.
    await _send('Page.navigate', {'url': 'about:blank'});
    _loaded = Completer<void>();
    await _send('Page.navigate', {'url': url});
    await _loaded!.future.timeout(
      const Duration(seconds: 30),
      onTimeout: () => throw StateError('the page never finished loading'),
    );
    await _waitUntilPainted();
    final seen = await _text(
      'window.innerWidth + "x" + window.innerHeight + " @" + '
      'window.devicePixelRatio + " " + location.hash',
    );
    final shot = await _send('Page.captureScreenshot', {'format': 'png'});
    File(path).writeAsBytesSync(base64Decode(shot['result']['data'] as String));
    print('$path  $seen');
  }

  /// The engine adds its view once the first frame is on screen; the extra
  /// pause is for the wood texture and the web fonts that arrive after it.
  Future<void> _waitUntilPainted() async {
    for (var try_ = 0; try_ < 120; try_++) {
      final painted = await _text(
        "document.querySelector('flt-glass-pane') !== null || "
        "document.querySelector('flutter-view') !== null",
      );
      if (painted == 'true') {
        await Future<void>.delayed(const Duration(seconds: 2));
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    throw StateError('Flutter never painted');
  }

  Future<void> close() async {
    await _socket.close();
  }
}
