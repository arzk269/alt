import 'package:web/web.dart' as web;

String? lire(String cle) {
  try {
    return web.window.localStorage.getItem(cle);
  } catch (_) {
    return null;
  }
}

void ecrire(String cle, String? valeur) {
  try {
    if (valeur == null) {
      web.window.localStorage.removeItem(cle);
    } else {
      web.window.localStorage.setItem(cle, valeur);
    }
  } catch (_) {}
}
