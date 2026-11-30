%% PROGETTO_MU - Due sintesi D-K (7 iterazioni) e post-analisi NS, NP, RS, RP
% A descrive le incertezze dei drive tramite parametri reali. B le
% concentra in un blocco dinamico additivo indipendente per ciascun drive.
% D-K iteration: si minimizza il limite superiore di mu,
%   min_K min_D ||D M(K) D^-1||_inf,
% alternando K-step (hinfsyn con le scalature D fissate) e D-step (stima
% del picco di mu e fit delle scalature con K fissato). Pesi, pianta,
% opzioni di fit e controllore iniziale (Hinf1) sono comuni ad A e B.
cartella=fileparts(mfilename('fullpath')); addpath(cartella); p=parametri_sea;
fileSintesi=fullfile(p.risultati,'sintesi_mu.mat');
firma=p.firma;

%% 1 - D-K sulla pianta generalizzata [r;d;u] -> [ze;zu;r;q]
if p.modalita=="completa"
    a=load(fullfile(p.risultati,'incertezze.mat'),'modelli');
    assert(isequal(a.modelli.firma,p.firma),'SEA:Cache','Rigenerare incertezze_attuatori.');
    piante={a.modelli.PA,a.modelli.PB};
    famiglie=["A_parametrico","B_concentrato"];
    % Controllore iniziale comune: Hinf1 (Capitolo 8), ingressi [r;q] come
    % la pianta generalizzata e robustamente stabile su A e su B.
    h=load(fullfile(p.risultati,'sintesi_hinf.mat'),'sintesi');
    assert(isequal(h.sintesi.firma,p.firma),'SEA:Cache','Rigenerare la sintesi H-infinito.');
    K0=h.sintesi.K1;
    candidati=cell(1,2);
    for j=1:2
        candidati{j}=sintesiDK(piante{j},p,famiglie(j),K0);
        fprintf('Sintesi %s: CLperf %.8g al passo %d, ordine %d.\n', ...
            famiglie(j),candidati{j}.obiettivo,candidati{j}.passoScelto,order(candidati{j}.K));
    end
    save(fileSintesi,'candidati','firma','-v7');
else
    assert(isfile(fileSintesi),'SEA:Cache','Eseguire run_all(''completa'') per le due sintesi D-K.');
    a=load(fileSintesi,'candidati','firma');
    assert(isequal(a.firma,firma),'SEA:Cache','Sintesi D-K obsoleta: eseguire run_all(''completa'').');
    candidati=a.candidati;
end

%% 2 - Storia di sintesi, distinta dalla robustezza a controllore fissato
for j=1:2
    assert(height(candidati{j}.storia)==p.dkIterazioni,'SEA:Sintesi','Storia D-K incompleta.');
    writetable(candidati{j}.storia,fullfile(p.risultati,"dk_"+j+".csv"));
end
if p.figure
    f=figure('Name','D-K: andamento del picco di mu','Color','w','Position',[20 20 900 520]);
    theme(f,'light'); hold on;
    A=candidati{1}.storia; B=candidati{2}.storia;
    plot(A.Iterazione,A.PeakMu,'o-','Color',[0 .447 .741],'LineWidth',1.5);
    plot(B.Iterazione,B.PeakMu,'s-','Color',[.85 .325 .098],'LineWidth',1.5);
    yline(1,'--k'); xlim([1 p.dkIterazioni]); xticks(1:p.dkIterazioni);
    grid on; xlabel('Iterazione D-K'); ylabel('Picco del limite superiore di \mu (PeakMu)');
    legend('Sintesi A','Sintesi B','\mu = 1','Location','best');
    exportgraphics(f,fullfile(p.risultati,'convergenza_dk.png'),'Resolution',170);
end

%% 3 - Analisi a posteriori sul riferimento, con d e v nulli
% NS e RS si verificano sulla chiusura interna completa. La soglia di
% prestazione e la norma unitaria della mappa da r a z; i canali d e v
% restano disponibili per le prove nominali separate.
confronto=postanalisi_sea(p.modalita=="completa");
if p.figure
    nomi=unique(confronto.Controllore,'stable');
    f=figure('Name','Margini RS A/B','Color','w','Position',[20 20 900 520]);
    theme(f,'light');
    margini=reshape(confronto.RS_lower,2,[])';
    bar(margini); yline(1,'--k'); grid on;
    set(gca,'XTick',1:numel(nomi),'XTickLabel',nomi,'TickLabelInterpreter','none');
    ylabel('Limite inferiore del margine RS');
    legend('A parametrico','B concentrato','Soglia unitaria','Location','best');
    exportgraphics(f,fullfile(p.risultati,'robustezza.png'),'Resolution',170);
end

function candidato=sintesiDK(pianta,p,famiglia,K0)
P=interconnessione_sea(pianta,p,2);
stato=rng; ripristina=onCleanup(@()rng(stato));
rng(p.seed,'twister');
% musyn(P,nmeas,ncont,K0,opts): 4 misure [r;q], 2 comandi, partenza da K0.
% Tolleranza e target nulli impediscono l'arresto anticipato: si eseguono
% tutte e sette le iterazioni. MixedMU sfrutta i blocchi reali di A.
opts=musynOptions('Display','short','MaxIter',p.dkIterazioni,'TolPerf',0,'TargetPerf',0, ...
    'FitOrder',p.dkFit,'FullDG',false,'MixedMU','on', ...
    'FrequencyGrid',p.omegaMu,'UseParallel',false);
fprintf('D-K %s: %d iterazioni.\n',famiglia,p.dkIterazioni);
[K,obiettivo,info]=musyn(P,4,2,K0,opts);
assert(isequal(size(K),[2 4]) && isfinite(obiettivo) && numel(info)==p.dkIterazioni && ...
    all(arrayfun(@(passo)~isempty(passo.K) && isfinite(passo.PeakMu),info)), ...
    'SEA:Sintesi','musyn non ha completato le iterazioni previste per %s.',famiglia);
% K e quello restituito da musyn. Si verifica il minimo e si associa K
% al passo corrispondente, anche quando quello migliore precede l'ultimo.
picchi=[info.PeakMu]';
corrisponde=arrayfun(@(passo)isequaln(passo.K,K),info(:));
passoScelto=find(corrisponde & abs(picchi-obiettivo)<=1e-8*max(1,obiettivo),1);
assert(~isempty(passoScelto) && abs(min(picchi)-obiettivo)<=1e-8*max(1,obiettivo), ...
    'SEA:Sintesi','Il controllore restituito non coincide con il minimo PeakMu di %s.',famiglia);
storia=table((1:numel(info))',picchi,[info.gamma]',arrayfun(@(passo)order(passo.K),info(:)), ...
    (1:numel(info))'==passoScelto, ...
    'VariableNames',{'Iterazione','PeakMu','GammaScalata','Ordine','Selezionato'});
% Il MAT conserva solo il controllore adottato e la storia scalare.
candidato=struct('K',K,'obiettivo',obiettivo,'storia',storia, ...
    'passoScelto',passoScelto,'origine',famiglia,'inizializzazione',"Hinf1");
end
