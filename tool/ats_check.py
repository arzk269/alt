"""Vérifie que les PDF de CV générés sont correctement lus par trois extracteurs de texte."""
import json
import re
import subprocess
import sys
from pathlib import Path

from pdfminer.high_level import extract_text as pdfminer_text
from pypdf import PdfReader

dossier = Path(sys.argv[1] if len(sys.argv) > 1 else "build/test_pdfs")
attendu = json.loads((dossier / "attendu.json").read_text())
erreurs = []

for pdf in sorted(dossier.glob("CV_*.pdf")):
    pages = len(PdfReader(str(pdf)).pages)
    if pages != 1:
        erreurs.append(f"{pdf.name}: {pages} pages au lieu de 1")
    textes = {
        "pdftotext": subprocess.run(["pdftotext", str(pdf), "-"], capture_output=True, text=True).stdout,
        "pdfminer": pdfminer_text(str(pdf)),
        "pypdf": "\n".join(p.extract_text() for p in PdfReader(str(pdf)).pages),
    }
    for outil, texte in textes.items():
        plat = re.sub(r"\s+", " ", texte)
        bas = plat.lower()
        for m in attendu["obligatoires"]:
            if m.lower() not in bas:
                erreurs.append(f"{pdf.name} [{outil}] absent : {m}")
        if any(0xFB00 <= ord(c) <= 0xFB06 for c in texte):
            erreurs.append(f"{pdf.name} [{outil}] ligature trouvée")
        espacees = re.findall(r"(?:\b\w ){5,}\w\b", plat)
        if espacees:
            erreurs.append(f"{pdf.name} [{outil}] lettres espacées : {espacees[:2]}")
        if bas.find(attendu["nom"].split()[0].lower()) > 40:
            erreurs.append(f"{pdf.name} [{outil}] le nom n'est pas en tête du texte")
        for bloc in attendu["blocs"]:
            t0 = plat.find(bloc[0])
            idx = [t0] + [plat.find(x, max(t0 - 200, 0)) for x in bloc[1:]]
            if min(idx) < 0 or max(idx) - min(idx) > 200:
                erreurs.append(f"{pdf.name} [{outil}] bloc dispersé : {bloc[0]}")
    print(f"{pdf.name}: {pages} page(s), contrôlé")

if erreurs:
    print("\n".join(erreurs))
    sys.exit(1)
print("Tous les CV passent le contrôle ATS.")
