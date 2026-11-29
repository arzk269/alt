import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

void telecharger(Uint8List octets, String nom, String mime) {
  final blob = web.Blob([octets.toJS].toJS, web.BlobPropertyBag(type: mime));
  final url = web.URL.createObjectURL(blob);
  final a = web.HTMLAnchorElement()
    ..href = url
    ..download = nom
    ..style.display = 'none';
  web.document.body?.append(a);
  a.click();
  a.remove();
  web.URL.revokeObjectURL(url);
}

Future<({String nom, Uint8List octets})?> choisir(String accept) {
  final completer = Completer<({String nom, Uint8List octets})?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = accept
    ..style.display = 'none';
  web.document.body?.append(input);
  input.onchange = (web.Event _) {
    final fichier = input.files?.item(0);
    input.remove();
    if (fichier == null) {
      completer.complete(null);
      return;
    }
    final lecteur = web.FileReader();
    lecteur.onload = (web.Event _) {
      final resultat = lecteur.result;
      if (resultat == null) {
        completer.complete(null);
        return;
      }
      final buffer = (resultat as JSArrayBuffer).toDart;
      completer.complete((nom: fichier.name, octets: buffer.asUint8List()));
    }.toJS;
    lecteur.onerror = (web.Event _) {
      completer.complete(null);
    }.toJS;
    lecteur.readAsArrayBuffer(fichier);
  }.toJS;
  input.click();
  return completer.future;
}
