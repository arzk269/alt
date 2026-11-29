import {defineSecret} from "firebase-functions/params";

export const ANTHROPIC_API_KEY = defineSecret("ANTHROPIC_API_KEY");

export const REGION = "europe-west1";

export const MODELES = {
  analyse: "claude-haiku-5-5",
  redaction: "claude-sonnet-5-5",
  extraction: "claude-haiku-5-5",
} as const;

export const LIMITES = {
  analysesParMois: 30,
  generationsParMois: 30,
  extractionsParMois: 60,
  texteOffreMax: 15000,
  texteOffreMin: 200,
  pdfMaxOctets: 5 * 1024 * 1024,
} as const;
