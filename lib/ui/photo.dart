import 'package:flutter/widgets.dart';

import '../demo/demo.dart';

/// Photo de profil : URL de Storage, ou ligne de données en démo.
Widget imagePhoto(String url, {required double largeur, required double hauteur, Widget Function()? erreur}) {
  final octets = octetsDataUri(url);
  if (octets != null) return Image.memory(octets, width: largeur, height: hauteur, fit: BoxFit.cover, gaplessPlayback: true);
  return Image.network(url, width: largeur, height: hauteur, fit: BoxFit.cover, errorBuilder: erreur == null ? null : (_, _, _) => erreur());
}
