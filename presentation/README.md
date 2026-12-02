# Presentazione d'esame — fonti e sincronizzazione

- **[Presentazione_orale.txt](Presentazione_orale.txt)**: testo ufficiale da studiare, nell'ordine effettivo delle 31 slide del PowerPoint ristrutturato. Le prime 25 (titolo e ringraziamenti inclusi) costituiscono il percorso principale; le ultime 6 sono approfondimenti da usare su richiesta.
- **[OUTLINE_AND_TIMING.md](OUTLINE_AND_TIMING.md)**: ripartizione degli interventi e stima della durata.
- **[PowerPoint ristrutturato](ristrutturata/Progetto_CR_Presentazione_ristrutturata.pptx)** e copia in `Esame/Elaborati`: le note del relatore riproducono esattamente il testo da pronunciare del TXT. Le slide, le figure e i risultati numerici non sono stati modificati.
- I file `ristrutturata/Discorso_presentazione.docx` e `ristrutturata/Discorso_presentazione.pdf` sono copie del discorso precedente: non sono la fonte aggiornata per la preparazione orale.
- `main.tex` e `archivio/Presentazione_orale_beamer_23.txt` appartengono alla precedente versione Beamer, riproducibile con `tools/costruisci_pptx.py`.

## Aggiornamenti futuri delle note

Dalla radice del repository, dopo aver modificato il testo ufficiale:

```bash
python tools/sincronizza_note_esame.py
python tools/sincronizza_note_esame.py --check
```

Lo script usa solo la libreria standard Python, verifica l'ordine delle slide tramite le relazioni e i titoli effettivi del PowerPoint, controlla il contenuto delle 31 note e l'identità delle due copie. Non richiede una nuova compilazione delle slide né una nuova esecuzione MATLAB.

La stima temporale è indicativa: verificare la durata con una prova orale cronometrata.
