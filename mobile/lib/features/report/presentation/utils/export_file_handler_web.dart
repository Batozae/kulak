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

@JS('URL.revokeObjectURL')
external void _revokeObjectUrl(String url);

@JS('window.open')
external JSAny? _windowOpen(String url, String target);

@JS('document.createElement')
external _JSAnchorElement _createElement(String tagName);

extension type _JSAnchorElement._(JSObject _) implements JSObject {
  external set href(String value);
  external set download(String value);
  external void click();
}

/// Membuka byte PDF sebagai Blob URL di tab baru browser (Flutter Web).
Future<void> openExportPdfBytes(List<int> bytes, String filename) async {
  final uint8 = Uint8List.fromList(bytes).toJS;
  final blob = _JSBlob(
    [uint8].toJS,
    _JSBlobPropertyBag(type: 'application/pdf'),
  );
  final url = _createObjectUrl(blob);
  _windowOpen(url, '_blank');
}

/// Mengunduh byte CSV sebagai berkas di browser (Flutter Web).
Future<void> downloadExportCsvBytes(List<int> bytes, String filename) async {
  final uint8 = Uint8List.fromList(bytes).toJS;
  final blob = _JSBlob(
    [uint8].toJS,
    _JSBlobPropertyBag(type: 'text/csv;charset=utf-8'),
  );
  final url = _createObjectUrl(blob);
  final anchor = _createElement('a');
  anchor.href = url;
  anchor.download = filename;
  anchor.click();
  _revokeObjectUrl(url);
}
