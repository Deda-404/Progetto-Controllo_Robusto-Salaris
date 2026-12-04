# Confronto della correzione di Wu e Mo (04.12.2026)

- main: Wu=0.003(s+80)/(s/6+80), Mo=9/(s+3)² (campagna del 30.11).
- Wu forte (scartato, `wu_forte/`): Wu=0.05((s+20)/(s/100+20))², Mo=2.25/(s+1.5)².
- Wu intermedio (questa cartella, campagna R2026a del 04.12): Wu=0.03(s+20)/(s/100+20), Mo=2.25/(s+1.5)².

File (prima = main, dopo = versione della cartella):
- `rumore_comando_prima_dopo.png`: comando u1 sotto rumore encoder (σ 0.05°, ZOH 2 ms).
- `guadagno_rumore_comando.png`: σmax(v→u) in frequenza.
- `gradino_prima_dopo.png`: gradino nominale di 5° su r1, q1 e u1.
- `tracce_rumore.csv`; `riassunto_tre_versioni.csv` (rumore, NP, RS, RP, dieci impianti, RAS per le tre versioni).

Generati da `tools/confronto_wu_mo.m`; studi dei candidati in `Esame/Matlab/risultati/studio_wu_mo*.csv`.
