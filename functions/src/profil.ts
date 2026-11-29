import * as admin from "firebase-admin";
import {HttpsError} from "firebase-functions/v2/https";

type Doc = Record<string, unknown>;

export interface ProfilComplet {
  uid: string;
  profil: Doc;
  formations: (Doc & {id: string})[];
  experiences: (Doc & {id: string})[];
  projets: (Doc & {id: string})[];
  engagements: (Doc & {id: string})[];
}

const s = (v: unknown): string => (typeof v === "string" ? v.trim() : "");
const liste = (v: unknown): string[] => (Array.isArray(v) ? v.filter((x): x is string => typeof x === "string" && x.trim() !== "") : []);
const objets = (v: unknown): Doc[] => (Array.isArray(v) ? v.filter((x): x is Doc => !!x && typeof x === "object") : []);

const MOIS = ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"];

function date(v: unknown): Date | undefined {
  if (v instanceof admin.firestore.Timestamp) return v.toDate();
  if (v && typeof v === "object" && "toDate" in v && typeof (v as {toDate: unknown}).toDate === "function") {
    return (v as {toDate: () => Date}).toDate();
  }
  return undefined;
}

function moisAnnee(v: unknown): string {
  const d = date(v);
  return d ? `${MOIS[d.getMonth()]} ${d.getFullYear()}` : "";
}

function periode(debut: unknown, fin: unknown, enCours: unknown): string {
  const a = moisAnnee(debut);
  if (!a) return "";
  if (enCours === true) return `${a} – aujourd'hui`;
  const b = moisAnnee(fin);
  return b && b !== a ? `${a} – ${b}` : a;
}

export async function chargerProfil(uid: string): Promise<ProfilComplet> {
  const db = admin.firestore();
  const ref = db.collection("users").doc(uid);
  const [p, f, e, pr, g] = await Promise.all([
    ref.get(),
    ref.collection("formations").get(),
    ref.collection("experiences").get(),
    ref.collection("projets").get(),
    ref.collection("engagements").get(),
  ]);
  if (!p.exists) throw new HttpsError("not-found", "Profil introuvable.");
  const map = (q: admin.firestore.QuerySnapshot) => q.docs.map((d) => ({id: d.id, ...d.data()}));
  return {uid, profil: p.data() ?? {}, formations: map(f), experiences: map(e), projets: map(pr), engagements: map(g)};
}

export function rechercheActive(p: ProfilComplet, rechercheId?: string | null): Doc | undefined {
  const recherches = objets(p.profil.recherches);
  return recherches.find((r) => r.id === rechercheId) ?? recherches.find((r) => r.active !== false);
}

export function decrireRecherche(r: Doc | undefined): string {
  if (!r) return "Non précisée.";
  const parts = [
    `type : ${s(r.type) === "stage" ? "stage" : "alternance"}`,
    s(r.intitule) && `poste visé : ${s(r.intitule)}`,
    typeof r.dureeMois === "number" && `durée : ${r.dureeMois} mois`,
    moisAnnee(r.dateDebut) && `début souhaité : ${moisAnnee(r.dateDebut)}`,
    s(r.rythme) && `rythme : ${s(r.rythme)}`,
    s(r.natureStage) && `nature du stage : ${s(r.natureStage)}`,
    s(r.niveau) && `niveau : ${s(r.niveau)}`,
    r.obligatoire === true && "stage obligatoire",
    liste(r.zones).length > 0 && `zones acceptées : ${liste(r.zones).join(", ")}`,
    r.teletravail === true && "ouvert au télétravail",
  ].filter(Boolean);
  return parts.join(" ; ");
}

export function formaterProfil(p: ProfilComplet): string {
  const pr = p.profil;
  const lignes: string[] = [];
  lignes.push(`<identite>\nTitre saisi par le candidat : ${s(pr.titre) || "(aucun)"}\nVille : ${s(pr.ville) || "(non précisée)"}\nAccroche saisie : ${s(pr.accroche) || "(aucune)"}\n</identite>`);

  lignes.push("<formations>");
  for (const f of p.formations) {
    lignes.push(`- [id=${f.id}] ${s(f.diplome)}${s(f.specialite) ? `, ${s(f.specialite)}` : ""} ; ${s(f.etablissement)} ${s(f.ville)} ; ${periode(f.dateDebut, f.dateFin, false)}` +
      `${f.enCours === true ? ` ; en cours ${s(f.anneeActuelle)}` : ""}${s(f.mention) ? ` ; mention ${s(f.mention)}` : ""}` +
      `${liste(f.modules).length ? ` ; modules : ${liste(f.modules).join(", ")}` : ""}`);
  }
  lignes.push("</formations>");

  lignes.push("<experiences>");
  for (const e of p.experiences) {
    lignes.push(`- [id=${e.id}] ${s(e.poste) || s(e.titre)} chez ${s(e.entreprise)} (${s(e.type)}) ; ${s(e.ville)} ; ${periode(e.dateDebut, e.dateFin, e.enCours)}${s(e.equipe) ? ` ; équipe : ${s(e.equipe)}` : ""}`);
    for (const m of liste(e.missions)) lignes.push(`    mission : ${m}`);
    for (const r of liste(e.realisations)) lignes.push(`    réalisation : ${r}`);
    if (liste(e.outils).length) lignes.push(`    outils : ${liste(e.outils).join(", ")}`);
    if (!liste(e.missions).length && s(e.contexte)) lignes.push(`    description : ${s(e.contexte)}`);
  }
  lignes.push("</experiences>");

  lignes.push("<projets>");
  for (const pj of p.projets) {
    lignes.push(`- [id=${pj.id}] ${s(pj.titre)} (${s(pj.cadre) || "projet"}${typeof pj.tailleEquipe === "number" ? `, équipe de ${pj.tailleEquipe}` : ""}${s(pj.role) ? `, rôle : ${s(pj.role)}` : ""}) ; ${periode(pj.dateDebut, pj.dateFin, false)}`);
    if (s(pj.description) || s(pj.contexte)) lignes.push(`    description : ${s(pj.description) || s(pj.contexte)}`);
    for (const r of [...liste(pj.resultats), ...(s(pj.resultat) ? [s(pj.resultat)] : [])]) lignes.push(`    résultat : ${r}`);
    if (liste(pj.outils).length) lignes.push(`    outils : ${liste(pj.outils).join(", ")}`);
  }
  lignes.push("</projets>");

  lignes.push("<engagements>");
  for (const g of p.engagements) {
    lignes.push(`- [id=${g.id}] ${s(g.role)} ; ${s(g.structure)} ; ${periode(g.dateDebut, g.dateFin, g.enCours)}${s(g.description) ? ` ; ${s(g.description)}` : ""}`);
  }
  lignes.push("</engagements>");

  lignes.push("<competences>");
  for (const c of objets(pr.competences)) {
    lignes.push(`- [id=${s(c.id)}] ${s(c.nom)} (${s(c.categorie) === "savoirFaire" ? "savoir-faire" : "logiciel"}${s(c.domaine) ? `, ${s(c.domaine)}` : ""}${s(c.niveau) ? `, niveau ${s(c.niveau)}` : ""})`);
  }
  lignes.push("</competences>");

  const langues = objets(pr.langues).map((l) => `${s(l.nom)} ${s(l.niveau)}${s(l.test) ? ` (${s(l.test)})` : ""}`);
  lignes.push(`<langues>${langues.join(" ; ") || "(aucune)"}</langues>`);
  const certifs = objets(pr.certifications).map((c) => s(c.nom));
  lignes.push(`<certifications>${certifs.join(" ; ") || "(aucune)"}</certifications>`);
  lignes.push(`<permis>${liste(pr.permis).join(", ") || "(aucun)"}${pr.vehicule === true ? ", véhiculé" : ""}</permis>`);
  return lignes.join("\n");
}

export function idsValides(p: ProfilComplet): {elements: Map<string, "experience" | "projet" | "engagement">; competences: Set<string>} {
  const elements = new Map<string, "experience" | "projet" | "engagement">();
  p.experiences.forEach((e) => elements.set(e.id, "experience"));
  p.projets.forEach((e) => elements.set(e.id, "projet"));
  p.engagements.forEach((e) => elements.set(e.id, "engagement"));
  const competences = new Set(objets(p.profil.competences).map((c) => s(c.id)).filter(Boolean));
  return {elements, competences};
}

export function nomComplet(p: ProfilComplet): string {
  return `${s(p.profil.prenom)} ${s(p.profil.nom)}`.trim();
}
