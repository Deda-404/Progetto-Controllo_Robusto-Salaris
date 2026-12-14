function guadagno_alta_frequenza(repo,uscita)
%GUADAGNO_ALTA_FREQUENZA Guadagno rumore encoder -> comando in frequenza (14.12.2026).
% Per ogni controllore e per le due fasi di sintesi calcola il valore
% singolare massimo di v -> u (rumore sulle misure -> comando) e di r -> u
% (riferimento -> comando, la mappa che il costo della fase semplice vede).
% Lavora sui risultati salvati del repository (solo lettura) e scrive
% figure e CSV nella cartella uscita.
if nargin<1||isempty(repo),repo='C:\Users\rebec\OneDrive\Documenti\GitHub\Progetto_CR';end
if nargin<2||isempty(uscita),uscita=fullfile(fileparts(mfilename('fullpath')),'guadagno_alta_frequenza');end
if ~isfolder(uscita),mkdir(uscita);end
dirMat=fullfile(repo,'Esame','Matlab'); addpath(dirMat,fullfile(dirMat,'supporto'));
setenv('SEA_MODALITA','rapida'); setenv('SEA_FIGURE','off');
w=logspace(-1,5,700); fasi=["semplice","completa"];
nomiPlot=["LQG","Hinf1","Hinf2","PID","Mu_A","Mu_B"];
colori=[.45 .45 .45; 0 .45 .74; .85 .33 .10; .47 .67 .19; .49 .18 .56; .93 .69 .13];
dati=struct; righe={};
for f=1:2
    setenv('SEA_FASE',char(fasi(f))); p=parametri_sea;
    a=load(fullfile(p.risultati,'modello.mat')); modello=a.modello;
    [nomiK,K]=controllori_sea(p);
    for k=1:numel(nomiPlot)
        Kk=K{nomiK==nomiPlot(k)}; ny=size(Kk,2)-2;
        [~,CL]=interconnessione_sea(modello.P0,p,ny,Kk);
        vu=CL(3:4,5:4+ny); ru=CL(3:4,1:2);
        svv=max(sigma(vu,w),[],1); svr=max(sigma(ru,w),[],1);
        dati.(char(fasi(f))).(char(nomiPlot(k)))=struct('vu',svv,'ru',svr);
        [pv,iv]=max(svv); [pr,ir]=max(svr);
        righe(end+1,:)={char(fasi(f)),char(nomiPlot(k)),order(Kk),pv,w(iv),interp1(w,svv,1e3),interp1(w,svv,1e4),pr,w(ir)}; %#ok<AGROW>
    end
end
tab=cell2table(righe,'VariableNames',{'Fase','Controllore','Ordine','PiccoRumoreComando','OmegaPicco','Guadagno_1e3','Guadagno_1e4','PiccoRifComando','OmegaPiccoRif'});
writetable(tab,fullfile(uscita,'guadagno_alta_frequenza.csv')); disp(tab);
wNyq=pi/0.002;  % banda del rumore encoder campionato a 2 ms
% Figura 1: rumore -> comando, fase semplice e completa a confronto
fig=figure('Color','w','Position',[50 50 1500 600]); theme(fig,'light');
tl=tiledlayout(1,2,'TileSpacing','compact','Padding','loose');
titoli=["Fase semplice: rumore assente dalla sintesi","Fase completa: rumore W_n n nella sintesi"];
for f=1:2
    ax=nexttile; hold(ax,'on');
    for k=1:numel(nomiPlot)
        loglog(ax,w,dati.(char(fasi(f))).(char(nomiPlot(k))).vu,'Color',colori(k,:),'LineWidth',2);
    end
    xline(ax,wNyq,'--k','banda rumore encoder','LabelVerticalAlignment','bottom','FontSize',11);
    set(ax,'XScale','log','YScale','log','FontSize',13); grid(ax,'on'); xlim(ax,w([1 end])); ylim(ax,[1e-2 1e9]);
    xlabel(ax,'\omega [rad/s]'); ylabel(ax,'\sigma_{max}(rumore \rightarrow comando)  [N m / rad]');
    title(ax,titoli(f),'FontSize',14);
    if f==1,legend(ax,strrep(nomiPlot,'_','\_'),'Location','northwest','FontSize',12);end
end
exportgraphics(fig,fullfile(uscita,'rumore_comando_semplice_vs_completa.png'),'Resolution',200);
% Figura 2: il "buco" del costo per Mu_A e Hinf1, fase semplice
fig2=figure('Color','w','Position',[50 50 1500 600]); theme(fig2,'light');
tiledlayout(1,2,'TileSpacing','compact','Padding','loose');
for k=["Hinf1","Mu_A"]
    ax=nexttile; hold(ax,'on'); d=dati.semplice.(char(k));
    loglog(ax,w,d.ru,'Color',[0 .45 .74],'LineWidth',2.2);
    loglog(ax,w,d.vu,'Color',[.85 .1 .1],'LineWidth',2.2,'LineStyle','--');
    xline(ax,wNyq,'--k','banda rumore encoder','LabelVerticalAlignment','bottom','FontSize',11);
    set(ax,'XScale','log','YScale','log','FontSize',13); grid(ax,'on'); xlim(ax,w([1 end])); ylim(ax,[1e-2 1e9]);
    xlabel(ax,'\omega [rad/s]'); ylabel(ax,'\sigma_{max}  [N m / rad]');
    title(ax,strrep(k,'_','\_')+", fase semplice",'FontSize',14);
    legend(ax,["riferimento \rightarrow comando (nel costo)","rumore \rightarrow comando (fuori dal costo)"],'Location','northwest','FontSize',12);
end
exportgraphics(fig2,fullfile(uscita,'costo_vs_rumore_fase_semplice.png'),'Resolution',200);
save(fullfile(uscita,'guadagno_alta_frequenza.mat'),'dati','w','tab');
end
