import 'dart:typed_data';

import 'telechargement/stub.dart' if (dart.library.js_interop) 'telechargement/web.dart' as impl;

void telechargerFichier(Uint8List octets, String nom, String mime) => impl.telecharger(octets, nom, mime);

Future<({String nom, Uint8List octets})?> choisirFichier({String accept = '*/*'}) => impl.choisir(accept);
