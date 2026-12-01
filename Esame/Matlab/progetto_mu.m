%% PROGETTO_MU - mu-synthesis (D-K) e mu-analysis (Capitoli 9 e 12)
%
% Obiettivo (punti 2, 3 e 4 della traccia):
%   1) sintesi robusta con D-K iteration (musyn) sulle famiglie A e B;
%   2) mu-analysis a posteriori di TUTTI i controllori (NS, NP, RS, RP)
%      sulle due famiglie.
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

%% 1 - Due modelli incerti, stessi pesi; controllore iniziale Hinf1
cartella=fileparts(mfilename('fullpath')); addpath(cartella); p=parametri_sea;
if ~isfile(fullfile(p.risultati,'incertezze.mat')),run(fullfile(cartella,'incertezze_attuatori.m'));end
a=load(fullfile(p.risultati,'incertezze.mat')); modelli=a.modelli;
% Hinf1 (Capitolo 8) ha ingressi [r;q] come la pianta generalizzata ed e
% robustamente stabile su A e B: e il punto di partenza comune delle D-K.
a=load(fullfile(p.risultati,'sintesi_hinf.mat')); K0=a.sintesi.K1;
piante={modelli.PA,modelli.PB}; nomiModello=["A_parametrico","B_concentrato"];
firma=p.firma;
fileSintesi=fullfile(p.risultati,'sintesi_mu.mat');

%% 2 - D-K iteration dedicata ad A e a B
% musyn(P,nmeas,ncont,K0,opts): P e la pianta generalizzata incerta
% (interconnessione_sea con l'impianto A o B), 4 misure [r;q] e 2 comandi.
% K0=Hinf1 e il controllore iniziale comune ai due percorsi.
% Opzioni: MaxIter=7 iterazioni; TolPerf=0 e TargetPerf=0 impediscono a
% musyn di fermarsi prima; FitOrder = ordini delle scalature D e G;
% MixedMU='on' sfrutta il fatto che i blocchi di m2, wn, td sono reali.
if p.modalita=="completa"
    candidati=cell(1,2);
    for modello=1:2
        P=interconnessione_sea(piante{modello},p,2);
        statoRng=rng; rng(p.seed,'twister');
        opts=musynOptions('Display','short','MaxIter',p.dkIterazioni,'TolPerf',0,'TargetPerf',0, ...
            'FitOrder',p.dkFit,'FullDG',false,'MixedMU','on', ...
            'FrequencyGrid',p.omegaMu,'UseParallel',false);
        fprintf('D-K dedicata %s, %d iterazioni.\n',nomiModello(modello),p.dkIterazioni);
        % info(i) contiene, per ogni iterazione, il controllore K, il picco
        % di mu (PeakMu) e il gamma scalato del K-step.
        [Knuovo,obiettivo,info]=musyn(P,4,2,K0,opts); rng(statoRng);
        assert(~isempty(Knuovo),'SEA:Sintesi','musyn non ha restituito un controllore.');
        candidati{modello}=struct('K',Knuovo,'obiettivo',obiettivo,'info',info, ...
            'origine',nomiModello(modello),'seed',p.seed,'inizializzazione',"Hinf1, comune ad A/B");
    end
    inizializzazione="Hinf1";
    save(fileSintesi,'candidati','firma','inizializzazione','-v7');
else
    assert(isfile(fileSintesi),'SEA:Cache','Eseguire run_all(''completa'') per rigenerare le D-K.');
    a=load(fileSintesi); assert(isfield(a,'inizializzazione') && a.inizializzazione=="Hinf1" && isequal(a.firma,firma),'SEA:Cache','Configurazione cache diversa.');
    candidati=a.candidati; disp('D-K A/B CARICATE da esecuzione validata; non risintetizzate.');
end

%% 3 - mu-analysis dei sette controllori ufficiali sulla mappa del riferimento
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
