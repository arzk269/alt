import {lookup} from "node:dns/promises";
import {isIP} from "node:net";

import {HttpsError} from "firebase-functions/v2/https";

import {LIMITES} from "./config";

export interface OffreRecuperee {
  texte: string;
  titre?: string;
  entreprise?: string;
  lieu?: string;
}

function ipPrivee(ip: string): boolean {
  if (isIP(ip) === 6) {
    const v = ip.toLowerCase();
    return v === "::1" || v.startsWith("fc") || v.startsWith("fd") || v.startsWith("fe80") || v.startsWith("::ffff:127.") || v === "::";
  }
  const p = ip.split(".").map(Number);
  return p[0] === 10 || p[0] === 127 || p[0] === 0 || (p[0] === 169 && p[1] === 254) ||
    (p[0] === 172 && p[1] >= 16 && p[1] <= 31) || (p[0] === 192 && p[1] === 168) || (p[0] === 100 && p[1] >= 64 && p[1] <= 127);
}

async function verifierUrl(brute: string): Promise<URL> {
  let url: URL;
  try {
    url = new URL(brute.trim());
  } catch {
    throw new HttpsError("invalid-argument", "Ce lien n'est pas valide.");
  }
  if (url.protocol !== "https:" && url.protocol !== "http:") {
    throw new HttpsError("invalid-argument", "Seuls les liens http et https sont acceptés.");
  }
  const hote = url.hostname.toLowerCase();
  if (hote === "localhost" || hote.endsWith(".local") || hote.endsWith(".internal")) {
    throw new HttpsError("invalid-argument", "Ce lien n'est pas accessible.");
  }
  const adresses = isIP(hote) ? [{address: hote}] : await lookup(hote, {all: true}).catch(() => []);
  if (adresses.length === 0 || adresses.some((a) => ipPrivee(a.address))) {
    throw new HttpsError("invalid-argument", "Ce lien n'est pas accessible.");
  }
  return url;
}

const ENTITES: Record<string, string> = {
  "&nbsp;": " ", "&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"", "&#39;": "'", "&apos;": "'",
  "&eacute;": "é", "&egrave;": "è", "&ecirc;": "ê", "&agrave;": "à", "&acirc;": "â", "&ccedil;": "ç",
  "&ocirc;": "ô", "&ucirc;": "û", "&icirc;": "î", "&euro;": "€", "&rsquo;": "'", "&hellip;": "…",
};

function decoder(s: string): string {
  return s
    .replace(/&#(\d+);/g, (_, n) => String.fromCodePoint(Number(n)))
    .replace(/&#x([0-9a-f]+);/gi, (_, n) => String.fromCodePoint(parseInt(n, 16)))
    .replace(/&[a-z]+;/gi, (e) => ENTITES[e.toLowerCase()] ?? " ");
}

export function htmlVersTexte(html: string): string {
  return decoder(
    html
      .replace(/<(script|style|noscript|svg|nav|footer|header|form)[\s\S]*?<\/\1>/gi, " ")
      .replace(/<br\s*\/?>/gi, "\n")
      .replace(/<\/(p|div|li|h[1-6]|tr|section|article)>/gi, "\n")
      .replace(/<li[^>]*>/gi, "- ")
      .replace(/<[^>]+>/g, " "),
  )
    .replace(/[ \t\u00a0]+/g, " ")
    .replace(/\n\s*\n\s*/g, "\n\n")
    .trim();
}

interface JobPosting {
  "@type"?: string | string[];
  "title"?: string;
  "description"?: string;
  "hiringOrganization"?: {name?: string} | string;
  "jobLocation"?: unknown;
  "@graph"?: JobPosting[];
}

function trouverJobPosting(noeud: unknown): JobPosting | undefined {
  if (!noeud || typeof noeud !== "object") return undefined;
  if (Array.isArray(noeud)) {
    for (const n of noeud) {
      const r = trouverJobPosting(n);
      if (r) return r;
    }
    return undefined;
  }
  const o = noeud as JobPosting;
  const type = o["@type"];
  if (type === "JobPosting" || (Array.isArray(type) && type.includes("JobPosting"))) return o;
  if (o["@graph"]) return trouverJobPosting(o["@graph"]);
  return undefined;
}

function lieuDe(loc: unknown): string | undefined {
  const l = Array.isArray(loc) ? loc[0] : loc;
  if (!l || typeof l !== "object") return undefined;
  const adr = (l as {address?: {addressLocality?: string; addressRegion?: string}}).address;
  return adr?.addressLocality ?? adr?.addressRegion;
}

export async function recupererOffre(lien: string): Promise<OffreRecuperee> {
  const url = await verifierUrl(lien);
  const controleur = new AbortController();
  const minuteur = setTimeout(() => controleur.abort(), 12000);
  let html: string;
  try {
    const r = await fetch(url, {
      signal: controleur.signal,
      redirect: "follow",
      headers: {
        "User-Agent": "Mozilla/5.0 (compatible; JalonBot/1.0; +https://jalon.app)",
        "Accept": "text/html,application/xhtml+xml",
        "Accept-Language": "fr-FR,fr;q=0.9,en;q=0.6",
      },
    });
    if (!r.ok) throw new Error(String(r.status));
    const type = r.headers.get("content-type") ?? "";
    if (!type.includes("html") && !type.includes("text")) throw new Error("type");
    html = (await r.text()).slice(0, 2_000_000);
  } catch {
    throw new HttpsError("failed-precondition", "Impossible d'ouvrir cette page. Copie-colle plutôt le texte de l'offre.");
  } finally {
    clearTimeout(minuteur);
  }

  const scripts = [...html.matchAll(/<script[^>]+application\/ld\+json[^>]*>([\s\S]*?)<\/script>/gi)];
  for (const s of scripts) {
    try {
      const job = trouverJobPosting(JSON.parse(s[1].trim()));
      if (job?.description) {
        const org = typeof job.hiringOrganization === "string" ? job.hiringOrganization : job.hiringOrganization?.name;
        const texte = [job.title, org, lieuDe(job.jobLocation), htmlVersTexte(decoder(job.description))].filter(Boolean).join("\n\n");
        if (texte.length >= LIMITES.texteOffreMin) {
          return {texte: texte.slice(0, LIMITES.texteOffreMax), titre: job.title, entreprise: org, lieu: lieuDe(job.jobLocation)};
        }
      }
    } catch {
      continue;
    }
  }

  const corps = html.match(/<main[\s\S]*?<\/main>/i)?.[0] ?? html.match(/<body[\s\S]*?<\/body>/i)?.[0] ?? html;
  const texte = htmlVersTexte(corps);
  if (texte.length < LIMITES.texteOffreMin) {
    throw new HttpsError("failed-precondition", "Cette page ne contient pas le texte de l'offre (site protégé ou contenu chargé après coup). Copie-colle le texte de l'offre.");
  }
  return {texte: texte.slice(0, LIMITES.texteOffreMax)};
}
