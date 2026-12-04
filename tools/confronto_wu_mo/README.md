# Confronto prima/dopo la correzione di Wu e Mo (04.12.2026)

Prima: Wu=0.003(s+80)/(s/6+80), Mo=9/(s+3)² (main, campagna del 30.11).
Dopo: Wu=0.05((s+20)/(s/100+20))², Mo=2.25/(s+1.5)² (campagna completa R2026a del 04.12).

- `rumore_comando_prima_dopo.png`: comando u1 sotto rumore encoder (σ 0.05°, ZOH 2 ms).
- `guadagno_rumore_comando.png`: σmax(v→u) in frequenza.
- `gradino_prima_dopo.png`: gradino nominale di 5° su r1, q1 e u1.
- `tracce_rumore.csv`, `riassunto_prima_dopo.csv`: numeri (rumore, NP, RS, RP, dieci impianti, RAS).

Generati da `tools/confronto_wu_mo.m` e dai CSV di `Esame/Matlab/risultati` (prima: `origin/main`).
