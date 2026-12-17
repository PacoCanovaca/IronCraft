import 'dart:js_interop';
import 'dart:ui';

@JS('window.addEventListener')
external void _addEventListener(String type, JSFunction listener);

@JS('window.removeEventListener')
external void _removeEventListener(String type, JSFunction listener);

extension type _BeforeUnloadEvent(JSObject _) implements JSObject {
  external void preventDefault();
  external set returnValue(JSAny? value);
}

VoidCallback registerBeforeUnloadGuard(String message) {
  final listener = ((_BeforeUnloadEvent event) {
    event.preventDefault();
    // Modern browsers ignore custom text and show their native confirmation
    // prompt, but setting returnValue is still required by Chrome/Edge.
    event.returnValue = message.toJS;
  }).toJS;
  _addEventListener('beforeunload', listener);
  return () => _removeEventListener('beforeunload', listener);
}
