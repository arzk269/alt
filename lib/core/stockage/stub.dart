final _memoire = <String, String>{};

String? lire(String cle) => _memoire[cle];
void ecrire(String cle, String? valeur) => valeur == null ? _memoire.remove(cle) : _memoire[cle] = valeur;
