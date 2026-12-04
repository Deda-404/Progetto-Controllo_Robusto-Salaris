function tabella=verifica_np_riferimento(cartellaPrima)
%VERIFICA_NP_RIFERIMENTO NP/RS/RP con l'errore rispetto al riferimento (strumento di studio).
%
% Stessa procedura di postanalisi_sea (mappa Tzr: ingresso solo r, d=0,
% rumore=0, soglia unitaria), ma con ze = We*(q - r) al posto di
% We*(q - Mo*r): Mo non entra nella verifica. Le sintesi non cambiano.
% Valuta i sette controllori correnti con i pesi correnti ("attuale") e,
% se si passa cartellaPrima (MAT di main), quelli di main con i pesi di
% main ("main": Wu=0.003(s+80)/(s/6+80)).
% Scrive tools/confronto_wu_mo/np_riferimento.csv.
cartella=fullfile(fileparts(mfilename('fullpath')),'..','Esame','Matlab');
addpath(cartella,fullfile(cartella,'supporto'));
setenv('SEA_FIGURE','off'); p=parametri_sea;
a=load(fullfile(p.risultati,'incertezze.mat')); piante={a.modelli.PA,a.modelli.PB};
famiglie=["A_parametrico","B_concentrato"];
nomi=["LQG","LQGI","Hinf1","Hinf2","PID","Mu_A","Mu_B"];
versioni={"attuale",p,leggi(p.risultati)};
if nargin>0
    pm=p; pm.ku=.003; pm.omegaU=80; pm.alpha=6; pm.nWu=1;
    versioni(2,:)={"main",pm,leggi(cartellaPrima)};
end
righe={};
for v=1:size(versioni,1)
    q=versioni{v,2}; q.omegaM=Inf; K=versioni{v,3};
    for k=1:numel(nomi)
        for j=1:2
            ny=size(K{k},2)-2; [~,CL]=interconnessione_sea(piante{j},q,ny,K{k});
            Tz=CL(5:8,1:2); NS=isstable(CL.NominalValue); norma=Inf;
            if NS,norma=norm(Tz.NominalValue,inf);end
            NP=NS && norma<1;
            rng(p.seed,'twister'); RS=robstab(CL);
            if ~NP,RP=struct('LowerBound',0,'UpperBound',0); metodo="NP_FAIL";
            elseif RS.UpperBound<1,RP=struct('LowerBound',0,'UpperBound',RS.UpperBound); metodo="LIMITE_DA_RS";
            else,rng(p.seed,'twister'); RP=robgain(Tz,1); metodo="robgain";end
            eRS=esito(RS); eRP=esito(RP); if eRP=="PASS" && eRS~="PASS",eRP="INCONCLUDENTE";end
            righe(end+1,:)={versioni{v,1},nomi(k),famiglie(j),NS,norma,NP,RS.LowerBound,RS.UpperBound,eRS, ...
                RP.LowerBound,RP.UpperBound,eRP,metodo}; %#ok<AGROW>
            fprintf('%s %s %s: norma %.4g NP %d RS %s RP %s\n',versioni{v,1},nomi(k),famiglie(j),norma,NP,eRS,eRP);
        end
    end
end
tabella=cell2table(righe,'VariableNames',{'Versione','Controllore','Analisi','NS','NormaTzr_rif','NP', ...
    'RS_lower','RS_upper','RS','RP_lower','RP_upper','RP','MetodoRP'});
uscita=fullfile(fileparts(mfilename('fullpath')),'confronto_wu_mo');
writetable(tabella,fullfile(uscita,'np_riferimento.csv')); disp(tabella);
end
function K=leggi(cartella)
h=load(fullfile(cartella,'sintesi_hinf.mat')); mu=load(fullfile(cartella,'sintesi_mu.mat'));
l=load(fullfile(cartella,'lqg.mat')); li=load(fullfile(cartella,'lqgi.mat'));
K={l.lqg.K,li.lqgi.K,h.sintesi.K1,h.sintesi.K2,h.sintesi.Kpid,mu.candidati{1}.K,mu.candidati{2}.K};
end
function stato=esito(m)
if isnan(m.LowerBound) || isnan(m.UpperBound) || m.LowerBound>m.UpperBound,stato="INCONCLUDENTE";
elseif m.LowerBound>1,stato="PASS"; elseif m.UpperBound<1,stato="FAIL"; else,stato="INCONCLUDENTE";end
end
