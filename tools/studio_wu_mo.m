function tabella=studio_wu_mo(candidati,nomeFile)
%STUDIO_WU_MO Studio preliminare dei pesi Wu e del modello Mo (rumore -> comando).
%
% Strumento di studio, non fa parte della consegna (Esame/). Per ogni
% candidato [ku omegaU alpha nWu omegaM] rifa le tre sintesi veloci del
% Capitolo 8 (Hinf1 mixed sensitivity, Hinf2 2-DoF, PID hinfstruct) e
% misura sul nominale e sui dieci impianti:
%   - gamma di sintesi e norma comune Tzr (soglia NP < 1);
%   - guadagno ||v -> u||_inf e picco del comando sotto rumore encoder
%     (stessa sequenza ZOH di confronto_ras, anche fra i campioni);
%   - assestamento 2%, sovraelongazione e picco di comando al gradino;
%   - numero di impianti stabili su 10.
% Wu(s) = ku*((s+omegaU)/(s/alpha+omegaU))^nWu,  Mo(s) = omegaM^2/(s+omegaM)^2.
% Scrive risultati/studio_wu_mo.csv (cartella Esame/Matlab/risultati).
cartella=fullfile(fileparts(mfilename('fullpath')),'..','Esame','Matlab');
addpath(cartella,fullfile(cartella,'supporto'));
setenv('SEA_FIGURE','off'); p0=parametri_sea;
a=load(fullfile(p0.risultati,'modello.mat')); modello=a.modello;
a=load(fullfile(p0.risultati,'incertezze.mat')); campioni=a.modelli.campioniFisici;
% LQG e LQGI non dipendono da Wu e Mo: cambia solo la loro norma pesata.
a=load(fullfile(p0.risultati,'lqg.mat')); Klqg=a.lqg.K; a=load(fullfile(p0.risultati,'lqgi.mat')); Klqgi=a.lqgi.K;
statoRng=rng; rng(p0.seed,'twister'); v=p0.sigmaY*randn(numel(p0.tempoRumore),4); rng(statoRng);
% Candidati: [ku omegaU alpha nWu omegaM]
if nargin<2,nomeFile='studio_wu_mo.csv';end
if nargin<1 || isempty(candidati),candidati=[ ...
    .003 80    6 1 3.0     % attuale
    .003 80    6 1 1.5     % solo Mo nuovo
    .003 20  100 1 1.5     % Wu(inf)=0.3
    .003 10 1000 1 1.5     % Wu(inf)=3
    .010 20  100 1 1.5     % Wu(inf)=1, Wu(0)=0.01
    .003 10   30 2 1.5     % secondo ordine, Wu(inf)=2.7
    .003 10  100 2 1.5     % secondo ordine, Wu(inf)=30
    .003  5  100 2 1.5];   % secondo ordine, rampa da 5 rad/s
end
righe={}; s=tf('s');
for c=1:size(candidati,1)
    p=p0; p.ku=candidati(c,1); p.omegaU=candidati(c,2); p.alpha=candidati(c,3);
    p.nWu=candidati(c,4); p.omegaM=candidati(c,5);
    G=modello.P0(1:2,1:2);
    W1=(s/p.Ms+p.omegaW1)/(s+p.omegaW1*p.As)*eye(2);
    W2=p.ku*((s+p.omegaU)/(s/p.alpha+p.omegaU))^p.nWu*eye(2);
    Gn=G; Gn.InputName={'u1','u2'}; Gn.OutputName={'q1','q2'};
    We=ss(W1); We.InputName={'e1','e2'}; We.OutputName={'ze1','ze2'};
    Wu=ss(W2); Wu.InputName={'u1','u2'}; Wu.OutputName={'zu1','zu2'};
    P1=connect(Gn,We,Wu,sumblk('e1=r1-q1'),sumblk('e2=r2-q2'), ...
        {'r1','r2','u1','u2'},{'ze1','ze2','zu1','zu2','e1','e2'});
    P2=interconnessione_sea(modello.P0,p,2);
    rng(p.seed,'twister'); opt=hinfsynOptions('RelTol',1e-4);
    [Ke,~,g1]=hinfsyn(P1,2,2,opt); [K2,~,g2]=hinfsyn(P2,4,2,opt);
    Kt=blkdiag(tunablePID2('giunto1','PID'),tunablePID2('giunto2','PID')); Kt=Kt(:,[1 3 2 4]);
    try
        [Kx,gp]=hinfstruct(lft(P2,Kt),hinfstructOptions('Display','off','RandomStart',p.pidAvvii,'MaxIter',300));
        b1=getBlockValue(Kx,'giunto1'); b2=getBlockValue(Kx,'giunto2');
        Kpid=blkdiag(ss(b1),ss(b2)); Kpid=Kpid(:,[1 3 2 4]);
    catch err
        warning('%s',err.message); Kpid=[]; gp=NaN;
    end
    K={Ke*[eye(2) -eye(2)],K2,Kpid,Klqg,Klqgi}; nomi=["Hinf1","Hinf2","PID","LQG","LQGI"]; gamma=[g1 g2 gp NaN NaN];
    for k=1:5
        if isempty(K{k}),continue;end
        ny=size(K{k},2)-2; [~,CL]=interconnessione_sea(modello.P0,p,ny,K{k});
        NS=isstable(CL); normaR=NaN; guad=NaN; picco=NaN; rmsU=NaN; ts=NaN; mp=NaN; uStep=NaN; nStab=0;
        if NS
            normaR=norm(CL(5:8,1:2),inf); guad=norm(CL(3:4,5:4+ny),inf);
            m=rumore_continuo_sea(CL(1:4,5:4+ny),v(:,1:ny),p.tempoRumore); picco=m(3); rmsU=m(4);
            y=step(CL(1:4,1:2)*p.rAmp,p.tempo); uStep=max(abs(y(:,3:4,:)),[],'all'); ts=0; mp=0;
            for asse=1:2
                info=stepinfo(y(:,asse,asse),p.tempo,p.rAmp*dcgain(CL(asse,asse)));
                ts=max(ts,info.SettlingTime); mp=max(mp,max(0,100*(max(y(:,asse,asse))/p.rAmp-1)));
            end
        end
        for j=1:size(campioni,3)
            [~,CLj]=interconnessione_sea(campioni(:,:,j),p,ny,K{k}); nStab=nStab+isstable(CLj);
        end
        righe(end+1,:)={c,p.ku,p.omegaU,p.alpha,p.nWu,p.omegaM,nomi(k),order(K{k}),gamma(k), ...
            NS,normaR,guad,picco,rmsU,ts,mp,uStep,nStab}; %#ok<AGROW>
        fprintf('cand %d %s: gamma %.3g NormaR %.3g |v->u| %.3g piccoRumore %.3g Ts %.2f stabili %d/10\n', ...
            c,nomi(k),gamma(k),normaR,guad,picco,ts,nStab);
    end
end
tabella=cell2table(righe,'VariableNames',{'Candidato','ku','omegaU','alpha','nWu','omegaM', ...
    'Controllore','Ordine','Gamma','NS','NormaTzr','GuadagnoRumoreComando','PiccoRumoreU', ...
    'RMSRumoreU','Assestamento','Overshoot','PiccoComandoGradino','StabiliSu10'});
writetable(tabella,fullfile(p0.risultati,nomeFile)); disp(tabella);
end
