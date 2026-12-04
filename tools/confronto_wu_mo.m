function confronto_wu_mo(cartellaPrima)
%CONFRONTO_WU_MO Figure prima/dopo la correzione di Wu e Mo (strumento di studio).
%
%   confronto_wu_mo(cartellaPrima)
% cartellaPrima: cartella con i MAT della campagna precedente (sintesi_hinf,
% sintesi_mu, lqg, lqgi), per esempio estratti da main con git archive.
% I controllori "dopo" sono quelli di Esame/Matlab/risultati.
% La pianta e la stessa: le risposte di q e u non dipendono da We, Wu, Mo,
% quindi il confronto temporale e omogeneo. Scrive in tools/confronto_wu_mo/:
%   rumore_comando_prima_dopo.png  comando u1 sotto rumore encoder (ZOH)
%   guadagno_rumore_comando.png    sigma_max(v -> u) in frequenza
%   gradino_prima_dopo.png         gradino nominale di 5 gradi su r1: q1 e u1
%   tracce_rumore.csv              picco e RMS del comando ai campioni
cartella=fullfile(fileparts(mfilename('fullpath')),'..','Esame','Matlab');
addpath(cartella,fullfile(cartella,'supporto'));
setenv('SEA_FIGURE','off'); p=parametri_sea;
uscita=fullfile(fileparts(mfilename('fullpath')),'confronto_wu_mo',char(p.fase));
if ~isfolder(uscita),mkdir(uscita);end
a=load(fullfile(p.risultati,'modello.mat')); P0=a.modello.P0;
Kdopo=leggi(p.risultati); Kprima=leggi(cartellaPrima);
nomi=["LQG","LQGI","Hinf1","Hinf2","PID","Mu_A","Mu_B"];
statoRng=rng; rng(p.seed,'twister'); v=p.sigmaY*randn(numel(p.tempoRumore),4); rng(statoRng);
t=p.tempoRumore; w=logspace(-1,4,400);
f1=figure('Color','w','Position',[50 50 1400 800]); tiledlayout(f1,2,4);
f2=figure('Color','w','Position',[50 50 1400 800]); tiledlayout(f2,2,4);
f3=figure('Color','w','Position',[50 50 1400 800]); tiledlayout(f3,2,4);
righe=cell(numel(nomi)*2,4); r=0;
for k=1:numel(nomi)
    tr={}; for fase=1:2
        if fase==1,K=Kprima{k};else,K=Kdopo{k};end
        ny=size(K,2)-2; [~,CL]=interconnessione_sea(P0,p,ny,K);
        if ~isstable(CL),tr{fase}=[]; continue;end
        Td=c2d(CL(1:4,5:4+ny),t(2)-t(1),'zoh'); y=lsim(Td,v(:,1:ny),t);
        g=CL(3:4,5:4+ny); sv=sigma(g,w); ys=step(CL(1:4,1)*p.rAmp,p.tempo);
        tr{fase}=struct('u',y(:,3),'sv',sv(1,:),'q',ys(:,1),'us',ys(:,3)); %#ok<AGROW>
        r=r+1; righe(r,:)={nomi(k),fase,max(abs(y(:,3:4)),[],'all'),sqrt(mean(y(:,3:4).^2,'all'))};
    end
    if k==1,continue;end  % LQG e LQGI non cambiano: si mostra LQGI come riferimento
    for f=[f1 f2 f3]
        figure(f); nexttile(k-1); hold on; grid on; title(nomi(k),'Interpreter','none');
    end
    etichette={'prima','dopo'}; stili={'-','-'}; colori=[.75 .2 .2;.1 .35 .8];
    for fase=1:2
        if isempty(tr{fase}),continue;end
        figure(f1); nexttile(k-1); plot(t,tr{fase}.u,stili{fase},'Color',colori(fase,:),'DisplayName',etichette{fase});
        figure(f2); nexttile(k-1); loglog(w,tr{fase}.sv,'Color',colori(fase,:),'DisplayName',etichette{fase}); set(gca,'XScale','log','YScale','log');
        figure(f3); nexttile(k-1); yyaxis left; plot(p.tempo,rad2deg(tr{fase}.q),'-','Color',colori(fase,:),'DisplayName',"q1 "+etichette{fase});
        yyaxis right; plot(p.tempo,tr{fase}.us,':','Color',colori(fase,:),'DisplayName',"u1 "+etichette{fase});
    end
    figure(f1); nexttile(k-1); xlabel('s'); ylabel('u_1 [N m]'); legend('Location','best'); set(gca,'YScale','linear');
    figure(f2); nexttile(k-1); xlabel('rad/s'); ylabel('\sigma_{max}(v\rightarrow u)'); legend('Location','best');
    figure(f3); nexttile(k-1); xlabel('s'); yyaxis left; ylabel('q_1 [gradi]'); yyaxis right; ylabel('u_1 [N m]'); xlim([0 8]); legend('Location','best');
end
for f=[f1 f2 f3]
    figure(f); nexttile(7); axis off;
    text(0,.5,{'Rosso: main (PR 61)',char("Blu: senza Mo, fase "+p.fase),'LQG non cambia (non usa i pesi)'},'FontSize',11);
end
exportgraphics(f1,fullfile(uscita,'rumore_comando_prima_dopo.png'),'Resolution',150);
exportgraphics(f2,fullfile(uscita,'guadagno_rumore_comando.png'),'Resolution',150);
exportgraphics(f3,fullfile(uscita,'gradino_prima_dopo.png'),'Resolution',150);
tab=cell2table(righe(1:r,:),'VariableNames',{'Controllore','Fase','PiccoCampioniU','RMSCampioniU'});
tab.Fase=categorical(tab.Fase,[1 2],{'prima','dopo'});
writetable(tab,fullfile(uscita,'tracce_rumore.csv')); disp(tab);
end
function K=leggi(cartella)
h=load(fullfile(cartella,'sintesi_hinf.mat')); mu=load(fullfile(cartella,'sintesi_mu.mat'));
l=load(fullfile(cartella,'lqg.mat')); li=load(fullfile(cartella,'lqgi.mat'));
K={l.lqg.K,li.lqgi.K,h.sintesi.K1,h.sintesi.K2,h.sintesi.Kpid,mu.candidati{1}.K,mu.candidati{2}.K};
end
