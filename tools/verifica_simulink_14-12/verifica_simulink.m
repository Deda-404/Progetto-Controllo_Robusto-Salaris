function verifica_simulink(repo,uscita)
%VERIFICA_SIMULINK Prove sugli 8 modelli Simulink (14.12.2026), su una COPIA.
%   verifica_simulink(repo,uscita)
%   repo:   cartella che contiene Esame/ (main aggiornato)
%   uscita: cartella dove scrivere verifica_simulink.txt e .csv
% Il repository non viene modificato: tutto gira su una copia in tempdir e
% gli SLX non vengono salvati.
%
% Prove:
%  1) struttura: InitFcn, solver, seed dei Random Number, tempi dei gradini,
%     stato dei Manual Switch e cosa collegano;
%  2) "riferimento": gradino r1 = 5 gradi a 1 s, niente rumori ne disturbo.
%     q e u di Simulink confrontati con lsim del chiuso MATLAB
%     (interconnessione_sea con lo stesso K, impianto nominale);
%  3) "disturbo": r = 0, coppia 0.5 N m sul link 1 a 1 s, niente rumori;
%  4) rumori: le sequenze w_u, w_link e rumore encoder sono uguali?
if nargin<1||isempty(repo),repo='C:\Users\rebec\OneDrive\Documenti\GitHub\Progetto_CR';end
if nargin<2||isempty(uscita),uscita=fullfile(fileparts(mfilename('fullpath')),'risultati');end
if ~isfolder(uscita),mkdir(uscita);end
copia=fullfile(tempdir,'verifica_simulink_14_12');
if isfolder(copia),rmdir(copia,'s');end
copyfile(fullfile(repo,'Esame'),fullfile(copia,'Esame'));
setenv('SEA_MODALITA','rapida'); setenv('SEA_FASE','completa'); setenv('SEA_FIGURE','off');
dirSim=fullfile(copia,'Esame','Simulink'); dirMat=fullfile(copia,'Esame','Matlab');
addpath(dirSim,fullfile(dirSim,'supporto'),dirMat,fullfile(dirMat,'supporto'));
cd(dirSim);
p=parametri_sea;
a=load(fullfile(p.risultati,'modello.mat')); modello=a.modello;
[nomiK,Ktutti]=controllori_sea(p);
fid=fopen(fullfile(uscita,'verifica_simulink.txt'),'w'); chiudi=onCleanup(@()fclose(fid));
    function scrivi(varargin),fprintf(fid,varargin{:});fprintf(varargin{:});end
scrivi('Verifica Simulink %s, MATLAB %s\nRepo: %s\n\n',char(datetime('now')),version,repo);

anelli=struct( ...
 'LQG_linear_sim',{{'LQG','u','yideale',4}}, ...
 'LQG_nonlinear_sim',{{'LQG','u','yideale',4}}, ...
 'LQGI_linear_sim',{{'LQGI','u','yideale',4}}, ...
 'LQGI_nonlinear_sim',{{'LQGI','u','yideale',4}}, ...
 'Hinf_linear_sim',{{'Hinf1','u_k1','yk1',2;'Hinf2','u_k2','yk2',2;'PID','u_kpid','ykpid',2}}, ...
 'Hinf_nonlinear_sim',{{'Hinf1','u_k1','yk1',2;'Hinf2','u_k2','yk2',2;'PID','u_kpid','ykpid',2}}, ...
 'mu_linear_sim',{{'Mu_A','u','y',2}}, ...
 'mu_nonlinear_sim',{{'Mu_A','u','y',2}});
modelli=fieldnames(anelli);
t=(0:.002:12)'; righe={};
for m=1:numel(modelli)
    nome=modelli{m}; elenco=anelli.(nome);
    load_system(fullfile(dirSim,[nome '.slx']));
    scrivi('==== %s\n',nome);
    scrivi('InitFcn: %s\n',get_param(nome,'InitFcn'));
    scrivi('Solver: %s, MaxStep %s, StopTime %s\n',get_param(nome,'Solver'),get_param(nome,'MaxStep'),get_param(nome,'StopTime'));
    rn=find_system(nome,'LookUnderMasks','all','BlockType','RandomNumber');
    for j=1:numel(rn),scrivi('  RandomNumber %s: seed %s, varianza %s, Ts %s\n',get_param(rn{j},'Name'),get_param(rn{j},'Seed'),get_param(rn{j},'Variance'),get_param(rn{j},'SampleTime'));end
    st=find_system(nome,'SearchDepth',1,'BlockType','Step');
    for j=1:numel(st),scrivi('  Step %s: tempo %s, finale %s\n',get_param(st{j},'Name'),get_param(st{j},'Time'),get_param(st{j},parStep(st{j})));end
    ms=find_system(nome,'SearchDepth',1,'BlockType','ManualSwitch');
    for j=1:numel(ms)
        pc=get_param(ms{j},'PortConnectivity'); s1='?';s2='?';
        if numel(pc)>=2 && ~isempty(pc(1).SrcBlock) && pc(1).SrcBlock>0,s1=get_param(pc(1).SrcBlock,'Name');end
        if numel(pc)>=2 && ~isempty(pc(2).SrcBlock) && pc(2).SrcBlock>0,s2=get_param(pc(2).SrcBlock,'Name');end
        scrivi('  ManualSwitch %s: sw=%s (ingresso 1 = %s, ingresso 2 = %s)\n',get_param(ms{j},'Name'),statoSwitch(ms{j}),s1,s2);
    end
    % log dei segnali u e y di ogni anello e delle uscite dei Random Number
    for k=1:size(elenco,1),attivaLog(nome,elenco{k,2});attivaLog(nome,elenco{k,3});end
    for j=1:numel(rn)
        ph=get_param(rn{j},'PortHandles');
        set_param(ph.Outport(1),'DataLogging','on','DataLoggingNameMode','Custom','DataLoggingName',matlab.lang.makeValidName(get_param(rn{j},'Name')));
    end
    for scenario=["riferimento","disturbo","nominale_con_rumori","solo_rumore_encoder"]
        in=Simulink.SimulationInput(nome);
        in=in.setModelParameter('StopTime','12','SignalLogging','on','SignalLoggingName','logsout','ReturnWorkspaceOutputs','on');
        U=zeros(numel(t),4);
        for j=1:numel(rn)
            spegni=scenario=="riferimento"||scenario=="disturbo"|| ...
                (scenario=="solo_rumore_encoder" && ~contains(lower(get_param(rn{j},'Name')),'misura'));
            if spegni
                n=numel(eval(get_param(rn{j},'Variance')));
                in=in.setBlockParameter(rn{j},'Variance',mat2str(zeros(1,n)));
            end
        end
        for j=1:numel(st)
            dist=contains(lower(get_param(st{j},'Name')),'disturb');
            if scenario=="riferimento" && dist,in=in.setBlockParameter(st{j},parStep(st{j}),'[0 0]');end
            if scenario=="disturbo" && ~dist,in=in.setBlockParameter(st{j},parStep(st{j}),'0');end
            if scenario=="solo_rumore_encoder"
                if dist,in=in.setBlockParameter(st{j},parStep(st{j}),'[0 0]');else,in=in.setBlockParameter(st{j},parStep(st{j}),'0');end
            end
        end
        if scenario=="riferimento",U(t>=1,1)=p.rAmp;end
        if scenario=="disturbo",U(t>=1,3)=p.dAmp;end
        try
            out=sim(in);
        catch err
            scrivi('  %s: ERRORE di simulazione: %s\n',scenario,err.message); continue
        end
        if scenario=="nominale_con_rumori"
            % le sequenze dei rumori sono uguali fra loro?
            nomiRn=cellfun(@(b)matlab.lang.makeValidName(get_param(b,'Name')),rn,'UniformOutput',false);
            dati=cell(size(nomiRn));
            for j=1:numel(nomiRn),dati{j}=valori(out.logsout.get(nomiRn{j}).Values,t);end
            for i=1:numel(dati)
                for j=i+1:numel(dati)
                    a1=dati{i}(:,1)/std(dati{i}(:,1)); a2=dati{j}(:,1)/std(dati{j}(:,1));
                    scrivi('  correlazione canale 1 di %s e %s: %.4f\n',nomiRn{i},nomiRn{j},coeff(a1,a2));
                end
                if size(dati{i},2)>1
                    scrivi('  %s: correlazione canale 1 e 2 dello stesso blocco: %.4f\n',nomiRn{i},coeff(dati{i}(:,1),dati{i}(:,2)));
                end
            end
        end
        for k=1:size(elenco,1)
            Kk=Ktutti{nomiK==elenco{k,1}};
            [~,CL]=interconnessione_sea(modello.P0,p,elenco{k,4},Kk);
            yref=lsim(CL(1:4,1:4),U,t);           % [q1 q2 u1 u2]
            us=valori(out.logsout.get(elenco{k,2}).Values,t);
            ys=valori(out.logsout.get(elenco{k,3}).Values,t);
            qs=ys(:,1:2);
            if scenario=="nominale_con_rumori"||scenario=="solo_rumore_encoder"
                scrivi('  %-6s %-20s picco |q| %.4g rad, picco |u| %.4g N m, RMS u %.4g N m, finiti %d\n',elenco{k,1},scenario,max(abs(qs),[],'all'),max(abs(us),[],'all'),sqrt(mean(us.^2,'all')),all(isfinite([qs us]),'all'));
                righe(end+1,:)={nome,elenco{k,1},char(scenario),NaN,max(abs(qs),[],'all'),NaN,NaN,max(abs(us),[],'all'),sqrt(mean(us.^2,'all'))}; %#ok<AGROW>
                continue
            end
            eq=max(abs(qs-yref(:,1:2)),[],'all')/max(max(abs(yref(:,1:2)),[],'all'),eps);
            eu=max(abs(us-yref(:,3:4)),[],'all')/max(max(abs(yref(:,3:4)),[],'all'),eps);
            scrivi('  %-6s %-20s picco q MATLAB %.4g / Simulink %.4g, errore relativo q %.3g, u %.3g\n',elenco{k,1},scenario, ...
                max(abs(yref(:,1:2)),[],'all'),max(abs(qs),[],'all'),eq,eu);
            righe(end+1,:)={nome,elenco{k,1},char(scenario),max(abs(yref(:,1:2)),[],'all'),max(abs(qs),[],'all'),eq,eu,max(abs(us),[],'all'),sqrt(mean(us.^2,'all'))}; %#ok<AGROW>
        end
    end
    close_system(nome,0); scrivi('\n');
end
tab=cell2table(righe,'VariableNames',{'Modello','Controllore','Scenario','PiccoQ_MATLAB','PiccoQ_Simulink','ErroreRelQ','ErroreRelU','PiccoU_Simulink','RMSU_Simulink'});
writetable(tab,fullfile(uscita,'verifica_simulink.csv'));
disp(tab);
end

function attivaLog(modello,tag)
g=find_system(modello,'SearchDepth',1,'BlockType','Goto','GotoTag',tag);
assert(~isempty(g),'Goto %s non trovato in %s',tag,modello);
ph=get_param(g{1},'PortHandles'); linea=get_param(ph.Inport(1),'Line');
sp=get_param(linea,'SrcPortHandle');
set_param(sp,'DataLogging','on','DataLoggingNameMode','Custom','DataLoggingName',tag);
end

function v=valori(ts,t)
d=ts.Data; tt=ts.Time(:);
if ndims(d)==3,d=permute(d,[3 1 2]);d=reshape(d,numel(tt),[]);end
if size(d,1)~=numel(tt),d=d.';end
[tt,i]=unique(tt,'last'); d=d(i,:);
v=interp1(tt,double(d),t,'linear','extrap');
end

function c=coeff(a,b)
m=corrcoef(a,b); c=m(1,2);
end

function n=parStep(b)
n='After'; try, get_param(b,'After'); catch, n='FinalValue'; end
end

function s=statoSwitch(b)
s='?';
for n={'sw','CurrentSetting'}
    try, s=char(string(get_param(b,n{1}))); return; catch, end
end
end
