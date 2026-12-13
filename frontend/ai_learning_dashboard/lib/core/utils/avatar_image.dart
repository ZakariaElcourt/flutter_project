import 'dart:typed_data';

/// Taille maximale acceptée pour une photo de profil (5 Mo).
const int maxAvatarFileBytes = 5 * 1024 * 1024;

const List<int> _pngSignature = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
const List<int> _jpegSignature = <int>[0xFF, 0xD8, 0xFF];

bool _startsWith(Uint8List bytes, List<int> signature) {
  if (bytes.length < signature.length) return false;
  for (var index = 0; index < signature.length; index++) {
    if (bytes[index] != signature[index]) return false;
  }
  return true;
}

bool isPngImage(Uint8List bytes) => _startsWith(bytes, _pngSignature);

bool isJpegImage(Uint8List bytes) => _startsWith(bytes, _jpegSignature);

/// Retourne `png` ou `jpeg` selon le contenu réel du fichier, sinon `null`.
String? avatarExtensionFor(Uint8List bytes) {
  if (isPngImage(bytes)) return 'png';
  if (isJpegImage(bytes)) return 'jpeg';
  return null;
}
