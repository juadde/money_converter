import 'dart:js_interop';

@JS('history')
external _History get _history;

@JS('location')
external _Location get _location;

extension type _History(JSObject _) implements JSObject {
  external JSAny? get state;
  external void replaceState(JSAny? data, String unused, String url);
}

extension type _Location(JSObject _) implements JSObject {
  external String get href;
}

/// Replaces the address of the page, without a new history entry.
void replaceAddressBarUrl(Uri Function(Uri current) update) {
  final current = Uri.parse(_location.href);
  final next = update(current);
  if (next == current) return;
  // Flutter keeps its own state in the history entry: only the address
  // changes.
  _history.replaceState(_history.state, '', next.toString());
}
