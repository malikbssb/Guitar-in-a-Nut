/// Nothing is kept for real: this target has no browser storage to write to.
///
/// The tests run here, so a map stands in for the one the browser owns. It
/// lives as long as the test file does, so a test that needs a clean device
/// calls [clearStoredValues] first.
final _values = <String, String>{};

String? readValue(String key) => _values[key];

void writeValue(String key, String value) => _values[key] = value;

void removeValue(String key) => _values.remove(key);

/// Test only: the browser version has no equivalent, since wiping everything
/// a player saved is not something the app should be able to ask for.
void clearStoredValues() => _values.clear();
