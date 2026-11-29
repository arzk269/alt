import 'dart:typed_data';

void telecharger(Uint8List octets, String nom, String mime) {
  throw UnsupportedError('Téléchargement disponible uniquement sur le web.');
}

Future<({String nom, Uint8List octets})?> choisir(String accept) async => null;
