import 'package:web/web.dart' as web;

/// The browser's own storage, which holds the sign-in token and nothing else.
String? readValue(String key) => web.window.localStorage.getItem(key);

void writeValue(String key, String value) =>
    web.window.localStorage.setItem(key, value);

void removeValue(String key) => web.window.localStorage.removeItem(key);
