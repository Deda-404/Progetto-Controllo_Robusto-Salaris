# Controllo robusto di un manipolatore planare 2R con attuatori elastici (SEA)

Alessio de Dato e Valerio Rebechi · Corso di Controllo Robusto, prof. Salaris · Traccia n. 2 · Dicembre 2026

La cartella contiene relazione, presentazione, codice MATLAB e modelli Simulink. È autonoma: non servono altri file né variabili già presenti nel Workspace.

```
Esame/
├── README.md     questo file
├── Elaborati/    relazione e presentazione
├── Matlab/       script di progetto, funzioni, test e risultati
└── Simulink/     gli 8 modelli Simulink e le funzioni dei loro blocchi
```

## Come si usa

1. In MATLAB (R2026a o successiva) scegliere `Esame/Matlab` come Current Folder e scrivere `run_all`: ricarica i risultati salvati e ripete le analisi veloci (pochi minuti).
2. `run_all('completa','semplice')` e `run_all('completa','completa')` rifanno da zero le due fasi, comprese D–K, RAS e collaudi Simulink (circa 32 minuti ciascuna in R2026a).
3. Ogni modello in `Simulink/` si apre e si avvia con Run: carica da solo modello e controllori. Le cartelle `Matlab` e `Simulink` devono restare affiancate.

Toolbox richiesti: Control System, Robust Control e Simulink; DSP System Toolbox solo per `LQG_linear_sim.slx`.

## Elaborati

- `Progetto_CR_Relazione_finale.pdf`: relazione completa con modello, incertezze, sintesi LQG/LQGI, H∞ e D–K, µ-analysis, simulazioni e confronto finale.
- `Progetto_CR_Presentazione.pptx`: presentazione d'esame; le ultime tre slide sono nascoste e servono come appendice per le domande.
- `Progetto_CR_Presentazione.pdf`: la stessa presentazione in PDF, senza le slide nascoste.

## Matlab: script principali, nell'ordine in cui li lancia `run_all`

- `run_all.m`: esegue tutti gli script in ordine, ognuno in un Workspace pulito, poi le verifiche; il log va in `risultati/`.
- `parametri_sea.m`: unico file di configurazione (parametri fisici, incertezze, pesi, specifiche, griglie di tempo, RAS e seed).
- `modello_sea.m`: equilibrio verticale, linearizzazione e pianta nominale a 14 stati con drive e ritardo di Padé (capitoli 2–4).
- `incertezze_attuatori.m`: modelli d'incertezza A (parametrico) e B (additivo sui drive), peso W_A e dieci impianti campione (capitolo 5).
- `progetto_lqg_lqgi.m`: sintesi LQG (LQR, filtro di Kalman e prefiltro) e LQGI con azione integrale (capitolo 7).
- `progetto_hinf_tre_controllori.m`: H∞ con mixsyn e hinfsyn a un grado di libertà, hinfsyn a due gradi e PID con hinfstruct (capitolo 8).
- `progetto_mu.m`: due D–K con musyn (su A e su B) e µ-analysis NS/NP/RS/RP dei controllori H∞ e D–K (capitoli 9, 12 e 13).
- `confronto_ras.m`: dieci impianti campione, rumore encoder, prove non lineari e regione di attrazione empirica (capitoli 10–12).

### Matlab/supporto: funzioni usate dagli script

- `matrici_sea.m`: matrici del manipolatore (inerzia M, Coriolis C, gravità G e rigidezze).
- `dinamica_sea.m`: equazioni non lineari di link e motori collegati dalle molle.
- `interconnessione_sea.m`: pianta generalizzata comune a H∞, PID e D–K (errore r − q, pesi We e Wu; nella fase completa anche disturbo e rumore).
- `controllori_sea.m`: carica i sette controllori finali da `risultati/`.
- `postanalisi_sea.m`: stabilità e prestazione nominali e robuste (NS, NP, RS, RP) di ciascun controllore.
- `simula_sea.m`: simulatore non lineare ad anello chiuso usato per le prove temporali e per la RAS.
- `rumore_continuo_sea.m`: rumore encoder campionato, con i picchi di comando fra un campione e l'altro.
- `stessi_controllori.m`: controlla che i risultati salvati appartengano ai controllori correnti.

### Matlab/test

- `seaFinaleTest.m`: 5 test unitari (equilibrio, Jacobiano, massa m2, energia, ricostruzione A/B); si lancia con `runtests('test/seaFinaleTest.m')`.
- `verifica_sea.m`: 8 controlli eseguiti alla fine di `run_all`; gli esiti vanno in `risultati/verifiche.csv`.

### Matlab/risultati: dati e figure citati nella relazione

`risultati/` contiene la fase completa (sintesi con riferimento, disturbo e rumore); `risultati/fase_semplice/` la fase semplice (solo riferimento), con gli stessi nomi di file.

- `modello.mat`, `incertezze.mat`: modello linearizzato, parametri fisici, piante incerte A e B e dieci impianti campione.
- `lqg.mat`, `lqgi.mat`, `sintesi_hinf.mat`, `sintesi_mu.mat`: i sette controllori (LQG, LQGI, Hinf1, Hinf2, PID, Mu_A, Mu_B).
- `confronto_robusto_r.mat`, `confronto_robusto_r.csv`: margini NS/NP/RS/RP dei controllori H∞ e D–K sui modelli A e B (punto 4 della traccia).
- `dk_1.csv`, `dk_2.csv`: picco di µ e ordine del controllore a ogni passo delle D–K su A e su B.
- `dieci_impianti.csv`, `parametri_dieci_impianti.csv`: stabilità e metriche temporali sui dieci impianti campione e loro parametri.
- `rumore.csv`: comando e posizione sotto rumore encoder per ogni controllore.
- `nonlineare.csv`, `massa_nonlineare.csv`: prove sul modello non lineare (gradino, coppia di disturbo, massa m2 agli estremi).
- `ras.mat`, `ras.csv`: regione di attrazione, 48 partenze per controllore (4 raggi × 12 direzioni, 60 s), con esito e tempo di rientro.
- `simulink.csv`: esito dei 20 collaudi di esecuzione dei modelli Simulink (2 s con segnali finiti; non certifica le specifiche).
- `hinf.csv`, `kalman.csv`: norme e ordini dei controllori H∞; effetto della covarianza di rumore sul filtro di Kalman.
- `candidati_massa.csv`, `candidati_ritardo.csv`, `sensibilita_attuatori.csv`, `forme_incertezza.csv`, `ordini_peso.csv`: studi che motivano le scelte d'incertezza (capitolo 5).
- `verifiche.csv`, `riassunto_numerico.json`: esito degli 8 controlli finali e riepilogo dei numeri principali.
- `esecuzione_completa.txt`, `esecuzione_rapida.txt`: log MATLAB della campagna completa (12.12.2026) e dell'ultima esecuzione rapida.
- `*.png`: figure della relazione (modello, incertezze, LQG, H∞, robustezza, dieci impianti, RAS).

## Simulink

- `LQG_linear_sim.slx`, `LQG_nonlinear_sim.slx`: LQG sul modello linearizzato e sul modello non lineare del manipolatore.
- `LQGI_linear_sim.slx`, `LQGI_nonlinear_sim.slx`: LQG con integratore, lineare e non lineare.
- `Hinf_linear_sim.slx`, `Hinf_nonlinear_sim.slx`: i tre controllori H∞ (Hinf1, Hinf2 e PID) affiancati, lineare e non lineare.
- `mu_linear_sim.slx`, `mu_nonlinear_sim.slx`: controllore ottenuto con la D–K (Mu_A), lineare e non lineare.
- `collaudo_simulink.m`: chiamato dai modelli all'apertura per caricare dati e controllori; senza argomenti esegue i 20 collaudi.
- `supporto/`: termini della dinamica non lineare usati dai blocchi MATLAB Function (inerzia, Coriolis, gravità, coppia elastica).
