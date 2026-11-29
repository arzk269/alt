import 'package:intl/intl.dart';

const _mois = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];
const _moisCourts = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];

String majuscule(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String moisAnnee(DateTime d, {bool capitale = true}) {
  final s = '${_mois[d.month - 1]} ${d.year}';
  return capitale ? majuscule(s) : s;
}

String moisAnneeCourt(DateTime d) => '${_moisCourts[d.month - 1]} ${d.year}';

String periode(DateTime? debut, DateTime? fin, {bool enCours = false}) {
  if (debut == null && fin == null) return '';
  if (debut == null) return moisAnnee(fin!);
  if (enCours) return '${moisAnnee(debut)} – aujourd\'hui';
  if (fin == null) return moisAnnee(debut);
  if (fin.year == debut.year && fin.month == debut.month) return moisAnnee(debut);
  return '${moisAnnee(debut)} – ${moisAnnee(fin)}';
}

String periodeCourte(DateTime? debut, DateTime? fin, {bool enCours = false}) {
  if (debut == null) return '';
  if (enCours) return 'depuis ${moisAnneeCourt(debut)}';
  if (fin == null) return moisAnneeCourt(debut);
  return '${moisAnneeCourt(debut)} – ${moisAnneeCourt(fin)}';
}

int? dureeEnMois(DateTime? debut, DateTime? fin) {
  if (debut == null || fin == null) return null;
  final m = (fin.year - debut.year) * 12 + fin.month - debut.month + (fin.day >= debut.day ? 1 : 0);
  return m < 1 ? 1 : m;
}

String dateCourte(DateTime d) => DateFormat('dd/MM/yyyy').format(d);

String dateLongue(DateTime d) => '${d.day} ${_mois[d.month - 1]} ${d.year}';

String heure(DateTime d) => DateFormat('HH:mm').format(d);

String relative(DateTime d, {DateTime? maintenant}) {
  final now = maintenant ?? DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final jour = DateTime(d.year, d.month, d.day);
  final diff = today.difference(jour).inDays;
  if (diff == 0) return 'aujourd\'hui';
  if (diff == 1) return 'hier';
  if (diff == -1) return 'demain';
  if (diff > 1 && diff < 7) return 'il y a $diff jours';
  if (diff < -1 && diff > -7) return 'dans ${-diff} jours';
  if (diff >= 7 && diff < 30) return 'il y a ${diff ~/ 7} sem.';
  if (diff <= -7 && diff > -30) return 'dans ${-diff ~/ 7} sem.';
  if (d.year == now.year) return '${d.day} ${_moisCourts[d.month - 1]}';
  return '${d.day} ${_moisCourts[d.month - 1]} ${d.year}';
}

String pluriel(int n, String singulier, [String? plurielForme]) => '$n ${n > 1 ? (plurielForme ?? '${singulier}s') : singulier}';

String nomFichier(String s) {
  const avec = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿÀÂÄÁÃÅÇÉÈÊËÍÌÎÏÑÓÒÔÖÕÚÙÛÜÝ';
  const sans = 'aaaaaaceeeeiiiinooooouuuuyyAAAAAACEEEEIIIINOOOOOUUUUY';
  final b = StringBuffer();
  for (final ch in s.runes.map(String.fromCharCode)) {
    final i = avec.indexOf(ch);
    b.write(i >= 0 ? sans[i] : ch);
  }
  return b.toString().replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_').replaceAll(RegExp(r'_+'), '_').replaceAll(RegExp(r'^_|_$'), '');
}
