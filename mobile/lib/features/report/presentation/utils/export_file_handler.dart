export 'export_file_handler_stub.dart'
    if (dart.library.js_interop) 'export_file_handler_web.dart';

/// Mengekstrak nama berkas dari header Content-Disposition jika tersedia.
String extractFilenameFromDisposition(String? header, String fallback) {
  if (header == null || header.isEmpty) return fallback;
  final quoted = RegExp(r'filename="([^"]+)"').firstMatch(header);
  if (quoted != null && quoted.group(1) != null) {
    return quoted.group(1)!;
  }
  final unquoted = RegExp(r'filename=([^;\s]+)').firstMatch(header);
  if (unquoted != null && unquoted.group(1) != null) {
    return unquoted.group(1)!;
  }
  return fallback;
}
