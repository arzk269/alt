import 'package:flutter/foundation.dart';

import 'stockage/stub.dart' if (dart.library.js_interop) 'stockage/web.dart' as stockage;

/// Passe à vrai dès que la confirmation de l'email est constatée, pour réveiller le routeur
/// (le flux d'authentification ne signale pas toujours ce changement).
final emailConfirme = ValueNotifier<bool>(false);

/// Code d'invitation à un CFA reçu avant la connexion. Conservé dans le navigateur pour
/// survivre à l'inscription et à la confirmation de l'email (souvent dans un autre onglet).
final codeInvitationEnAttente = _CodeEnAttente();

class _CodeEnAttente extends ValueNotifier<String?> {
  _CodeEnAttente() : super(stockage.lire(_cle));
  static const _cle = 'jalon.invitation';

  void definir(String? code) {
    stockage.ecrire(_cle, code);
    value = code;
  }
}
