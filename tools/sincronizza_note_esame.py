#!/usr/bin/env python3
"""Sincronizza le note del PowerPoint definitivo con Presentazione_orale.txt.

Uso dalla radice del repository:
    python tools/sincronizza_note_esame.py
    python tools/sincronizza_note_esame.py --check

Solo libreria standard Python. Mantiene identici tutti i contenuti interni
del PowerPoint tranne il corpo testuale delle note. Non rigenera le slide.
"""
import argparse
import copy
import io
import posixpath
import re
import zipfile
from pathlib import Path
from xml.etree import ElementTree as ET
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "presentation/Presentazione_orale.txt"
DECK = ROOT / "presentation/ristrutturata/Progetto_CR_Presentazione_ristrutturata.pptx"
COPY = ROOT / "Esame/Elaborati/Progetto_CR_Presentazione.pptx"
NS = {"p": "http://schemas.openxmlformats.org/presentationml/2006/main",
      "a": "http://schemas.openxmlformats.org/drawingml/2006/main",
      "r": "http://schemas.openxmlformats.org/officeDocument/2006/relationships",
      "rel": "http://schemas.openxmlformats.org/package/2006/relationships"}
PATTERN = re.compile(
    r"^SLIDE (\d+) — ([^\n]*)\nStudente: [^\n]*\nTempo previsto: [^\n]*\n"
    r"Testo da pronunciare:\n(.+?)(?=\n\n|\n*\Z)", re.M | re.S
)


def script():
    rows = [(int(n), title, body) for n, title, body in
            PATTERN.findall(SOURCE.read_text(encoding="utf-8"))]
    if [r[0] for r in rows] != list(range(1, 34)):
        raise ValueError("Attesi 33 testi numerati in sequenza")
    return rows


def related(zip_file, part, kind):
    """Trova le destinazioni secondo le relazioni OPC, non il numero del file."""
    path = posixpath.join(posixpath.dirname(part), "_rels",
                         posixpath.basename(part) + ".rels")
    root = ET.fromstring(zip_file.read(path))
    return {x.attrib["Id"]: posixpath.normpath(posixpath.join(
                posixpath.dirname(part), x.attrib["Target"]))
            for x in root if x.attrib["Type"].endswith("/" + kind)}


def slide_order(z):
    part = "ppt/presentation.xml"
    root = ET.fromstring(z.read(part))
    rels = related(z, part, "slide")
    return [rels[s.attrib["{" + NS["r"] + "}id"]]
            for s in root.findall("./p:sldIdLst/p:sldId", NS)]


def body_shape(xml):
    root = ET.fromstring(xml)
    shapes = [s for s in root.findall(".//p:sp", NS)
              if s.find("./p:nvSpPr/p:nvPr/p:ph[@type='body']", NS) is not None]
    if len(shapes) != 1:
        raise ValueError("Placeholder del corpo note assente o ambiguo")
    return shapes[0]


def note_text(xml):
    """Testo delle note: un paragrafo per riga."""
    paragraphs = body_shape(xml).findall("./p:txBody/a:p", NS)
    return "\n".join("".join(t.text or "" for t in p.findall(".//a:t", NS))
                     for p in paragraphs)


def replace_body(xml, text):
    # Non riserializzare il documento XML intero: preservare le estensioni OOXML.
    body_shape(xml)
    raw = xml.decode("utf-8")
    n = 0

    def replace_shape(match):
        nonlocal n
        shape = match.group()
        if not re.search(r'<p:ph\b[^>]*\btype="body"', shape):
            return shape
        # Un paragrafo delle note per ogni riga del discorso; la prima
        # riga (Relatore) in grassetto.
        paras = []
        for i, line in enumerate(text.split("\n")):
            bold = ' b="1"' if i == 0 else ''
            paras.append('<a:p><a:r><a:rPr lang="it-IT"' + bold +
                         ' dirty="0"/><a:t>' + escape(line) +
                         '</a:t></a:r></a:p>')
        new_body = ('<p:txBody><a:bodyPr/><a:lstStyle/>' + "".join(paras) +
                    '</p:txBody>')
        result, count = re.subn(r"<p:txBody>.*?</p:txBody>",
                                lambda _: new_body, shape, flags=re.S)
        if count != 1:
            raise ValueError("Corpo note non sostituibile univocamente")
        n += 1
        return result

    result = re.sub(r"<p:sp>.*?</p:sp>", replace_shape, raw, flags=re.S).encode("utf-8")
    if n != 1 or note_text(result) != text:
        raise ValueError("Verifica del nuovo testo delle note fallita")
    return result


def normalized(text):
    return " ".join(text.replace("’", "'").casefold().split())


def expected(z, rows):
    slides = slide_order(z)
    if len(slides) != len(rows):
        raise ValueError(f"PowerPoint: {len(slides)} slide; discorso: {len(rows)}")
    notes = {}
    for part, (n, title, body) in zip(slides, rows):
        # Controllo dell'ordine mediante il testo effettivo delle slide.
        root = ET.fromstring(z.read(part))
        full_text = normalized(" ".join(t.text or "" for t in root.findall(".//a:t", NS)))
        if n != 1 and normalized(title) not in full_text:
            raise ValueError(f"Titolo non corrispondente alla slide {n}: {title}")
        targets = list(related(z, part, "notesSlide").values())
        if len(targets) != 1 or targets[0] in notes:
            raise ValueError(f"Relazione note non univoca per slide {n}")
        notes[targets[0]] = body
    return notes


def verify(data, rows):
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        if z.testzip() is not None:
            raise ValueError("Archivio PowerPoint non integro")
        for path, body in expected(z, rows).items():
            if note_text(z.read(path)) != body:
                raise ValueError("Note non allineate: " + path)


def synchronize(data, rows):
    out = io.BytesIO()
    with zipfile.ZipFile(io.BytesIO(data)) as src:
        notes = expected(src, rows)
        with zipfile.ZipFile(out, "w") as dst:
            for info in src.infolist():
                original = src.read(info.filename)
                new = replace_body(original, notes[info.filename]) if info.filename in notes else original
                dst.writestr(copy.copy(info), new)
        result = out.getvalue()
        with zipfile.ZipFile(io.BytesIO(result)) as dst:
            assert src.namelist() == dst.namelist()
            for name in src.namelist():
                if name not in notes and src.read(name) != dst.read(name):
                    raise ValueError("Contenuto non-note modificato: " + name)
    verify(result, rows)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Verifica senza scrivere")
    args = parser.parse_args()
    rows = script()
    original = DECK.read_bytes()
    if args.check:
        verify(original, rows)
        if COPY.read_bytes() != original:
            raise ValueError("Le due copie del PowerPoint differiscono")
    else:
        updated = synchronize(original, rows)
        DECK.write_bytes(updated)
        COPY.write_bytes(updated)
        verify(COPY.read_bytes(), rows)
    print("PASS: 33 note conformi, copie identiche; 26 slide principali e 7 di approfondimento.")


if __name__ == "__main__":
    main()
