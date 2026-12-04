# Revisione dei pesi e della pianta generalizzata (04.12.2026)

## Versione proposta (cartella `completa/`)
- **Errore rispetto al riferimento**: e = r − q in tutte le sintesi e verifiche; il modello desiderato Mo è stato tolto. Dal solo r la mappa pesata è [We·S; Wu·K·S], la mixed sensitivity del corso; NP ⇔ ‖Tzr‖∞ < 1 con d = 0 e rumore = 0.
- **Due fasi di sintesi** (`run_all('completa','semplice')` / `run_all('completa')`):
  - *semplice*: la pianta generalizzata ha il solo ingresso r (risultati in `Esame/Matlab/risultati/fase_semplice/`);
  - *completa*: ingressi esogeni w = [r; d; n], con y = q + Wn·n (risultati in `Esame/Matlab/risultati/`).
- **We(s) = (s/3 + 1)/(s + 0.15)**: stessa forma e stessi guadagni (We(0)=6.67 ⇒ errore statico ≤ 15%, We(∞)=1/3), banda portata da 2 a 1 rad/s per coerenza con Ts = 5 s (Ts ≈ 4/ωB).
- **Wu(s) = 0.003(s + 80)/(s/6 + 80)** (invariato), motivazione:
  - forma passa-alto bipropria del corso, limita |K·S|;
  - Wu(0) = 0.003: in bassa frequenza la coppia deve restare libera (gravità e disturbo d da compensare);
  - taglio a 80 rad/s = 2·ωn del drive (40 rad/s): oltre la banda dell'attuatore il comando non produce moto e amplifica solo il rumore;
  - Wu(∞) = 0.018 ⇒ |K·S| ≤ ~55 ad alta frequenza, cioè ≤ ~5 N m di comando rapido per un gradino di 5°;
  - con il rumore nella sintesi il canale n → u = −K·S·Wn è già pesato da Wu: Wu più grandi (studi `studio_*.csv`) non riducono utilmente il rumore e fanno perdere NP a LQG (33–100) e la stabilità del PID su alcuni impianti.
- **Wn = 0.1**: il rumore entra nella sintesi con peso costante; con Wn = 0.01 il canale è quasi assente (Hinf2 instabile su 6–7 impianti su 10), con Wn = 1 il PID perde NP (γ 6.7).
- **Wt** (peso su T) provato e non adottato: nessun miglioramento netto, γ di Hinf1 peggiore.

## File
- `completa/`, `semplice/`: comando sotto rumore, σmax(v→u), gradino; rosso = main (PR 61), blu = versione proposta.
- `riassunto_senza_mo.csv`: main, fase semplice, fase completa (rumore, NP, RS, RP, dieci impianti, RAS). La NP di main è calcolata con Mo (mappa di allora).
- `wu_forte/`, `riassunto_tre_versioni.csv`, `np_riferimento.csv`: prove precedenti con Mo (scartate).
