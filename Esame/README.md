# Controllo robusto di un manipolatore planare 2R con attuatori elastici (SEA)

Alessio de Dato e Valerio Rebechi · Corso di Controllo Robusto, prof. Salaris · Traccia n. 2 · 16.12.2026

Gentile professore, in questa cartella trova tutto il materiale del nostro progetto: la relazione, la presentazione, il codice MATLAB e i modelli Simulink. La cartella funziona da sola: non servono altri file né variabili già caricate nel Workspace.

```
Esame/
├── README.md     questo file
├── Elaborati/    relazione e presentazione
├── Matlab/       script del progetto, funzioni di supporto, test e risultati
└── Simulink/     gli 8 modelli Simulink e le funzioni usate dai loro blocchi
```

## Come provare il progetto

1. In MATLAB (R2026a o successiva) basta selezionare `Esame/Matlab` come Current Folder e scrivere `run_all`. In pochi minuti ricarica i risultati che abbiamo salvato e ripete le analisi più veloci.
2. Per rifare tutto da zero, comprese le D–K, la RAS e i collaudi Simulink, si usano `run_all('completa','semplice')` e `run_all('completa','completa')`. Sul nostro PC ciascuna richiede circa 32 minuti.
3. I modelli in `Simulink/` si aprono e si avviano direttamente con Run, perché caricano da soli modello e controllori. Per questo le cartelle `Matlab` e `Simulink` devono restare una accanto all'altra.

Servono i toolbox Control System, Robust Control e Simulink; il DSP System Toolbox serve solo per `LQG_linear_sim.slx`.

## Elaborati

- `Progetto_CR_Relazione_finale.pdf`: la relazione completa, dal modello e dalle incertezze fino alla sintesi dei controllori, alla µ-analysis e al confronto finale.
- `Progetto_CR_Presentazione.pptx`: la presentazione che porteremo all'esame. Le ultime tre slide sono nascoste: le teniamo come appendice per eventuali domande.
- `Progetto_CR_Presentazione.pdf`: la stessa presentazione in PDF, senza le slide nascoste.

## Matlab: gli script principali, nell'ordine in cui li lancia `run_all`

- `run_all.m`: lancia tutti gli script uno dopo l'altro, ognuno con il Workspace pulito, e alla fine esegue le verifiche. Il log finisce in `risultati/`.
- `parametri_sea.m`: l'unico file di configurazione. Qui ci sono parametri fisici, incertezze, pesi, specifiche, griglie di tempo, impostazioni della RAS e seed.
- `modello_sea.m`: trova l'equilibrio verticale, linearizza e costruisce la pianta nominale a 14 stati con drive e ritardo di Padé (capitoli 2–4).
- `incertezze_attuatori.m`: costruisce i due modelli d'incertezza, A parametrico e B additivo sui drive, il peso W_A e i dieci impianti campione (capitolo 5).
- `progetto_lqg_lqgi.m`: progetta il controllo LQG (LQR, filtro di Kalman e prefiltro) e la versione LQGI con azione integrale (capitolo 7).
- `progetto_hinf_tre_controllori.m`: progetta i controllori H∞ con mixsyn e hinfsyn, la versione a due gradi di libertà e il PID con hinfstruct (capitolo 8).
- `progetto_mu.m`: esegue le due D–K con musyn, su A e su B, e la µ-analysis (NS, NP, RS, RP) dei controllori H∞ e D–K (capitoli 9, 12 e 13).
- `confronto_ras.m`: prova i controllori sui dieci impianti campione, sotto rumore encoder, sul modello non lineare e stima la regione di attrazione (capitoli 10–12).

### Matlab/supporto: le funzioni usate dagli script

- `matrici_sea.m`: calcola le matrici del manipolatore, cioè inerzia M, Coriolis C, gravità G e rigidezze delle molle.
- `dinamica_sea.m`: contiene le equazioni non lineari di link e motori collegati dalle molle.
- `interconnessione_sea.m`: costruisce la pianta generalizzata usata da H∞, PID e D–K, con errore r − q e pesi We e Wu; nella fase completa aggiunge disturbo e rumore.
- `controllori_sea.m`: carica i sette controllori finali da `risultati/`.
- `postanalisi_sea.m`: calcola stabilità e prestazione nominali e robuste (NS, NP, RS, RP) di ciascun controllore.
- `simula_sea.m`: il simulatore non lineare ad anello chiuso che usiamo per le prove nel tempo e per la RAS.
- `rumore_continuo_sea.m`: simula il rumore encoder campionato e misura anche i picchi di comando fra un campione e l'altro.
- `stessi_controllori.m`: controlla che i risultati salvati appartengano davvero ai controllori correnti.

### Matlab/test

- `seaFinaleTest.m`: cinque test unitari su equilibrio, Jacobiano, massa m2, energia e ricostruzione dei modelli A e B. Si lanciano con `runtests('test/seaFinaleTest.m')`.
- `verifica_sea.m`: otto controlli eseguiti alla fine di `run_all`; gli esiti finiscono in `risultati/verifiche.csv`.

### Matlab/risultati: i dati e le figure citati nella relazione

In `risultati/` ci sono i risultati della fase completa, in cui la sintesi considera riferimento, disturbo e rumore. In `risultati/fase_semplice/` ci sono quelli della fase semplice, con il solo riferimento. I nomi dei file sono gli stessi.

- `modello.mat`, `incertezze.mat`: il modello linearizzato, i parametri fisici, le piante incerte A e B e i dieci impianti campione.
- `lqg.mat`, `lqgi.mat`, `sintesi_hinf.mat`, `sintesi_mu.mat`: i sette controllori, cioè LQG, LQGI, Hinf1, Hinf2, PID, Mu_A e Mu_B.
- `confronto_robusto_r.mat`, `confronto_robusto_r.csv`: i margini NS, NP, RS e RP dei controllori H∞ e D–K sui modelli A e B (punto 4 della traccia).
- `dk_1.csv`, `dk_2.csv`: il picco di µ e l'ordine del controllore a ogni passo delle D–K su A e su B.
- `dieci_impianti.csv`, `parametri_dieci_impianti.csv`: stabilità e risposte nel tempo sui dieci impianti campione, con i loro parametri.
- `rumore.csv`: quanto il rumore encoder si trasferisce su comando e posizione, controllore per controllore.
- `nonlineare.csv`, `massa_nonlineare.csv`: le prove sul modello non lineare, con gradino, coppia di disturbo e massa m2 agli estremi.
- `ras.mat`, `ras.csv`: la regione di attrazione, con 48 partenze per controllore (4 raggi e 12 direzioni, 60 s), il loro esito e il tempo di rientro.
- `simulink.csv`: l'esito dei 20 collaudi dei modelli Simulink. Controlla che la simulazione arrivi a 2 s con segnali finiti, non le specifiche.
- `hinf.csv`, `kalman.csv`: norme e ordini dei controllori H∞ ed effetto della covarianza di rumore sul filtro di Kalman.
- `candidati_massa.csv`, `candidati_ritardo.csv`, `sensibilita_attuatori.csv`, `forme_incertezza.csv`, `ordini_peso.csv`: gli studi con cui abbiamo scelto le incertezze (capitolo 5).
- `verifiche.csv`, `riassunto_numerico.json`: l'esito degli otto controlli finali e un riepilogo dei numeri principali.
- `esecuzione_completa.txt`, `esecuzione_rapida.txt`: i log MATLAB della campagna completa, eseguita il 12.12.2026, e dell'ultima esecuzione rapida.
- `*.png`: le figure della relazione (modello, incertezze, LQG, H∞, robustezza, dieci impianti, RAS).

## Simulink

- `LQG_linear_sim.slx`, `LQG_nonlinear_sim.slx`: il controllo LQG sul modello linearizzato e sul modello non lineare del manipolatore.
- `LQGI_linear_sim.slx`, `LQGI_nonlinear_sim.slx`: lo stesso per l'LQG con integratore.
- `Hinf_linear_sim.slx`, `Hinf_nonlinear_sim.slx`: i tre controllori H∞ (Hinf1, Hinf2 e PID) affiancati, sul modello lineare e su quello non lineare.
- `mu_linear_sim.slx`, `mu_nonlinear_sim.slx`: il controllore ottenuto con la D–K (Mu_A), sul modello lineare e su quello non lineare.
- `collaudo_simulink.m`: viene chiamato dai modelli all'apertura per caricare dati e controllori; lanciato senza argomenti esegue i 20 collaudi.
- `supporto/`: i termini della dinamica non lineare (inerzia, Coriolis, gravità e coppia elastica) usati dai blocchi MATLAB Function.
