# Progetto di Controllo Robusto: manipolatore 2R con attuatori SEA

Alessio de Dato e Valerio Rebechi. Corso di Controllo Robusto, prof. Salaris, Traccia n. 2.

La cartella contiene tutto il materiale d'esame ed è autonoma: non servono la repository, Python o variabili già presenti nel Workspace.

```
Esame/
├── Elaborati/   relazione e presentazione
├── Matlab/      script di progetto e analisi, funzioni condivise, test, risultati
└── Simulink/    gli 8 modelli Simulink e le funzioni usate dai loro blocchi
```

## Come si usa

1. In MATLAB selezionare `Esame/Matlab` come *Current Folder* e scrivere `run_all` (modalità rapida, pochi minuti; log in `risultati/esecuzione_rapida.txt`).
2. `run_all('completa')` rigenera davvero tutto, comprese le due D–K e i 20 collaudi di esecuzione Simulink (circa 35 minuti in R2026a).
3. Test unitari: `runtests('test/seaFinaleTest.m')` dalla stessa cartella.
4. Ogni modello in `Simulink/` si apre e si avvia con *Run*: la callback `InitFcn` carica da sola modello e controllori da `Matlab/risultati/`. Le cartelle `Matlab` e `Simulink` devono restare affiancate.

Toolbox richiesti: Control System, Robust Control, Simulink; per `LQG_linear_sim.slx` anche DSP System Toolbox. Release usata: MATLAB R2026a (gli SLX si aprono in R2026a e successive). In caso di conflitti col path personale: `restoredefaultpath; rehash toolboxcache`.

## Elaborati

| File | Contenuto |
|---|---|
| `Progetto_CR_Relazione_finale.pdf` | Relazione finale: modello, incertezze, sintesi LQG/LQGI, H∞, µ (D–K), validazione lineare/non lineare e confronto. |
| `Progetto_CR_Presentazione.pptx` | Presentazione d'esame (PowerPoint), con le slide di appendice in fondo. |
| `Progetto_CR_Presentazione.pdf` | La stessa presentazione in PDF. |

## Matlab

| File | Contenuto |
|---|---|
| `run_all.m` | Esegue tutti gli script in ordine (modalità `rapida` o `completa`), ognuno in un Workspace separato, poi le verifiche. |
| `parametri_sea.m` | Unica configurazione del progetto: parametri fisici, incertezze, pesi, specifiche, griglie e seed. |
| `modello_sea.m` | Equilibrio, linearizzazione, drive con ritardo di Padé e pianta nominale a 14 stati (Capitoli 2–4). |
| `incertezze_attuatori.m` | Famiglie di incertezza A (parametrica) e B (massa + dinamiche additive), LFT, peso WI e dieci impianti campione (Capitolo 5). |
| `progetto_lqg_lqgi.m` | Sintesi LQG (LQR + filtro di Kalman + prefiltro) e LQGI con azione integrale (Capitolo 7). |
| `progetto_hinf_tre_controllori.m` | Sintesi H∞: mixsyn/hinfsyn 1-DoF, hinfsyn 2-DoF e PID strutturato con hinfstruct (Capitolo 8). |
| `progetto_mu.m` | Due D–K con `musyn` (opzioni del corso: µ misto, al più 20 iterazioni, partenza da D = I) e µ-analysis NS/NP/RS/RP dei controllori H∞ e D–K (punti 2–4), sulla mappa della fase corrente (Capitoli 9, 12 e 13). |
| `confronto_ras.m` | Confronto sui dieci impianti comuni, rumore encoder, prove non lineari e regione di attrazione (Capitoli 10–12). |

**`supporto/`** (funzioni condivise dagli script)

| File | Contenuto |
|---|---|
| `matrici_sea.m` | Matrici del manipolatore: inerzia M, Coriolis C, gravità G, rigidezze Kg. |
| `dinamica_sea.m` | Equazioni non lineari del manipolatore con giunti elastici. |
| `interconnessione_sea.m` | Pianta generalizzata comune (errore e = r − q, pesi We e Wu, nella fase completa anche d e rumore y = q + Wn·n) usata per H∞, PID e D–K. |
| `controllori_sea.m` | Carica l'elenco dei sette controllori finali dai MAT in `risultati/`. |
| `postanalisi_sea.m` | Calcolo di stabilità e prestazioni nominali e robuste (NS/NP/RS/RP). |
| `simula_sea.m` | Simulatore non lineare in anello chiuso, usato per prove temporali e RAS. |
| `rumore_continuo_sea.m` | Simulazione del rumore encoder campionato (ZOH) con picchi tra un campione e l'altro. |
| `stessi_controllori.m` | Controlla che i risultati salvati appartengano agli stessi controllori correnti. |

**`test/`**

| File | Contenuto |
|---|---|
| `seaFinaleTest.m` | 5 test unitari: equilibrio, Jacobiano, massa m2, coerenza energetica, ricostruzione famiglie A/B. |
| `verifica_sea.m` | 8 controlli scientifici eseguiti alla fine di `run_all`; esiti in `risultati/verifiche.csv`. |

**`risultati/`** (dati prodotti dagli script e citati nella relazione; la modalità rapida carica da qui le sintesi più lunghe)

| File | Contenuto |
|---|---|
| `modello.mat` | Modello nominale linearizzato e parametri fisici (da `modello_sea`). |
| `incertezze.mat` | Piante incerte A/B, peso WI e parametri dei dieci impianti (da `incertezze_attuatori`). |
| `lqg.mat`, `lqgi.mat` | Guadagni e filtri dei controllori LQG e LQGI. |
| `sintesi_hinf.mat` | Controllori Hinf1, Hinf2 e PID. |
| `sintesi_mu.mat` | Controllori Mu_A e Mu_B ottenuti con la D–K. |
| `confronto_robusto_r.mat`, `.csv` | Esiti NS/NP/RS/RP dei cinque controllori sottoposti alla µ-analysis (Hinf1, Hinf2, PID, Mu_A, Mu_B) sulle famiglie A e B. |
| `ras.mat`, `ras.csv` | Traiettorie ed esiti delle 336 prove di regione di attrazione (48 per controllore). |
| `candidati_massa.csv` | Confronto dei valori di massa m2 considerati per il link 2. |
| `sensibilita_attuatori.csv` | Effetto delle variazioni di ωn e del ritardo del drive sulla risposta. |
| `candidati_ritardo.csv` | Tolleranze del ritardo e scarto additivo/di fase corrispondente. |
| `forme_incertezza.csv` | Confronto tra le forme di incertezza (stabilità, propria, norma). |
| `ordini_peso.csv` | Scelta dell'ordine del peso d'incertezza WI. |
| `parametri_dieci_impianti.csv` | Parametri (ωn, ritardo, m2) dei dieci impianti campione. |
| `kalman.csv` | Sensibilità del filtro di Kalman alla varianza di rumore assunta. |
| `hinf.csv` | Ordine, stabilità nominale e norma dei tre controllori H∞/PID. |
| `dk_1.csv`, `dk_2.csv` | Picco di µ e ordine a ogni iterazione D–K, per le famiglie A e B. |
| `dieci_impianti.csv` | Metriche temporali (assestamento, sovraelongazione, errore, cross-coupling) sui dieci impianti. |
| `rumore.csv` | Effetto del rumore encoder su comando e posizione per ogni controllore. |
| `nonlineare.csv`, `massa_nonlineare.csv` | Prove sul modello non lineare: tracking, disturbo e variazione di m2. |
| `simulink.csv` | Esito dei 20 collaudi di esecuzione dei modelli Simulink (2 s, stati e Scope finiti). PASS non certifica stabilità né specifiche: la colonna `massimoScope` arriva oltre 10⁶ N m per Mu_B nella fase semplice. |
| `verifiche.csv`, `riassunto_numerico.json` | Esito degli 8 controlli scientifici e riepilogo dei numeri principali. |
| `esecuzione_fase1.txt`, `esecuzione_fase2.txt` | Log della campagna completa del 30.11.2026 (MATLAB R2026a). |
| `esecuzione_rapida.txt` | Log dell'ultima esecuzione di `run_all` in modalità rapida. |
| `*.png` | Figure della relazione (modello, incertezze, LQG, H∞, robustezza, dieci impianti, RAS). |

## Simulink

| File | Contenuto |
|---|---|
| `LQG_linear_sim.slx`, `LQG_nonlinear_sim.slx` | Controllore LQG su modello lineare e su modello non lineare del manipolatore. |
| `LQGI_linear_sim.slx`, `LQGI_nonlinear_sim.slx` | Controllore LQG con integratore, lineare e non lineare. |
| `Hinf_linear_sim.slx`, `Hinf_nonlinear_sim.slx` | Controllori H∞, lineare e non lineare. |
| `mu_linear_sim.slx`, `mu_nonlinear_sim.slx` | Controllore µ ottenuto con la D–K (Mu_A), lineare e non lineare. |
| `collaudo_simulink.m` | Chiamato dalla callback degli SLX per caricare i dati; senza argomenti esegue i 20 collaudi. |
| `supporto/sea_link_inertia.m`, `sea_coriolis.m`, `sea_gravity.m`, `sea_elastic_torque.m` | Termini della dinamica non lineare usati dai blocchi MATLAB Function. |
