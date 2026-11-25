import 'dart:js_interop';
import 'dart:typed_data';

@JS('Blob')
extension type _JSBlob._(JSObject _) implements JSObject {
  external factory _JSBlob(
    JSArray<JSUint8Array> blobParts,
    _JSBlobPropertyBag options,
  );
}

extension type _JSBlobPropertyBag._(JSObject _) implements JSObject {
  external factory _JSBlobPropertyBag({String type});
}

@JS('URL.createObjectURL')
external String _createObjectUrl(_JSBlob blob);

@JS('window.open')
external JSAny? _windowOpen(String url, String target);

/// Membuka byte PDF sebagai Blob URL di tab baru browser (Flutter Web).
Future<void> openPdfBytes(List<int> bytes, String filename) async {
  final uint8 = Uint8List.fromList(bytes).toJS;
  final blob = _JSBlob(
    [uint8].toJS,
    _JSBlobPropertyBag(type: 'application/pdf'),
  );
  final url = _createObjectUrl(blob);
  _windowOpen(url, '_blank');
}
