%% PROGETTO_MU - mu-synthesis (D-K) e mu-analysis (Capitoli 9 e 12)
%
% Obiettivo (punti 2, 3 e 4 della traccia):
%   1) sintesi robusta con D-K iteration (musyn) sulle famiglie A e B;
%   2) mu-analysis a posteriori (NS, NP, RS, RP) sulle due famiglie dei
%      controllori dei punti 2 e 3 (Hinf1, Hinf2, PID, Mu_A, Mu_B);
%      LQG e LQGI non sono sottoposti a mu-analysis.
%
% Idea della D-K iteration. Il valore singolare strutturato mu(M) e il
% piu piccolo "ingrandimento" di una perturbazione strutturata Delta che
% rende singolare I-M*Delta. Calcolarlo esattamente e difficile, quindi si
% minimizza il limite superiore  min_K min_D ||D M(K) D^-1||_inf
% alternando due passi: K-step (hinfsyn con le scalature D fissate) e
% D-step (fit delle scalature D, G con K fissato). Il picco di mu
% diminuisce iterazione dopo iterazione, ma l'ordine del controllore cresce
% (ordine impianto + ordine dei pesi + ordine delle scalature).
% Picco di mu < 1 sul canale pesato significa RP garantita per l'insieme
% di incertezza scalato a 1.
%
% Modalita rapida: carica le D-K e le analisi robuste salvate e ricontrolla
% le norme nominali. Modalita completa: rifa D-K e analisi robuste.
%
% Salva: sintesi_mu.mat, confronto_robusto_r.{mat,csv}, dk_1.csv, dk_2.csv,
% robustezza.png.

%% 1 - Due modelli incerti, stessi pesi; D-K senza controllore iniziale
cartella=fileparts(mfilename('fullpath')); addpath(cartella); p=parametri_sea;
if ~isfile(fullfile(p.risultati,'incertezze.mat')),run(fullfile(cartella,'incertezze_attuatori.m'));end
a=load(fullfile(p.risultati,'incertezze.mat')); modelli=a.modelli;
% Come nell'esercitazione del corso (DK_Iteration_musyn) musyn parte senza
% controllore iniziale: la prima iterazione e un H-infinito con scalature
% D = I sulla stessa pianta generalizzata, poi si alternano K-step e D-step.
piante={modelli.PA,modelli.PB}; nomiModello=["A_parametrico","B_concentrato"];
firma=p.firma;
fileSintesi=fullfile(p.risultati,'sintesi_mu.mat');

%% 2 - D-K iteration dedicata ad A e a B
% musyn(P,nmeas,ncont,opts): P e la pianta generalizzata incerta della fase
% corrente (interconnessione_sea con l'impianto A o B), 4 misure [r;q] e 2
% comandi. Stesse opzioni dell'esercitazione DK_Iteration_musyn: al piu
% p.dkIterazioni = 20 iterazioni (musyn si ferma prima se mu non migliora),
% MixedMU='on' perche m2, wn, td sono reali; ordini di fit di D e G e
% griglia di frequenza lasciati ai valori predefiniti di musyn.
% UseParallel=false solo per la riproducibilita.
if p.modalita=="completa"
    candidati=cell(1,2);
    for modello=1:2
        P=interconnessione_sea(piante{modello},p,2);
        statoRng=rng; rng(p.seed,'twister');
        opts=musynOptions('Display','short','MixedMU','on', ...
            'MaxIter',p.dkIterazioni,'UseParallel',false);
        fprintf('D-K dedicata %s, al piu %d iterazioni.\n',nomiModello(modello),p.dkIterazioni);
        % info(i) contiene, per ogni iterazione, il controllore K, il picco
        % di mu (PeakMu) e il gamma scalato del K-step.
        [Knuovo,obiettivo,info]=musyn(P,4,2,opts); rng(statoRng);
        assert(~isempty(Knuovo),'SEA:Sintesi','musyn non ha restituito un controllore.');
        candidati{modello}=struct('K',Knuovo,'obiettivo',obiettivo,'info',info, ...
            'origine',nomiModello(modello),'seed',p.seed,'inizializzazione',"D=I, come nel corso");
    end
    inizializzazione="D=I";
    save(fileSintesi,'candidati','firma','inizializzazione','-v7');
else
    assert(isfile(fileSintesi),'SEA:Cache','Eseguire run_all(''completa'') per rigenerare le D-K.');
    a=load(fileSintesi); assert(isfield(a,'inizializzazione') && a.inizializzazione=="D=I" && isequal(a.firma,firma),'SEA:Cache','Configurazione cache diversa.');
    candidati=a.candidati; disp('D-K A/B CARICATE da esecuzione validata; non risintetizzate.');
end

%% 3 - mu-analysis dei controllori H-infinito e D-K sulla mappa della fase
% Vedi postanalisi_sea per le definizioni di NS, NP, RS, RP e degli esiti.
confronto=postanalisi_sea(p.modalita=="completa");
nomi=unique(confronto.Controllore,'stable');

%% 4 - Storia D-K e margini RS
% Gli insiemi oltre raggio uno sono differenti: un margine 2 in A e un
% margine 2 in B non descrivono la stessa perturbazione fisica.
storia=cell(1,2);
for modello=1:2
    info=candidati{modello}.info; dati=zeros(numel(info),4);
    for j=1:numel(info),dati(j,:)=[j info(j).PeakMu info(j).gamma order(info(j).K)];end
    storia{modello}=array2table(dati,'VariableNames',{'Iterazione','PeakMu','GammaScalata','Ordine'});
    writetable(storia{modello},fullfile(p.risultati,"dk_"+modello+".csv"));
end
if p.figure
    f=figure('Name','Robustezza A/B e D-K','Color','w'); theme(f,'light'); tiledlayout(1,2);
    nexttile; margini=reshape(confronto.RS_lower,2,[])'; bar(margini); yline(1,'--k');
    set(gca,'XTick',1:numel(nomi),'XTickLabel',nomi); xtickangle(45); grid on;
    ylabel('Limite inferiore RS'); legend('A parametrico','B concentrato');
    nexttile; plot(storia{1}.Iterazione,storia{1}.PeakMu,'o-',storia{2}.Iterazione,storia{2}.PeakMu,'s-');
    yline(1,'--k'); grid on; xlabel('Iterazione'); ylabel('Picco mu'); legend('Sintesi A','Sintesi B');
    exportgraphics(f,fullfile(p.risultati,'robustezza.png'),'Resolution',170);
end
