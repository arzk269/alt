// Données de l'écosystème de démonstration : un CFA, son équipe, deux promos et leurs apprentis.
// Entreprises et intitulés de postes réels, personnes fictives.

export const CFA_ID = "cfa-demo-industrie";
export const DOMAINE = "demo.jalon.fr";
export const MOT_DE_PASSE = "JalonDemo2026!";

export const CFA = {nom: "CFA Industrie Île-de-France", ville: "Saint-Quentin-en-Yvelines", seuilInactiviteJours: 21};

export const EQUIPE = [
  {uid: "demo-admin", prenom: "Nadia", nom: "Benali", role: "admin"},
  {uid: "demo-charge-1", prenom: "Thomas", nom: "Lefèvre", role: "charge"},
  {uid: "demo-charge-2", prenom: "Sarah", nom: "Haddad", role: "charge"},
];

const jour = 86400000;
export const maintenant = new Date();
export const ilYa = (j, heure = 10) => {
  const d = new Date(maintenant.getTime() - j * jour);
  d.setHours(heure, (j * 17) % 60, 0, 0);
  return d;
};
export const dans = (j) => new Date(maintenant.getTime() + j * jour);

export const PROMOS = [
  {
    id: "bts-cpi-2026",
    nom: "BTS CPI 2026-2028",
    formation: "BTS Conception des produits industriels",
    rentree: dans(42),
    code: "BTSCPI26",
    niveau: "bts",
  },
  {
    id: "ing-meca-2027",
    nom: "Ingénieur Mécanique 2027-2030",
    formation: "Cycle ingénieur Mécanique et Énergétique",
    rentree: dans(275),
    code: "INGMEC27",
    niveau: "ing",
  },
];

const OFFRES_BTS = [
  ["Safran Aircraft Engines", "Apprenti technicien méthodes usinage", "Évry-Courcouronnes (91)"],
  ["Thales", "Apprenti technicien d'essais en environnement", "Élancourt (78)"],
  ["Renault Group", "Alternant technicien bureau d'études carrosserie", "Guyancourt (78)"],
  ["Alstom", "Apprenti dessinateur projeteur bogies", "Saint-Ouen-sur-Seine (93)"],
  ["Dassault Aviation", "Apprenti technicien industrialisation", "Argenteuil (95)"],
  ["ArianeGroup", "Apprenti technicien conception mécanique", "Les Mureaux (78)"],
  ["Valeo", "Alternant technicien prototypes thermiques", "La Verrière (78)"],
  ["Stellantis", "Apprenti technicien process ferrage", "Poissy (78)"],
  ["Schneider Electric", "Alternant dessinateur mécanique", "Rueil-Malmaison (92)"],
  ["MBDA", "Apprenti technicien intégration missiles", "Le Plessis-Robinson (92)"],
  ["RATP", "Apprenti technicien de maintenance des équipements", "Paris (75)"],
  ["Saint-Gobain", "Alternant technicien amélioration continue", "Aubervilliers (93)"],
  ["Forvia", "Apprenti technicien qualité fournisseurs", "Nanterre (92)"],
  ["SNCF Voyageurs", "Apprenti technicien maintenance matériel roulant", "Villeneuve-Saint-Georges (94)"],
  ["Airbus", "Alternant technicien méthodes assemblage", "Les Mureaux (78)"],
];

const OFFRES_ING = [
  ["Airbus", "Alternant ingénieur calcul de structures", "Toulouse (31)"],
  ["Safran Electronics & Defense", "Apprenti ingénieur conception mécanique", "Massy (91)"],
  ["EDF", "Alternant ingénieur chargé d'affaires maintenance", "Saclay (91)"],
  ["Framatome", "Apprenti ingénieur calcul thermomécanique", "Courbevoie (92)"],
  ["Thales Alenia Space", "Alternant ingénieur thermique satellites", "Toulouse (31)"],
  ["TotalEnergies", "Alternant ingénieur procédés", "Courbevoie (92)"],
  ["Orano", "Apprenti ingénieur sûreté des installations", "Châtillon (92)"],
  ["Renault Group", "Alternant ingénieur essais batteries", "Guyancourt (78)"],
  ["Dassault Systèmes", "Apprenti ingénieur simulation numérique", "Vélizy-Villacoublay (78)"],
  ["Alstom", "Alternant ingénieur fiabilité maintenabilité", "Saint-Ouen-sur-Seine (93)"],
  ["ArianeGroup", "Apprenti ingénieur propulsion liquide", "Vernon (27)"],
  ["Vinci Energies", "Alternant ingénieur méthodes CVC", "Rueil-Malmaison (92)"],
  ["Bouygues Construction", "Apprenti ingénieur structure", "Guyancourt (78)"],
  ["Michelin", "Alternant ingénieur matériaux", "Clermont-Ferrand (63)"],
  ["Naval Group", "Apprenti ingénieur architecture navale", "Bagneux (92)"],
];

/**
 * Scénarios de recherche. Chaque ligne décrit les candidatures d'un apprenti :
 * [statut final, jours depuis la création, jours depuis le dernier événement].
 */
const SCENARIOS = {
  signe: [["signee", 70, 12], ["refusee", 60, 40], ["envoyee", 55, 50], ["sansReponse", 65, 30], ["refusee", 50, 35]],
  signeRapide: [["signee", 35, 6], ["entretien", 30, 20]],
  entretien: [["entretien", 21, 3], ["relancee", 30, 14], ["refusee", 40, 25], ["envoyee", 12, 10], ["aPostuler", 4, 4]],
  entretien2: [["entretien", 15, 1], ["envoyee", 10, 8], ["refusee", 25, 18]],
  recherche: [["envoyee", 9, 5], ["relancee", 20, 6], ["envoyee", 6, 4], ["aPostuler", 2, 2]],
  rechercheInactif: [["envoyee", 45, 30], ["relancee", 50, 27], ["aPostuler", 40, 40]],
  beaucoupDeRefus: [["refusee", 60, 20], ["refusee", 55, 18], ["refusee", 50, 15], ["refusee", 48, 12], ["refusee", 45, 10], ["refusee", 40, 9], ["envoyee", 8, 5], ["relancee", 25, 7]],
  timide: [["aPostuler", 15, 15]],
  aucune: [],
};

const PRENOMS_NOMS = [
  ["Inès", "Moreau", "signe", 1], ["Yanis", "Belkacem", "aucune", 1], ["Léa", "Fontaine", "entretien", 1], ["Hugo", "Petit", "rechercheInactif", 2],
  ["Maëlle", "Dubois", "beaucoupDeRefus", 1], ["Rayan", "Mansouri", "recherche", 2], ["Camille", "Garnier", "signeRapide", 2], ["Lucas", "Roux", "aucune", 2],
  ["Aminata", "Diallo", "entretien2", 1], ["Enzo", "Lambert", "timide", 0], ["Sarah", "Cohen", "recherche", 1], ["Théo", "Mercier", "rechercheInactif", 1],
  ["Zoé", "Faure", "signe", 2], ["Nassim", "Haddadi", "recherche", 0], ["Jade", "Rousseau", "aucune", 0],
  ["Karim", "Traoré", "signe", 2], ["Chloé", "Martin", "recherche", 0], ["Adam", "Nguyen", "entretien2", 2], ["Manon", "Leroy", "beaucoupDeRefus", 1],
  ["Ilyes", "Boukhari", "entretien", 1], ["Emma", "Girard", "rechercheInactif", 2], ["Mathis", "Bonnet", "recherche", 1], ["Lina", "Benamar", "aucune", 2],
  ["Noah", "Fournier", "signeRapide", 1], ["Anaïs", "Lopez", "recherche", 2], ["Samuel", "Perrin", "timide", 1], ["Clara", "Chevalier", "entretien", 2],
  ["Mehdi", "Saidi", "rechercheInactif", 1], ["Louise", "Masson", "recherche", 2], ["Bilal", "Rahmani", "aucune", 1],
];

const VILLES = ["Versailles (78)", "Trappes (78)", "Montigny-le-Bretonneux (78)", "Rambouillet (78)", "Plaisir (78)", "Massy (91)", "Boulogne-Billancourt (92)", "Cergy (95)", "Saint-Cyr-l'École (78)", "Élancourt (78)"];

function normaliser(s) {
  return s.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase().replace(/[^a-z]+/g, "-").replace(/^-|-$/g, "");
}

export function emailDe(prenom, nom) {
  return `${normaliser(prenom)}.${normaliser(nom)}@${DOMAINE}`;
}

function texteOffre(entreprise, poste, lieu, niveau) {
  const formation = niveau === "bts" ? "un BTS CPI, CRSA ou équivalent" : "un cycle ingénieur en mécanique, énergétique ou matériaux";
  return `${entreprise} recrute un(e) ${poste.toLowerCase()} en alternance, basé(e) à ${lieu}.\n\n` +
    "Vos missions :\n- Participer aux études et aux analyses techniques de l'équipe\n- Rédiger la documentation et les comptes rendus d'essais\n" +
    "- Proposer des améliorations et suivre leur mise en place avec les ateliers\n- Travailler avec les fournisseurs et les services qualité\n\n" +
    `Profil recherché : vous préparez ${formation}. Rigueur, curiosité et goût du travail en équipe. ` +
    "Une première expérience en atelier ou en bureau d'études est un plus. Maîtrise d'un logiciel de CAO appréciée.\n\n" +
    `Rythme : selon le calendrier de l'école. Démarrage : ${niveau === "bts" ? "janvier 2027" : "septembre 2027"}.`;
}

const NOTES_EVENEMENTS = {
  envoyee: ["Envoyée via le site carrières", "Envoyée par email au responsable", "Candidature déposée sur Welcome to the Jungle", ""],
  relancee: ["Relance par email", "Appel au standard, rappel prévu", ""],
  entretien: ["Entretien technique avec le manager", "Entretien RH par visio", "Entretien sur site avec visite de l'atelier"],
  refusee: ["Profil retenu plus avancé", "Poste pourvu en interne", "Pas de retour détaillé", ""],
  signee: ["Contrat signé, début à la rentrée", "Promesse d'embauche reçue puis contrat signé"],
  sansReponse: ["Aucune réponse après deux relances"],
};

const CHAINES = {
  aPostuler: ["aPostuler"],
  envoyee: ["aPostuler", "envoyee"],
  relancee: ["aPostuler", "envoyee", "relancee"],
  entretien: ["aPostuler", "envoyee", "entretien"],
  refusee: ["aPostuler", "envoyee", "refusee"],
  signee: ["aPostuler", "envoyee", "entretien", "signee"],
  sansReponse: ["aPostuler", "envoyee", "relancee", "sansReponse"],
};

function historique(statut, creeIlYa, dernierIlYa, idBase) {
  const chaine = CHAINES[statut];
  const n = chaine.length;
  return chaine.map((s, i) => {
    const j = n === 1 ? creeIlYa : Math.round(creeIlYa - ((creeIlYa - dernierIlYa) * i) / (n - 1));
    const notes = NOTES_EVENEMENTS[s] ?? [""];
    return {id: `${idBase}-${i}`, statut: s, date: ilYa(j, 9 + i), note: i === 0 ? "" : notes[(idBase.length + i) % notes.length], creation: i === 0};
  });
}

export function cvPour(a, promo) {
  const bts = promo.niveau === "bts";
  return {
    templateId: "cartouche",
    nom: `${a.prenom} ${a.nom}`,
    titre: bts ? "Étudiant en BTS Conception des produits industriels" : "Élève ingénieur en mécanique et énergétique",
    disponibilite: bts ? "Alternance de 24 mois à partir de janvier 2027" : "Alternance de 36 mois à partir de septembre 2027",
    contact: [a.email, a.telephone, a.ville],
    auteur: `${a.prenom} ${a.nom}`,
    sections: [
      {type: "profil", texte: bts ?
        "Passionné par la conception mécanique, je cherche une alternance en bureau d'études ou en méthodes pour mettre en pratique la CAO et le dimensionnement." :
        "Élève ingénieur attiré par la simulation et l'énergétique, je cherche une alternance pour contribuer à des projets industriels concrets.", entrees: [], lignes: []},
      {type: "formation", texte: "", lignes: [], entrees: bts ? [
        {titre: "BTS Conception des produits industriels", organisme: "CFA Industrie Île-de-France", dates: "2026-2028", details: "", puces: []},
        {titre: "Baccalauréat STI2D, spécialité innovation technologique", organisme: "Lycée Jean Monnet", dates: "2026", details: "Mention bien", puces: []},
      ] : [
        {titre: "Cycle ingénieur Mécanique et Énergétique", organisme: "CFA Industrie Île-de-France", dates: "2027-2030", details: "", puces: []},
        {titre: "Licence Mécanique", organisme: "Université Paris-Saclay", dates: "2024-2027", details: "", puces: []},
      ]},
      {type: "experience", texte: "", lignes: [], entrees: [
        {titre: bts ? "Stage d'observation en atelier" : "Stage technicien bureau d'études", organisme: bts ? "Mécanique de précision Dumas" : "Sopra Steria Ingénierie", dates: bts ? "Juin 2026" : "Mai à juillet 2026", details: "",
          puces: bts ? ["Découverte de l'usinage sur centre 5 axes", "Contrôle dimensionnel de pièces au pied à coulisse et au micromètre"] :
            ["Modélisation de supports sous SolidWorks", "Calculs de résistance des matériaux et note de calcul"]},
      ]},
      {type: "competences", texte: "", entrees: [], lignes: [
        {libelle: "CAO", valeur: bts ? "SolidWorks, Inventor" : "CATIA V5, SolidWorks"},
        {libelle: "Calcul", valeur: bts ? "Cotation fonctionnelle, RDM" : "Ansys Mechanical, Python, MATLAB"},
      ]},
      {type: "langues", texte: "", entrees: [], lignes: [{libelle: "Anglais", valeur: "B2"}, {libelle: "Espagnol", valeur: "A2"}]},
    ],
  };
}

function lettrePour(a, c) {
  return {
    objet: `Candidature : ${c.poste}`,
    destinataire: "Madame, Monsieur,",
    texte: `Votre offre de ${c.poste.toLowerCase()} chez ${c.entreprise} a retenu toute mon attention.\n\n` +
      "Pendant ma formation, j'ai mené plusieurs projets de conception, de la recherche de solutions à la réalisation des plans. " +
      "J'ai appris à travailler avec rigueur et à présenter mes choix techniques à l'équipe.\n\n" +
      `Rejoindre ${c.entreprise} me permettrait de progresser au contact de professionnels exigeants, tout en apportant mon énergie et ma curiosité.\n\n` +
      `Je serais heureux de vous présenter ma motivation lors d'un entretien.\n\n${a.prenom} ${a.nom}`,
  };
}

/** Liste complète des apprentis avec leurs candidatures. */
export function apprentis() {
  const liste = [];
  PRENOMS_NOMS.forEach(([prenom, nom, scenario, charge], i) => {
    const promo = i < 15 ? PROMOS[0] : PROMOS[1];
    const offres = promo.niveau === "bts" ? OFFRES_BTS : OFFRES_ING;
    const uid = `demo-apprenti-${String(i + 1).padStart(2, "0")}`;
    const rejointIlYa = scenario === "aucune" && i % 2 === 0 ? 4 : 75 - (i % 9);
    const a = {
      uid,
      prenom,
      nom,
      email: emailDe(prenom, nom),
      telephone: `06 ${String(10 + i).padStart(2, "0")} ${String((i * 37) % 90 + 10)} ${String((i * 53) % 90 + 10)} ${String((i * 71) % 90 + 10)}`,
      ville: VILLES[i % VILLES.length].replace(/ \(\d+\)$/, ""),
      promo,
      chargeId: charge === 0 ? null : EQUIPE[charge].uid,
      rejointLe: ilYa(rejointIlYa),
      scenario,
      candidatures: [],
    };
    SCENARIOS[scenario].forEach(([statut, cree, dernier], k) => {
      const [entreprise, poste, lieu] = offres[(i * 3 + k * 4) % offres.length];
      const id = `demo-c${String(i + 1).padStart(2, "0")}-${k + 1}`;
      const hist = historique(statut, Math.min(cree, rejointIlYa + 20), Math.min(dernier, cree), id);
      const envoyee = statut !== "aPostuler";
      const c = {
        id,
        entreprise,
        poste,
        lieu,
        statut,
        historique: hist,
        score: 55 + ((i * 7 + k * 11) % 40),
        texteOffre: texteOffre(entreprise, poste, lieu, promo.niveau),
        createdAt: hist[0].date,
        updatedAt: hist[hist.length - 1].date,
        relanceLe: statut === "envoyee" ? new Date(hist[hist.length - 1].date.getTime() + 7 * jour) : null,
        notesPerso: k === 0 ? "Note personnelle : bien relire la convention avant de signer." : "",
        envoyee,
      };
      if (envoyee) {
        c.cv = cvPour(a, promo);
        c.lettre = lettrePour(a, c);
      }
      a.candidatures.push(c);
    });
    liste.push(a);
  });
  return liste;
}

/** Calcul identique à celui des fonctions serveur (recalculerSuivi). */
export function suiviDe(a) {
  let situation = a.candidatures.length === 0 ? "sansCandidature" : "enRecherche";
  let entrepriseSignee = "";
  let posteSigne = "";
  let signeLe = null;
  let nbEnvoyees = 0;
  let nbEntretiens = 0;
  let nbRefus = 0;
  let derniere = null;
  for (const c of a.candidatures) {
    if (c.statut !== "aPostuler") nbEnvoyees++;
    if (c.statut === "refusee") nbRefus++;
    if (c.statut === "entretien" || c.historique.some((e) => e.statut === "entretien")) nbEntretiens++;
    if (c.statut === "entretien" && situation !== "signe") situation = "entretien";
    if (c.statut === "signee") {
      situation = "signe";
      entrepriseSignee = c.entreprise;
      posteSigne = c.poste;
      signeLe = c.historique[c.historique.length - 1].date;
    }
    for (const d of [c.createdAt, c.updatedAt, ...c.historique.map((e) => e.date)]) {
      if (d && (!derniere || d > derniere)) derniere = d;
    }
  }
  return {situation, entrepriseSignee, posteSigne, signeLe, nbEnvoyees, nbEntretiens, nbRefus, nbCandidatures: a.candidatures.length, derniereActivite: derniere ?? a.rejointLe};
}

export const ANNONCES = [
  {
    id: "demo-annonce-forum",
    titre: "Forum entreprises le 12 décembre",
    texte: "Une vingtaine d'entreprises seront présentes au CFA de 9 h à 16 h, dont Safran, Thales, Dassault Aviation, EDF et Alstom.\n\n" +
      "Venez avec cinq CV imprimés et préparez une présentation de deux minutes : qui vous êtes, ce que vous cherchez, pourquoi cette entreprise.",
    cibles: ["toutes"],
    auteur: 0,
    ilYa: 6,
    tauxLecture: 0.7,
  },
  {
    id: "demo-annonce-atelier",
    titre: "Atelier CV et lettre jeudi 14 h",
    texte: "Atelier en salle B12 avec Thomas. Apportez votre ordinateur : on retravaille vos CV dans Jalon et on prépare une lettre pour une offre réelle.",
    cibles: ["bts-cpi-2026"],
    auteur: 1,
    ilYa: 3,
    tauxLecture: 0.5,
  },
  {
    id: "demo-annonce-calendrier",
    titre: "Calendrier d'alternance 2027-2030 disponible",
    texte: "Le calendrier du cycle ingénieur est en ligne. Partagez-le avec vos futurs tuteurs : il précise les périodes en entreprise et les semaines d'examens.",
    cibles: ["ing-meca-2027"],
    auteur: 0,
    ilYa: 12,
    tauxLecture: 0.85,
  },
];

export const OFFRES = [
  {
    id: "demo-offre-dassault",
    entreprise: "Dassault Aviation",
    poste: "Apprenti technicien industrialisation",
    lieu: "Argenteuil (95)",
    promo: "bts-cpi-2026",
    mot: "Entreprise partenaire du CFA. Candidature avant le 15 décembre, je peux appuyer vos dossiers.",
    auteur: 1,
    ilYa: 2,
  },
  {
    id: "demo-offre-edf",
    entreprise: "EDF",
    poste: "Alternant ingénieur chargé d'affaires maintenance",
    lieu: "Saclay (91)",
    promo: "ing-meca-2027",
    mot: "Le tuteur est un ancien du CFA. Deux postes ouverts.",
    auteur: 2,
    ilYa: 5,
  },
  {
    id: "demo-offre-valeo",
    entreprise: "Valeo",
    poste: "Alternant technicien prototypes thermiques",
    lieu: "La Verrière (78)",
    promo: "bts-cpi-2026",
    mot: "",
    auteur: 1,
    ilYa: 9,
  },
];

export function texteOffrePartagee(o) {
  return texteOffre(o.entreprise, o.poste, o.lieu, o.promo.startsWith("bts") ? "bts" : "ing");
}

/** Conversations : [index de l'apprenti, [[auteur, texte, il y a (jours)], ...], index de candidature évoquée]. */
export const CONVERSATIONS = [
  [2, [["cfa", "Bonjour Léa, bravo pour l'entretien ! On le prépare ensemble mercredi ?", 4], ["apprenti", "Oui avec plaisir, mercredi 14 h ça vous va ?", 3], ["cfa", "Parfait, salle B12. Apporte l'offre imprimée.", 3], ["apprenti", "J'ai aussi relancé {entreprise}, toujours pas de réponse.", 1]], 1],
  [1, [["cfa", "Bonjour Yanis, je ne vois pas encore de candidature. Tu as besoin d'aide pour démarrer ?", 2]], null],
  [3, [["cfa", "Hugo, où en es-tu ? Tes dernières candidatures datent d'un mois.", 6]], null],
  [0, [["apprenti", "Bonne nouvelle : j'ai signé chez {entreprise} !", 12], ["cfa", "Félicitations Inès, c'est mérité. Envoie-moi le contrat pour la suite administrative.", 11], ["apprenti", "C'est fait, merci pour votre aide.", 11]], 0],
  [4, [["cfa", "Maëlle, beaucoup de refus en ce moment. On regarde ta lettre ensemble ?", 5], ["apprenti", "Oui je veux bien, je ne comprends pas ce qui bloque.", 4]], null],
  [17, [["cfa", "Adam, l'entretien chez {entreprise} s'est bien passé ?", 2], ["apprenti", "Très bien, ils me rappellent la semaine prochaine.", 1]], 0],
  [19, [["apprenti", "Bonjour, est-ce que le CFA peut me faire une attestation de scolarité pour une entreprise ?", 1]], null],
];

export const NOTES = [
  [2, 1, "Appel du lundi : très motivée, vise l'aéronautique. Lui proposer les offres Safran et Dassault Aviation.", 9],
  [2, 2, "Entretien blanc fait avec elle, à l'aise sur la partie technique, à travailler : la présentation.", 4],
  [3, 2, "Ne répond plus aux emails depuis trois semaines. Tenter un appel.", 6],
  [4, 1, "Lettres trop génériques. Atelier individuel proposé.", 5],
  [1, 1, "Arrivé tard dans la promo, n'a pas encore de CV. Rendez-vous à fixer.", 2],
  [0, 0, "Contrat reçu, transmis au service administratif.", 10],
];

export const INVITES = [
  ["jules.robert", "bts-cpi-2026", 3],
  ["sofia.amrani", "bts-cpi-2026", 3],
  ["victor.blanc", "ing-meca-2027", 8],
];
