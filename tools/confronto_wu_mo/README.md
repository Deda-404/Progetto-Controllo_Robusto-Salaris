# Revisione dei pesi e della pianta generalizzata (04.12.2026)

## Versione proposta (cartella `completa/`)
- **Errore rispetto al riferimento**: e = r − q in tutte le sintesi e verifiche; il modello desiderato Mo è stato tolto. Dal solo r la mappa pesata è [We·S; Wu·K·S], la mixed sensitivity del corso.
- **Due fasi di sintesi** (`run_all('completa','semplice')` / `run_all('completa')`):
  - *semplice*: la pianta generalizzata ha il solo ingresso r (risultati in `Esame/Matlab/risultati/fase_semplice/`);
  - *completa*: ingressi esogeni w = [r; d; n], con y = q + Wn·n (risultati in `Esame/Matlab/risultati/`).
- **Verifica sulla mappa della sintesi**: NP, RS e RP usano la stessa mappa con cui è stata fatta la sintesi della fase: `Tzr_v1` (r → z, d = 0, n = 0) nella fase semplice, `Tzrdn_v1` ([r; d; n] → z) nella fase completa. Così γ/μ di sintesi e norma di verifica misurano la stessa cosa.
- **We(s) = (s/1.5 + 1)/(s + 0.05)**, forma wP del corso; NP impone |S| < 1/|We|:
  - As = ess = 0.05 ⇒ |S(0)| < 0.05, errore a regime ≤ 5% (prima 0.15, incoerente con la specifica);
  - ωB = 1 rad/s ⇒ Ts ≈ 4/ωB = 4 s < 5 s;
  - Ms = 1.5 ⇒ picco di |S| ≤ 1.5, GM ≥ 3 e PM ≥ 39° (prima Ms = 3).
- **Wu(s) = 0.003(s + 80)/(s/6 + 80)** (invariato), motivazione:
  - forma passa-alto bipropria del corso, limita |K·S|;
  - Wu(0) = 0.003: in bassa frequenza la coppia deve restare libera (gravità e disturbo d da compensare);
  - taglio a 80 rad/s = 2·ωn del drive (40 rad/s): oltre la banda dell'attuatore il comando non produce moto e amplifica solo il rumore;
  - Wu(∞) = 0.018 ⇒ |K·S| ≤ ~55 ad alta frequenza, cioè ≤ ~5 N m di comando rapido per un gradino di 5°;
  - Wu più grandi (studi `studio_*.csv`) fanno perdere NP a LQG e la stabilità del PID su alcuni impianti.
- **Wn = σy/rAmp = 0.01**: rumore encoder (0.05°) rapportato al gradino di riferimento (5°). Vincolo: con azione integrale T(0) = 1, quindi il rumore arriva sull'errore pesato con guadagno We(0)·Wn = Wn/As, che deve essere < 1. Con il precedente Wn = 0.1 si aveva 2: NP impossibile per qualunque controllore (γ ottimo di Hinf2 1.974). Costo: il rumore è pesato meno e il comando sotto rumore dei controllori μ sale a 8–10 N m di picco.
- **D–K come nel corso**: `musynOptions('Display','short','MixedMU','on','MaxIter',20)` dall'esercitazione `DK_Iteration_musyn`, senza controllore iniziale (D = I).
- **LFT ridotta, stesso modello**: m2 da 5 a 2 occorrenze (`simplify(...,'full')`), wn da 5 a 2 per drive (secondo ordine con wn raccolto). Senza questa riduzione la D–K su A da D = I si bloccava a μ = We(0) (controllore che non insegue); con la riduzione converge a μ < 1 in entrambe le fasi.
- **Wt** (peso su T) provato e non adottato: nessun miglioramento netto, γ di Hinf1 peggiore.

## File
- `completa/`, `semplice/`: comando sotto rumore, σmax(v→u), gradino; rosso = main (PR 61), blu = versione proposta.
- `riassunto_senza_mo.csv`: main e versione senza Mo del mattino del 04.12.2026 (We e Wn precedenti, D–K da Hinf1). La NP di main è calcolata con Mo (mappa di allora).
- `wu_forte/`, `riassunto_tre_versioni.csv`, `np_riferimento.csv`: prove precedenti con Mo (scartate).
