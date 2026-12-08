function p=parametri_sea
%PARAMETRI_SEA Unica configurazione del progetto (Capitoli 2, 4, 5 e 6).
%
% Restituisce la struttura p con tutti i parametri fisici, le incertezze,
% le specifiche, i pesi prestazionali, le griglie di frequenza/tempo e il
% seed. Ogni script chiama parametri_sea come prima istruzione: nessun
% numero del modello viene ripetuto altrove, quindi una modifica fatta qui
% si propaga in modo coerente a sintesi, analisi, simulazioni e Simulink.
%
% La funzione aggiunge anche al path la sottocartella supporto/, che
% contiene le poche funzioni condivise fra piu script (equazioni del
% manipolatore, pianta generalizzata, simulatore non lineare, ...).

%% Cartelle e modalita di esecuzione
p.cartella=fileparts(mfilename('fullpath'));
addpath(fullfile(p.cartella,'supporto'));
% run_all('rapida') o run_all('completa') comunica la modalita tramite una
% variabile d'ambiente: cosi gli script restano eseguibili anche da soli
% (in tal caso vale la modalita rapida).
p.modalita=string(getenv('SEA_MODALITA'));
if p.modalita=="",p.modalita="rapida";end
assert(ismember(p.modalita,["rapida","completa"]),'SEA:Modo','Usare rapida o completa.');
p.figure=~strcmp(getenv('SEA_FIGURE'),'off'); % SEA_FIGURE=off disattiva i grafici
% Fase di sintesi (SEA_FASE): "semplice" = pianta generalizzata con il solo
% riferimento r; "completa" (predefinita) = anche disturbo d e rumore n.
p.fase=string(getenv('SEA_FASE')); if p.fase=="",p.fase="completa";end
assert(ismember(p.fase,["semplice","completa"]),'SEA:Fase','Usare semplice o completa.');
% CSV, MAT e figure generati; la fase semplice ha una sottocartella propria.
p.risultati=fullfile(p.cartella,'risultati');
if p.fase=="semplice",p.risultati=fullfile(p.risultati,'fase_semplice');end
if ~isfolder(p.risultati),mkdir(p.risultati);end
p.seed=20261101;   % seed unico di tutte le procedure casuali (usample, rumore)
p.campioni=10;     % numero di impianti incerti comuni (punto 5 della traccia)

%% Meccanica del manipolatore 2R (Tabella 1 della traccia)
% Masse puntiformi all'estremita dei link. Solo m2 e incerta (+-10%):
% compare in tutti gli elementi di M(q), in C(q,qdot) e in G(q), quindi e il
% parametro meccanico con il maggior numero di occorrenze e rappresenta un
% carico trasportato variabile. m1, l1, l2, Jm, Bm e Ks sono considerati noti.
p.m1=1;      % [kg]  massa del primo link
p.m2=.8;     % [kg]  massa del secondo link (nominale)
p.rm2=.10;   % [-]   incertezza relativa di m2: intervallo [0.72, 0.88] kg
p.l1=.4;     % [m]   lunghezza del primo link
p.l2=.3;     % [m]   lunghezza del secondo link
p.g=9.81;    % [m/s^2]
p.Jm=.01*eye(2);     % [kg m^2]     inerzie dei rotori, diag(Jm1,Jm2)
p.Bm=.02*eye(2);     % [N m s/rad]  smorzamenti viscosi dei motori
p.Ks=diag([50 40]);  % [N m/rad]    rigidezze delle molle SEA, diag(k1,k2)
p.qbar=[pi/2;0];     % [rad]        equilibrio: braccio verticale disteso
p.masseCandidate=p.m2*[1-p.rm2 1 1+p.rm2]; % estremi e nominale di m2
p.ritardiCandidati=[.10 .20 .30];          % tolleranze di ritardo confrontate (Cap. 5)

%% Drive: secondo ordine con ritardo approssimato da Pade(1)
% Gm(s) = wn^2/(s^2+2*zeta*wn*s+wn^2) * exp(-td*s), uno per giunto.
% I valori e le tolleranze sono ipotesi progettuali ragionevoli richieste
% dalla traccia ("scelta arbitraria ragionevole"), non dati misurati.
p.wn=40;        % [rad/s] pulsazione naturale nominale
p.zeta=.8;      % [-]     smorzamento, considerato noto
p.ritardo=.015; % [s]     ritardo di trasporto nominale (15 ms)
p.rwn=.15; p.rritardo=.20; % incertezze relative: wn +-15%, td +-20%

%% Griglie di frequenza e di tempo
p.omega=logspace(-3,4,601);   % [rad/s] griglia per risposte in frequenza
p.tempo=(0:.002:12)';         % [s] prove lineari e non lineari
p.rasTempo=(0:.02:60)';       % [s] orizzonte della RAS empirica (il PID rientra in circa 33 s)
p.tempoRumore=(0:.002:4)';    % [s] prova di rumore, passo 2 ms

%% RAS empirica: 48 condizioni iniziali (4 raggi x 12 direzioni)
p.rasRaggi=deg2rad([30 45 60 90]);     % [rad] distanza dall'equilibrio
p.rasDirezioni=(0:11)'*2*pi/12;        % [rad] direzioni nel piano (dq1,dq2), ogni 30 gradi
p.rasPosTol=deg2rad(.5); p.rasVelTol=deg2rad(.5); % tolleranze di convergenza
p.timeout=120;         % [s] tempo di calcolo massimo per singola simulazione
p.limiteNumerico=1e8;  % soglia oltre la quale lo stato e considerato non numerico
p.rasUTol=.05;         % [N m] comando residuo ammesso a convergenza
p.sogliaPosizione=4*pi; % [rad] angolo di un link oltre due giri: divergenza osservata
                       % (nessun limite su velocita o comando: il modello non ha saturazioni)

%% Opzioni di sintesi
p.dkIterazioni=20; % iterazioni massime D-K, come in DK_Iteration_musyn del corso
p.pidAvvii=2;      % avvii casuali di hinfstruct
p.tolNominale=1e-8; p.marginePeso=1.02; p.eccessoPesoMax=1.6; % peso di incertezza B

%% Pesi prestazionali (Capitolo 6)
% We(s) = (s/Ms + omegaW1)/(s + omegaW1*As) = (s/1.5 + 1)/(s + 0.05)
%   Stessa forma del peso wP dell'esercitazione di mixed sensitivity. We
%   pesa la mappa r -> e (errore di inseguimento, e = r - q): NP impone
%   sigma_max(Ter) < 1/|We|. Ter = S solo per K 1-DoF; per K 2-DoF
%   Ter = I-(I+G*Ky)^-1*G*Kr, diversa dalla sensibilita (I+G*Ky)^-1.
%   - As = ess = 0.05: |Ter(0)| < 0.05, errore a regime <= 5%;
%   - omegaW1 = 1 rad/s: banda minima, Ts ~ 4/omegaW1 = 4 s < 5 s;
%   - Ms = 1.5: picco di Ter <= 1.5 (sovraelongazione contenuta); solo nel
%     1-DoF e il picco di S e, nel caso SISO, da margine di guadagno >= 3
%     e di fase >= 39 gradi. Per i 2-DoF i margini si verificano con la
%     mu-analysis. Ms = 1.5 e il valore usato nelle esercitazioni del corso.
%   Prima As=0.15 e Ms=3: NP poteva passare con errore a regime del 15% e
%   sovraelongazioni ampie, cioe il peso non rappresentava le specifiche.
% Wu(s) = ku*((s + omegaU)/(s/alpha + omegaU))^nWu = 0.003(s+80)/(s/6+80)
%   Wu(0)=0.003, Wu(inf)=0.018. Valori piu grandi (Wu intermedi, studio
%   del 04.12.2026) non servono quando il rumore e un ingresso della
%   sintesi e fanno perdere NP a LQG e al PID (tools/studio_wu_mo.m).
% Wt(s) = (s + omegaT/Mt)/(At*s + omegaT): terzo peso su T, provato e non
%   adottato (usaWt=false), nessun beneficio chiaro.
% Wn: peso del rumore encoder nella pianta generalizzata, y = q + Wn*n,
%   usato solo nella fase "completa". Wn = sigmaY/rAmp = 0.05/5 = 0.01:
%   rumore reale rapportato all'ampiezza del riferimento. Ha il ruolo del
%   peso WT su T della mixed sensitivity (n -> q e T). Il disturbo d entra
%   senza peso; nessuna scalatura degli ingressi. Vincolo di
%   coerenza: con azione integrale T(0)=1, quindi il rumore arriva
%   sull'errore pesato con guadagno We(0)*Wn = Wn/As, che deve essere < 1.
%   Il valore precedente 0.1 dava 0.1/0.05 = 2 e rendeva NP impossibile
%   per qualunque controllore.
% L'errore pesato e e = r - q (riferimento); il modello desiderato Mo e
% stato tolto il 04.12.2026 (vedi DECISION_LOG).
p.omegaW1=1; p.As=.05; p.Ms=1.5; p.ku=.003; p.omegaU=80; p.alpha=6; p.nWu=1;
p.usaWt=false; p.omegaT=30; p.Mt=2; p.At=.01;
p.rAmp=deg2rad(5);      % [rad] ampiezza del gradino di riferimento (5 gradi)
p.dAmp=.5;              % [N m] ampiezza del disturbo di coppia sul link
p.sigmaY=deg2rad(.05);  % [rad] deviazione standard del rumore encoder (0.05 gradi)
p.Wn=p.sigmaY/p.rAmp;   % = 0.01
assert(p.Wn/p.As<1,'SEA:Pesi','Wn/As >= 1: NP impossibile con azione integrale.');

%% Specifiche nominali (target scelti dagli studenti, Capitolo 6)
% A: NS/NP/RS/RP usano soglie unitarie imposte dalla matematica.
% B: i target temporali sono scelte progettuali; non modificano NS/NP/RS/RP.
p.Ts=5;      % [s] tempo di assestamento al 2%
p.Mp=15;     % [%] sovraelongazione
p.ess=.05;   % [-] errore statico relativo (5%)
p.cross=.25; % [-] accoppiamento fra i giunti (25% dell'ampiezza comandata)
assert(p.As<=p.ess,'SEA:Pesi','We deve imporre almeno l''errore a regime richiesto.');
p.specificheCandidate=[.8 10 .05 .25;1.5 15 .05 .25;2 15 .05 .25];
% C: coppia, picco/RMS del rumore e recupero sono diagnostici senza dati hardware.
p.recuperoTol=deg2rad(.5); % Diagnostica, non soglia di robustezza.

%% Firma della configurazione
% Vettore che identifica la configurazione numerica. Ogni MAT salvato porta
% la propria firma: se un parametro cambia, i risultati vecchi vengono
% rifiutati invece di essere riusati in silenzio.
% Posizione storica della soglia Ts nella firma v3. Il valore riservato
% conserva il formato delle cache validate. p.Ts si applica solo agli esiti.
slotTsFirmaV3=2;
p.firma=[3 p.m1 p.m2 p.rm2 p.l1 p.l2 p.g diag(p.Jm)' diag(p.Bm)' diag(p.Ks)' ...
    p.wn p.zeta p.ritardo p.rwn p.rritardo ...
    p.omegaW1 p.As p.Ms p.ku p.omegaU p.alpha 0 p.seed ...
    p.campioni p.dkIterazioni p.pidAvvii slotTsFirmaV3 p.Mp p.ess p.cross ...
    p.rAmp p.dAmp p.sigmaY p.tempo(end) p.rasTempo(end) p.rasRaggi ...
    p.rasPosTol p.rasVelTol p.rasUTol p.timeout p.nWu p.usaWt p.omegaT p.Mt p.At p.Wn double(p.fase=="completa")];
assert(license('test','Control_Toolbox'),'SEA:Toolbox','Manca Control System Toolbox.');
assert(license('test','Robust_Toolbox'),'SEA:Toolbox','Manca Robust Control Toolbox.');
end
