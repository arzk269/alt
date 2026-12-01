// Crée l'écosystème de démonstration (efface d'abord l'ancien).
// Usage : node creer.mjs   (voir README.md pour les identifiants Google)
import {effacerTout, initialiser} from "./commun.mjs";
import {
  ANNONCES, apprentis, CFA, CFA_ID, CONVERSATIONS, emailDe, EQUIPE, ilYa, INVITES, MOT_DE_PASSE, NOTES, OFFRES, PROMOS, suiviDe, texteOffrePartagee,
} from "./donnees.mjs";

const admin = initialiser();
const db = admin.firestore();
const auth = admin.auth();
const ts = (d) => (d ? admin.firestore.Timestamp.fromDate(d) : null);

class Lot {
  constructor() {
    this.batch = db.batch();
    this.n = 0;
  }
  async set(ref, data, options) {
    options ? this.batch.set(ref, data, options) : this.batch.set(ref, data);
    if (++this.n >= 400) await this.valider();
  }
  async valider() {
    if (this.n === 0) return;
    await this.batch.commit();
    this.batch = db.batch();
    this.n = 0;
  }
}

async function compte(uid, prenom, nom) {
  await auth.createUser({uid, email: emailDe(prenom, nom), password: MOT_DE_PASSE, emailVerified: true, displayName: `${prenom} ${nom}`});
}

function rechercheDe(a) {
  const bts = a.promo.niveau === "bts";
  return [{
    id: `${a.uid}-r1`,
    type: "alternance",
    active: true,
    intitule: bts ? "Technicien bureau d'études ou méthodes" : "Ingénieur conception, calcul ou énergétique",
    dateDebut: ts(bts ? new Date(2027, 0, 4) : new Date(2027, 8, 6)),
    dureeMois: bts ? 24 : 36,
    rythme: bts ? "2 semaines entreprise, 1 semaine école" : "3 semaines entreprise, 1 semaine école",
    zones: ["Île-de-France"],
  }];
}

function decrireRecherche(a) {
  const bts = a.promo.niveau === "bts";
  return bts ? "Alternance de 24 mois à partir de janvier 2027" : "Alternance de 36 mois à partir de septembre 2027";
}

function candidatureVisible(c) {
  return {
    entreprise: c.entreprise,
    poste: c.poste,
    type: "alternance",
    lieu: c.lieu,
    lien: "",
    statut: c.statut,
    historique: c.historique.map((e) => ({...e, date: ts(e.date)})),
    score: c.score,
    relanceLe: ts(c.relanceLe),
    createdAt: ts(c.createdAt),
    aCvEnvoye: Boolean(c.cv),
  };
}

async function main() {
  console.log("Nettoyage de l'ancien écosystème…");
  const efface = await effacerTout();
  console.log(`  ${efface.comptes} comptes supprimés.`);

  const lot = new Lot();
  const cfaRef = db.doc(`cfas/${CFA_ID}`);
  await lot.set(cfaRef, {...CFA, createdAt: ts(ilYa(120)), createdBy: EQUIPE[0].uid});

  console.log("Équipe du CFA…");
  for (const m of EQUIPE) {
    await compte(m.uid, m.prenom, m.nom);
    const email = emailDe(m.prenom, m.nom);
    await lot.set(cfaRef.collection("membres").doc(m.uid), {role: m.role, prenom: m.prenom, nom: m.nom, email, createdAt: ts(ilYa(110))});
    await lot.set(db.doc(`users/${m.uid}`), {
      prenom: m.prenom, nom: m.nom, emailCompte: email, typeCompte: "cfa", onboardingTermine: true,
      accesCfa: {cfaId: CFA_ID, role: m.role, cfaNom: CFA.nom}, createdAt: ts(ilYa(110)), updatedAt: ts(ilYa(30)),
    });
  }

  for (const p of PROMOS) {
    await lot.set(cfaRef.collection("promos").doc(p.id), {nom: p.nom, formation: p.formation, rentree: ts(p.rentree), code: p.code, archivee: false});
    await lot.set(db.doc(`codes/${p.code}`), {
      cfaId: CFA_ID, cfaNom: CFA.nom, type: "apprenti", promoId: p.id, promoNom: p.nom, role: null, createdBy: EQUIPE[0].uid, createdAt: ts(ilYa(100)), expireLe: null,
    });
  }

  console.log("Apprentis et candidatures…");
  const liste = apprentis();
  for (const a of liste) {
    await compte(a.uid, a.prenom, a.nom);
    const s = suiviDe(a);
    const suiviRef = cfaRef.collection("apprentis").doc(a.uid);
    await lot.set(suiviRef, {
      prenom: a.prenom, nom: a.nom, email: a.email, telephone: a.telephone, ville: a.ville,
      titre: a.promo.niveau === "bts" ? "Étudiant en BTS CPI" : "Élève ingénieur en mécanique",
      recherche: decrireRecherche(a), promoId: a.promo.id, chargeId: a.chargeId,
      rejointLe: ts(a.rejointLe), consentementLe: ts(a.rejointLe), nonLuCfa: 0,
      ...s, signeLe: ts(s.signeLe), derniereActivite: ts(s.derniereActivite), majLe: ts(new Date()),
    });
    await lot.set(cfaRef.collection("invites").doc(a.email), {email: a.email, promoId: a.promo.id, chargeId: a.chargeId, rejoint: true, uid: a.uid, seed: true, createdAt: ts(a.rejointLe)});

    await lot.set(db.doc(`users/${a.uid}`), {
      prenom: a.prenom, nom: a.nom, emailCompte: a.email, telephone: a.telephone, ville: a.ville,
      titre: a.promo.niveau === "bts" ? "Étudiant en BTS Conception des produits industriels" : "Élève ingénieur en mécanique et énergétique",
      typeCompte: "etudiant", onboardingTermine: true, recherches: rechercheDe(a),
      competences: [
        {id: "comp-1", nom: "SolidWorks", categorie: "logiciel", niveau: "avance"},
        {id: "comp-2", nom: "Cotation fonctionnelle", categorie: "savoirFaire", niveau: "intermediaire"},
      ],
      langues: [{id: "lang-1", nom: "Anglais", niveau: "b2"}],
      cfa: {cfaId: CFA_ID, cfaNom: CFA.nom, promoId: a.promo.id, promoNom: a.promo.nom, rejointLe: ts(a.rejointLe)},
      annoncesLues: [],
      createdAt: ts(a.rejointLe), updatedAt: ts(a.rejointLe),
    });

    for (const c of a.candidatures) {
      const ref = db.doc(`users/${a.uid}/candidatures/${c.id}`);
      await lot.set(ref, {
        entreprise: c.entreprise, poste: c.poste, type: "alternance", lieu: c.lieu, lien: "", source: "analyse", statut: c.statut,
        historique: c.historique.map((e) => ({...e, date: ts(e.date)})), relanceLe: ts(c.relanceLe), notes: c.notesPerso, contact: {},
        analyse: {id: `${c.id}-a`, poste: c.poste, entreprise: c.entreprise, score: c.score, domaine: "Industrie", texteOffre: c.texteOffre},
        texteOffre: c.texteOffre, aDesDocuments: Boolean(c.cv), createdAt: ts(c.createdAt), updatedAt: ts(c.updatedAt),
      });
      await lot.set(suiviRef.collection("candidatures").doc(c.id), candidatureVisible(c));
      if (c.cv) {
        await lot.set(ref.collection("documents").doc("lm"), {...c.lettre, modifieLe: ts(c.historique[1]?.date ?? c.createdAt)});
        await lot.set(ref.collection("documents").doc("cv_envoye"), {...c.cv, figeLe: ts(c.historique[1]?.date ?? c.createdAt)});
        await lot.set(suiviRef.collection("documents").doc(c.id), {...c.cv, lettre: c.lettre});
      }
    }
  }

  console.log("Invitations en attente…");
  for (const [nom, promoId, jours] of INVITES) {
    const email = `${nom}@demo.jalon.fr`;
    await lot.set(cfaRef.collection("invites").doc(email), {email, promoId, chargeId: EQUIPE[1].uid, rejoint: false, seed: true, createdAt: ts(ilYa(jours))});
  }

  console.log("Échanges et notes…");
  for (const [i, messages, cIndex] of CONVERSATIONS) {
    const a = liste[i];
    const c = cIndex == null ? null : a.candidatures[cIndex];
    const charge = EQUIPE.find((m) => m.uid === a.chargeId) ?? EQUIPE[1];
    const filRef = cfaRef.collection("fils").doc(a.uid);
    let nonLuCfa = 0;
    let nonLuApprenti = 0;
    for (const [k, [auteur, texteBrut, jours]] of messages.entries()) {
      const texte = texteBrut.replace("{entreprise}", c?.entreprise ?? "l'entreprise");
      const deCfa = auteur === "cfa";
      if (deCfa) {
        nonLuCfa = 0;
        nonLuApprenti++;
      } else {
        nonLuApprenti = 0;
        nonLuCfa++;
      }
      const lie = c && texteBrut.includes("{entreprise}");
      await lot.set(filRef.collection("messages").doc(`m${k + 1}`), {
        texte, auteur, auteurUid: deCfa ? charge.uid : a.uid, auteurNom: deCfa ? `${charge.prenom} ${charge.nom}` : `${a.prenom} ${a.nom}`,
        candidatureId: lie ? c.id : null, candidatureLibelle: lie ? `${c.entreprise} · ${c.poste}` : "",
        createdAt: ts(ilYa(jours, 9 + k)), seed: true,
      });
    }
    const dernier = messages[messages.length - 1];
    await lot.set(filRef, {
      dernierMessage: dernier[1].replace("{entreprise}", c?.entreprise ?? "l'entreprise").slice(0, 140),
      dernierAuteur: dernier[0], derniereActivite: ts(ilYa(dernier[2], 9 + messages.length - 1)), nonLuCfa, nonLuApprenti,
    });
    if (nonLuCfa > 0) await lot.set(cfaRef.collection("apprentis").doc(a.uid), {nonLuCfa}, {merge: true});
  }
  for (const [k, [i, membre, texte, jours]] of NOTES.entries()) {
    const m = EQUIPE[membre];
    await lot.set(cfaRef.collection("apprentis").doc(liste[i].uid).collection("notes").doc(`n${k + 1}`), {
      texte, auteurUid: m.uid, auteurNom: `${m.prenom} ${m.nom}`, createdAt: ts(ilYa(jours)),
    });
  }

  console.log("Annonces et offres…");
  const lues = new Map();
  for (const an of ANNONCES) {
    const m = EQUIPE[an.auteur];
    const concernes = liste.filter((a) => an.cibles.includes("toutes") || an.cibles.includes(a.promo.id));
    const lecteurs = concernes.filter((_, k) => k < Math.round(concernes.length * an.tauxLecture));
    const ref = cfaRef.collection("annonces").doc(an.id);
    await lot.set(ref, {
      titre: an.titre, texte: an.texte, cibles: an.cibles, auteurUid: m.uid, auteurNom: `${m.prenom} ${m.nom}`, nbLectures: lecteurs.length, createdAt: ts(ilYa(an.ilYa)), seed: true,
    });
    for (const a of lecteurs) {
      await lot.set(ref.collection("lectures").doc(a.uid), {le: ts(ilYa(Math.max(0, an.ilYa - 1))), seed: true});
      lues.set(a.uid, [...(lues.get(a.uid) ?? []), an.id]);
    }
  }
  for (const [uid, ids] of lues) await lot.set(db.doc(`users/${uid}`), {annoncesLues: ids}, {merge: true});

  for (const o of OFFRES) {
    const m = EQUIPE[o.auteur];
    const destinataires = liste.filter((a) => a.promo.id === o.promo && suiviDe(a).situation !== "signe").map((a) => a.uid);
    const data = {
      entreprise: o.entreprise, poste: o.poste, texte: texteOffrePartagee(o), type: "alternance", lieu: o.lieu, lien: "", mot: o.mot,
      destinataires, auteurUid: m.uid, auteurNom: `${m.prenom} ${m.nom}`, createdAt: ts(ilYa(o.ilYa)),
    };
    await lot.set(cfaRef.collection("offres").doc(o.id), data);
    for (const uid of destinataires) await lot.set(db.doc(`users/${uid}/offres_cfa/${o.id}`), {...data, cfaId: CFA_ID});
  }

  await lot.valider();

  console.log("\nÉcosystème prêt. Mot de passe commun :", MOT_DE_PASSE);
  console.log("\nÉquipe du CFA :");
  for (const m of EQUIPE) console.log(`  ${emailDe(m.prenom, m.nom).padEnd(42)} ${m.role === "admin" ? "administrateur du CFA" : "chargé de relations entreprises"}`);
  console.log("\nApprentis (extrait) :");
  for (const a of liste.slice(0, 6)) console.log(`  ${a.email.padEnd(42)} ${a.promo.nom}, ${suiviDe(a).situation}`);
  console.log(`  … et ${liste.length - 6} autres, même format prenom.nom@demo.jalon.fr`);
  console.log("\nCodes d'invitation :", PROMOS.map((p) => `${p.code} (${p.nom})`).join(", "));
}

main().then(() => process.exit(0)).catch((e) => {
  console.error(e);
  process.exit(1);
});
