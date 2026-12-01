import Anthropic from "@anthropic-ai/sdk";
import * as admin from "firebase-admin";
import {setGlobalOptions} from "firebase-functions/v2";
import {CallableRequest, HttpsError, onCall} from "firebase-functions/v2/https";

import {ANTHROPIC_API_KEY, LIMITES, MODELES, REGION} from "./config";
import {chargerProfil, decrireRecherche, formaterProfil, idsValides, nomComplet, rechercheActive} from "./profil";
import {
  OUTIL_ANALYSE, OUTIL_DECOUPAGE, OUTIL_IMPORT, OUTIL_LETTRE, OUTIL_REDACTION,
  SYSTEME_ANALYSE, SYSTEME_DECOUPAGE, SYSTEME_IMPORT, SYSTEME_REDACTION,
} from "./prompts";
import {consommerQuota, journaliser, rembourserQuota} from "./quota";
import {detacherApprenti, quitterEquipe} from "./cfa";

admin.initializeApp();
setGlobalOptions({region: REGION, maxInstances: 10});

type Donnees = Record<string, unknown>;

const options = {secrets: [ANTHROPIC_API_KEY], timeoutSeconds: 120, memory: "512MiB" as const, enforceAppCheck: false};

function uidDe(req: CallableRequest): string {
  if (!req.auth) throw new HttpsError("unauthenticated", "Connexion requise.");
  return req.auth.uid;
}

function texte(v: unknown, max = 50000): string {
  return typeof v === "string" ? v.trim().slice(0, max) : "";
}

function client(): Anthropic {
  return new Anthropic({apiKey: ANTHROPIC_API_KEY.value(), maxRetries: 2});
}

async function appelerOutil(
  uid: string,
  fonction: string,
  params: {modele: string; systeme: string; outil: Anthropic.Tool; contenu: Anthropic.MessageParam["content"]; maxTokens: number; temperature?: number},
): Promise<Donnees> {
  const debut = Date.now();
  let reponse: Anthropic.Message;
  try {
    reponse = await client().messages.create({
      model: params.modele,
      max_tokens: params.maxTokens,
      system: params.systeme,
      ...(params.temperature !== undefined ? {temperature: params.temperature} : {}),
      tools: [params.outil],
      tool_choice: {type: "tool", name: params.outil.name},
      messages: [{role: "user", content: params.contenu}],
    });
  } catch (e) {
    const statut = (e as {status?: number}).status;
    if (statut === 429 || statut === 529 || statut === 503) throw new HttpsError("unavailable", "Le service de rédaction est surchargé. Réessaie dans une minute.");
    throw new HttpsError("internal", "Le service de rédaction n'a pas répondu. Réessaie.");
  }
  await journaliser(uid, fonction, params.modele, reponse.usage, Date.now() - debut);
  if (reponse.stop_reason === "max_tokens") throw new HttpsError("internal", "La réponse a été coupée. Réessaie.");
  const bloc = reponse.content.find((b): b is Anthropic.ToolUseBlock => b.type === "tool_use");
  if (!bloc) throw new HttpsError("internal", "Réponse inattendue du service de rédaction.");
  return bloc.input as Donnees;
}

const chaines = (v: unknown): string[] => (Array.isArray(v) ? v.filter((x): x is string => typeof x === "string" && x.trim() !== "").map((x) => x.trim()) : []);
const objets = (v: unknown): Donnees[] => (Array.isArray(v) ? v.filter((x): x is Donnees => !!x && typeof x === "object") : []);
const s = (v: unknown): string => (typeof v === "string" ? v.trim() : "");

export const analyserOffre = onCall(options, async (req) => {
  const uid = uidDe(req);
  const data = (req.data ?? {}) as Donnees;
  const offre = texte(data.texte, LIMITES.texteOffreMax);
  const lienBrut = texte(data.lien, 2000);
  const lien = /^https?:\/\/\S+$/.test(lienBrut) ? lienBrut : "";
  const rechercheId = typeof data.rechercheId === "string" ? data.rechercheId : null;

  if (!offre) throw new HttpsError("invalid-argument", "Colle le texte de l'offre.");
  if (offre.length < LIMITES.texteOffreMin) throw new HttpsError("invalid-argument", "Le texte de l'offre est trop court pour être analysé. Colle l'annonce complète.");

  await consommerQuota(uid, "analyses");
  try {
    const profil = await chargerProfil(uid);
    const recherche = rechercheActive(profil, rechercheId);
    const r = await appelerOutil(uid, "analyserOffre", {
      modele: MODELES.analyse,
      systeme: SYSTEME_ANALYSE,
      outil: OUTIL_ANALYSE,
      maxTokens: 2500,
      temperature: 0,
      contenu: `<profil>\n${formaterProfil(profil)}\n</profil>\n\n<recherche_du_candidat>${decrireRecherche(recherche)}</recherche_du_candidat>\n\n<offre>\n${offre}\n</offre>\n\nAnalyse cette offre avec la grille et appelle l'outil rendre_analyse.`,
    });

    const maxParCritere: Record<string, number> = {"Compétences techniques": 40, "Formation": 20, "Expériences et projets": 20, "Contrat et disponibilité": 10, "Localisation": 10};
    const notes = objets(r.notes).map((n) => {
      const critere = s(n.critere);
      const max = maxParCritere[critere] ?? 0;
      const points = Math.max(0, Math.min(max, Math.round(Number(n.points) || 0)));
      return {critere, points, max, justification: s(n.justification)};
    }).filter((n) => n.max > 0);
    const score = notes.reduce((t, n) => t + n.points, 0);

    const analyse = {
      poste: s(r.poste),
      entreprise: s(r.entreprise),
      langue: s(r.langue) || "fr",
      domaine: s(r.domaine),
      score,
      notes,
      bloquants: objets(r.bloquants).map((b) => ({critere: s(b.critere), statut: s(b.statut) || "aVerifier", detail: s(b.detail)})),
      competencesTrouvees: chaines(r.competencesTrouvees).slice(0, 8),
      competencesManquantes: chaines(r.competencesManquantes).slice(0, 6),
      pointsForts: chaines(r.pointsForts).slice(0, 3),
      infos: Object.fromEntries(Object.entries((r.infos ?? {}) as Donnees).map(([k, v]) => [k, s(v)])),
    };

    const ref = admin.firestore().collection("users").doc(uid).collection("analyses").doc();
    await ref.set({
      ...analyse, texteOffre: offre, lien, rechercheId: recherche?.id ?? null, createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    return {...analyse, id: ref.id, texteOffre: offre, lien};
  } catch (e) {
    await rembourserQuota(uid, "analyses");
    throw e;
  }
});

export const genererDocuments = onCall({...options, timeoutSeconds: 180}, async (req) => {
  const uid = uidDe(req);
  const data = (req.data ?? {}) as Donnees;
  const analyseId = texte(data.analyseId, 200);
  const templateId = texte(data.templateId, 40) || "cartouche";
  if (!analyseId) throw new HttpsError("invalid-argument", "Analyse manquante.");

  const db = admin.firestore();
  const userRef = db.collection("users").doc(uid);
  const analyseSnap = await userRef.collection("analyses").doc(analyseId).get();
  if (!analyseSnap.exists) throw new HttpsError("not-found", "Analyse introuvable. Relance l'analyse de l'offre.");
  const analyse = analyseSnap.data() as Donnees;

  await consommerQuota(uid, "generations");
  try {
    const profil = await chargerProfil(uid);
    const recherche = rechercheActive(profil, typeof data.rechercheId === "string" ? data.rechercheId : (analyse.rechercheId as string | null));
    const valides = idsValides(profil);
    const r = await appelerOutil(uid, "genererDocuments", {
      modele: MODELES.redaction,
      systeme: SYSTEME_REDACTION,
      outil: OUTIL_REDACTION,
      maxTokens: 5000,
      contenu: `<candidat>${nomComplet(profil)}</candidat>\n<profil>\n${formaterProfil(profil)}\n</profil>\n\n` +
        `<recherche_du_candidat>${decrireRecherche(recherche)}</recherche_du_candidat>\n\n` +
        `<offre poste="${s(analyse.poste)}" entreprise="${s(analyse.entreprise)}">\n${s(analyse.texteOffre)}\n</offre>\n\n` +
        `<analyse>Points forts : ${chaines(analyse.pointsForts).join(" / ")}\nCompétences demandées présentes : ${chaines(analyse.competencesTrouvees).join(", ")}\n` +
        `Compétences demandées absentes : ${chaines(analyse.competencesManquantes).join(", ") || "aucune"}</analyse>\n\nPrépare le CV et la lettre, puis appelle l'outil rendre_candidature.`,
    });

    const elements = objets(r.elements)
      .map((el) => ({refId: s(el.id), puces: chaines(el.puces).slice(0, 3)}))
      .filter((el) => valides.elements.has(el.refId))
      .filter((el, i, arr) => arr.findIndex((x) => x.refId === el.refId) === i)
      .map((el) => ({...el, type: valides.elements.get(el.refId), visible: true}));
    const competencesIds = chaines(r.competences).filter((id, i, arr) => valides.competences.has(id) && arr.indexOf(id) === i);
    const lettre = (r.lettre ?? {}) as Donnees;

    const typeContrat = s(recherche?.type) === "stage" ? "stage" : "alternance";
    const maintenant = admin.firestore.Timestamp.now();
    const candRef = userRef.collection("candidatures").doc();
    const batch = db.batch();
    batch.set(candRef, {
      entreprise: s(analyse.entreprise) || "Entreprise non précisée",
      poste: s(analyse.poste) || "Poste non précisé",
      type: typeContrat,
      lieu: s(((analyse.infos ?? {}) as Donnees).lieu),
      lien: s(analyse.lien),
      rechercheId: recherche?.id ?? null,
      source: "analyse",
      statut: "aPostuler",
      historique: [{id: `${Date.now().toString(36)}c`, statut: "aPostuler", date: maintenant, note: "", creation: true}],
      analyse: {
        id: analyseId,
        poste: s(analyse.poste), entreprise: s(analyse.entreprise), score: analyse.score ?? 0, domaine: s(analyse.domaine),
        notes: analyse.notes ?? [], bloquants: analyse.bloquants ?? [], competencesTrouvees: analyse.competencesTrouvees ?? [],
        competencesManquantes: analyse.competencesManquantes ?? [], pointsForts: analyse.pointsForts ?? [], infos: analyse.infos ?? {}, langue: s(analyse.langue) || "fr",
      },
      texteOffre: s(analyse.texteOffre),
      aDesDocuments: true,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    batch.set(candRef.collection("documents").doc("cv"), {
      templateId,
      titre: s(r.titre).slice(0, 100),
      disponibilite: "",
      accroche: s(r.accroche).slice(0, 500),
      elements,
      competencesIds,
      sectionsMasquees: [],
      modifieLe: admin.firestore.FieldValue.serverTimestamp(),
    });
    batch.set(candRef.collection("documents").doc("lm"), {
      objet: s(lettre.objet),
      destinataire: "",
      texte: s(lettre.texte),
      modifieLe: admin.firestore.FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return {candidatureId: candRef.id};
  } catch (e) {
    await rembourserQuota(uid, "generations");
    throw e;
  }
});

export const regenererLettre = onCall({...options, timeoutSeconds: 150}, async (req) => {
  const uid = uidDe(req);
  const data = (req.data ?? {}) as Donnees;
  const candidatureId = texte(data.candidatureId, 200);
  const ton = ["standard", "direct", "chaleureux"].includes(s(data.ton)) ? s(data.ton) : "standard";
  const longueur = ["courte", "standard", "longue"].includes(s(data.longueur)) ? s(data.longueur) : "standard";
  const ref = admin.firestore().collection("users").doc(uid).collection("candidatures").doc(candidatureId);
  const snap = await ref.get();
  if (!snap.exists) throw new HttpsError("not-found", "Candidature introuvable.");
  const c = snap.data() as Donnees;
  if (!s(c.texteOffre)) throw new HttpsError("failed-precondition", "Cette candidature n'a pas de texte d'offre : ajoute-le pour générer une lettre.");

  await consommerQuota(uid, "generations");
  try {
    const profil = await chargerProfil(uid);
    const recherche = rechercheActive(profil, c.rechercheId as string | null);
    const mots = longueur === "courte" ? "180 à 230 mots" : longueur === "longue" ? "330 à 400 mots" : "250 à 330 mots";
    const tonTexte = ton === "direct" ? "Ton direct et sobre, phrases courtes." : ton === "chaleureux" ? "Ton chaleureux mais professionnel." : "Ton professionnel standard.";
    const r = await appelerOutil(uid, "regenererLettre", {
      modele: MODELES.redaction,
      systeme: `${SYSTEME_REDACTION}\n\nPour cette demande, rédige uniquement la lettre. Longueur : ${mots}. ${tonTexte}`,
      outil: OUTIL_LETTRE,
      maxTokens: 2500,
      contenu: `<candidat>${nomComplet(profil)}</candidat>\n<profil>\n${formaterProfil(profil)}\n</profil>\n\n<recherche_du_candidat>${decrireRecherche(recherche)}</recherche_du_candidat>\n\n` +
        `<offre poste="${s(c.poste)}" entreprise="${s(c.entreprise)}">\n${s(c.texteOffre)}\n</offre>\n\nRédige la lettre et appelle l'outil rendre_lettre.`,
    });
    const lettre = {objet: s(r.objet), texte: s(r.texte)};
    await ref.collection("documents").doc("lm").set({...lettre, modifieLe: admin.firestore.FieldValue.serverTimestamp()}, {merge: true});
    return lettre;
  } catch (e) {
    await rembourserQuota(uid, "generations");
    throw e;
  }
});

export const decouperExperience = onCall({...options, timeoutSeconds: 60}, async (req) => {
  const uid = uidDe(req);
  const data = (req.data ?? {}) as Donnees;
  const brut = texte(data.texte, 6000);
  if (brut.length < 20) throw new HttpsError("invalid-argument", "Décris ton expérience en quelques phrases.");
  await consommerQuota(uid, "extractions");
  const r = await appelerOutil(uid, "decouperExperience", {
    modele: MODELES.extraction,
    systeme: SYSTEME_DECOUPAGE,
    outil: OUTIL_DECOUPAGE,
    maxTokens: 1500,
    temperature: 0,
    contenu: `Poste : ${texte(data.poste, 200) || "(non précisé)"}\n\n<texte>\n${brut}\n</texte>`,
  });
  return {missions: chaines(r.missions), realisations: chaines(r.realisations), outils: chaines(r.outils)};
});

export const importerCv = onCall({...options, timeoutSeconds: 180, memory: "1GiB"}, async (req) => {
  const uid = uidDe(req);
  const data = (req.data ?? {}) as Donnees;
  const pdf = typeof data.pdf === "string" ? data.pdf : "";
  if (!pdf) throw new HttpsError("invalid-argument", "Fichier manquant.");
  if (pdf.length * 0.75 > LIMITES.pdfMaxOctets) throw new HttpsError("invalid-argument", "Le fichier dépasse 5 Mo.");
  if (!pdf.startsWith("JVBER")) throw new HttpsError("invalid-argument", "Le fichier doit être un PDF.");
  await consommerQuota(uid, "extractions");
  return appelerOutil(uid, "importerCv", {
    modele: MODELES.redaction,
    systeme: SYSTEME_IMPORT,
    outil: OUTIL_IMPORT,
    maxTokens: 6000,
    temperature: 0,
    contenu: [
      {type: "document", source: {type: "base64", media_type: "application/pdf", data: pdf}},
      {type: "text", text: "Extrais le contenu de ce CV et appelle l'outil rendre_profil."},
    ],
  });
});

export const supprimerCompte = onCall({timeoutSeconds: 120}, async (req) => {
  const uid = uidDe(req);
  const db = admin.firestore();
  await detacherApprenti(uid);
  await quitterEquipe(uid);
  await db.recursiveDelete(db.collection("users").doc(uid));
  await admin.storage().bucket().deleteFiles({prefix: `profils/${uid}/`}).catch(() => undefined);
  const journal = await db.collection("journal_ia").where("uid", "==", uid).get();
  const batch = db.batch();
  journal.docs.forEach((d) => batch.delete(d.ref));
  await batch.commit();
  await admin.auth().deleteUser(uid);
  return {ok: true};
});

export {
  apercuInvitation, creerCodeInvitation, creerEspaceCfa, quitterCfa, rejoindreCfa, retirerMembre,
  surAnnonce, surInvite, surLecture, surMessage, surOffre, surSuppressionPromo, syncCandidature, syncCvEnvoye, syncProfil,
} from "./cfa";
