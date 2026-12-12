/// Thrown when a save document cannot be read. [path] locates the value.
final class SaveFormatException implements Exception {
  const SaveFormatException(this.path, this.message);

  final String path;
  final String message;

  @override
  String toString() => 'SaveFormatException at $path: $message';
}
