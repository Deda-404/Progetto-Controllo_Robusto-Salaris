function risultati=collaudo_simulink(nomeModello)
%COLLAUDO_SIMULINK Inizializzazione e collaudo degli otto modelli Simulink (Capitolo 10).
%
% Due usi:
%   collaudo_simulink('LQG_linear_sim')  chiamata automatica dalla callback
%       InitFcn di ogni SLX: assegna al Model Workspace matrici del modello,
%       controllori e drive nominali letti da risultati/, senza simulare.
%       Per questo un SLX si apre e si avvia con Run senza preparare il
%       Workspace: basta che la cartella simulink/ stia dentro la cartella
%       di consegna (la callback cerca collaudo_simulink.m nella cartella
%       superiore).
%   collaudo_simulink  (senza argomenti, usato da run_all('completa'))
%       simula ogni modello per 2 s sul nominale e sul primo impianto
%       campionato, con coppia esterna e rumori disattivati. Controlla
%       che stati e Scope siano finiti e salva
%       risultati/simulink.csv. E un test di esecuzione: RS/RP e specifiche
%       sono valutate negli script MATLAB.
% Gli SLX non vengono mai salvati: le modifiche (massa m2 dei blocchi
% MATLAB Function, sistema Gact dei drive) restano in memoria.
if nargin==0,nomeModello="";end
inizializza=strlength(string(nomeModello))>0;
cartella=fileparts(mfilename('fullpath')); addpath(cartella); p=parametri_sea;
% Modelli e funzioni esterne dei blocchi MATLAB Function (sea_link_inertia,
% sea_coriolis, sea_gravity, sea_elastic_torque) sono nella cartella simulink/.
modelliDir=fullfile(cartella,'simulink'); support=fullfile(modelliDir,'supporto');
addpath(modelliDir,support);
assert(license('test','Simulink'),'SEA:Simulink','Simulink non disponibile.');
[nomiK,K]=controllori_sea(p);
a=load(fullfile(p.risultati,'incertezze.mat')); inc=a.modelli;
a=load(fullfile(p.risultati,'modello.mat')); modello=a.modello;
l=load(fullfile(p.risultati,'lqg.mat')); li=load(fullfile(p.risultati,'lqgi.mat'));
fileH=fullfile(p.risultati,'sintesi_hinf.mat');
h=load(fileH);
assert(isequal(modello.firma,p.firma) && isequal(inc.firma,p.firma) && ...
    isequal(h.sintesi.firma,p.firma),'SEA:Cache','Modello o controllore non coerente.');
data=struct('A',modello.Afull,'B',modello.Bfull,'C',modello.Cfull,'D',zeros(4,2), ...
    'x0plant',zeros(14,1),'K',l.lqg.Kstato,'Nr',l.lqg.Nr,'L',l.lqg.L, ...
    'Kx',li.lqgi.Kx,'Ki',li.lqgi.Ki,'xbar',modello.xbar,'taubar',modello.taubar);
[data.Ak1,data.Bk1,data.Ck1,data.Dk1]=ssdata(h.sintesi.K1(:,1:2));
[data.Ak2,data.Bk2,data.Ck2,data.Dk2]=ssdata(h.sintesi.K2);
data.Kpid=h.sintesi.Kpid;
fisica=modello.fisica; nomi=fieldnames(fisica);
elementi=repmat(Simulink.BusElement,numel(nomi),1);
for j=1:numel(nomi)
    elementi(j).Name=nomi{j}; elementi(j).Dimensions=size(fisica.(nomi{j})); elementi(j).DataType='double';
end
data.slBus1=Simulink.Bus; data.slBus1.Elements=elementi;
files=dir(fullfile(modelliDir,'*.slx'));
if inizializza,files=files(strcmp({files.name},char(string(nomeModello)+".slx")));assert(numel(files)==1);end
risultati=cell(20,1); tracce=cell(20,1); riga=0;
for k=1:numel(files)
    [~,nome]=fileparts(files(k).name); file=fullfile(files(k).folder,files(k).name);
    % Apertura in memoria per ispezionare SID e parametri, senza salvataggio.
    load_system(file);
    if ~inizializza,cleanup=onCleanup(@()close_system(nome,0));end
    % I generatori di parametri incorporati ricevono la massa m2 dal Workspace.
    % Nessuna modifica della topologia o degli originali su disco.
    root=sfroot; charts=root.find('-isa','Stateflow.EMChart');
    aggiornati=0;
    for j=1:numel(charts)
        if ~inizializza && startsWith(charts(j).Path,[nome '/']) && contains(charts(j).Script,'function p = sea_params_nominal')
            charts(j).Script=regexprep(charts(j).Script,'p\.m2\s*=\s*0\.8;','p.m2 = m2_eff;');
            parametro=charts(j).find('-isa','Stateflow.Data','Name','m2_eff');
            if isempty(parametro),parametro=Stateflow.Data(charts(j));parametro.Name='m2_eff';parametro.Scope='Parameter';end
            aggiornati=aggiornati+1;
        end
    end
    if ~inizializza && contains(nome,'nonlinear'),assert(aggiornati>0,'SEA:SLX','Parametro meccanico non aggiornato.');end
    scope=find_system(nome,'BlockType','Scope');
    if ~inizializza
        coppie=find_system(nome,'RegExp','on','BlockType','Step','Name','^Disturb');
        rumori=find_system(nome,'BlockType','RandomNumber');
        assert(~isempty(coppie) && ~isempty(rumori),'SEA:SLX','Ingressi esogeni non identificati.');
    end
    att=find_system(nome,'LookUnderMasks','all','MaskType','LTI Block');
    if isempty(att),att=find_system(nome,'LookUnderMasks','all','ReferenceBlock','cstblocks_lti/LTI System');end
    att=att(cellfun(@(blocco)strcmp(get_param(blocco,'sys'),'Gact'),att));
    scelte="corrente";
    if startsWith(nome,'mu_'),scelte=["Mu_A","Mu_B"];end
    for scelta=scelte
        if scelta~="corrente",data.Kmu=K{nomiK==scelta};end
    campioni=[0 1];if inizializza,campioni=0;end
    for campione=campioni
        if campione==0,Ga=modello.attuatori;else,Ga=inc.campioniAtt(:,:,campione);end
        [Aa,Ba,Ca,Da]=ssdata(Ga);
        if campione==0,massa=p.m2;else,massa=inc.parametri(campione,5);end
        meccanica=usubs(modello.meccanicaIncerta,'m2',massa);
        data.m2_eff=massa;
        % Equazioni esterne dei MATLAB Function confrontate con quelle MATLAB.
        pslx=fisica; pslx.m2=data.m2_eff; pm=modello.fisica; pm.m2=massa;
        qtest=[.4;-.3]; vtest=[.2;-.1];
        [Mt,Ct,Gt]=matrici_sea(qtest,vtest,pm);
        assert(norm(Mt-sea_link_inertia(qtest,pslx),'fro')<1e-12);
        assert(norm(Ct-sea_coriolis(qtest,vtest,pslx),'fro')<1e-12);
        assert(norm(Gt-sea_gravity(qtest,pslx))<1e-12);
        data.Aplant=[meccanica.A modello.Btau*Ca;zeros(6,8) Aa];
        Bu=[modello.Btau*Da;Ba]; Bd=[meccanica.B(:,3:4);zeros(6,2)];
        data.Bplant=[Bu Bd Bd Bu]; data.Cplant=[modello.Cm zeros(4,6)]; data.Dplant=zeros(4,8);
        % Ogni maschera SISO riceve solo i propri tre stati, come l'originale.
        if campione==0,parametri=[p.wn p.ritardo p.wn p.ritardo p.m2];
        else,parametri=inc.parametri(campione,:);end
        data.Gact1=Ga(1,1); data.Gact2=Ga(2,2);
        data.Gact=data.Gact1;
        ws=get_param(nome,'ModelWorkspace');
        for campo=string(fieldnames(data))'
            if campo~="slBus1",assignin(ws,char(campo),data.(campo));end
        end
        for j=1:numel(att)
            etichetta=get_param(att{j},'Name');
            if contains(etichetta,'1'),sistema='Gact1';else,sistema='Gact2';end
            set_param(att{j},'sys',sistema);
        end
        if inizializza
            assignin('base','slBus1',data.slBus1);
            risultati=data;return
        end
        in=Simulink.SimulationInput(nome);
        in=in.setModelParameter('InitFcn','','StopTime','2','SaveState','on', ...
            'StateSaveName','xout','SaveFormat','Dataset','ReturnWorkspaceOutputs','on');
        for campo=string(fieldnames(data))'
            if campo=="slBus1"
                in=in.setVariable(char(campo),data.(campo));
            end
        end
        for j=1:numel(att)
            etichetta=get_param(att{j},'Name');
            if contains(etichetta,'1'),sistema='Gact1';else,sistema='Gact2';end
            in=in.setBlockParameter(att{j},'sys',sistema);
        end
        % Stesso gradino di riferimento originale, senza ingressi esogeni.
        % Le dimensioni dei generatori vettoriali vengono conservate.
        for j=1:numel(coppie)
            parametriStep=get_param(coppie{j},'DialogParameters');
            if isfield(parametriStep,'InitialValue')
                iniziale='InitialValue'; finale='FinalValue';
            else
                iniziale='Before'; finale='After';
            end
            in=in.setBlockParameter(coppie{j},iniziale,'[0 0]');
            in=in.setBlockParameter(coppie{j},finale,'[0 0]');
        end
        for j=1:numel(rumori)
            varianza=get_param(rumori{j},'Variance');
            in=in.setBlockParameter(rumori{j},'Variance',['0*(' varianza ')']);
            assert(all(str2num(get_param(rumori{j},'Mean'))==0)); %#ok<ST2NM>
        end
        % Il logger dello Scope e un override della prova, non una modifica SLX.
        for j=1:numel(scope)
            in=in.setBlockParameter(scope{j},'DataLogging','on');
            in=in.setBlockParameter(scope{j},'DataLoggingVariableName',char("scope"+j));
        end
        fprintf('Simulink %s, %s, campione %d...\n',nome,scelta,campione);
        in=in.setModelParameter('SimulationMode','normal');
        out=sim(in);
        segnali=who(out);
        fine=out.tout(end); assert(abs(fine-2)<1e-8);
        stato=out.xout; finiti=true;
        for j=1:stato.numElements
            valori=stato.get(j).Values;
            if isa(valori,'timeseries'),finiti=finiti && all(isfinite(valori.Data),'all');end
        end
        assert(finiti,'SEA:Simulink','Stati non finiti.');
        acquisizione=struct; massimo=0;
        for j=1:numel(scope)
            campo=char("scope"+j); segnale=out.(campo);
            massimo=max(massimo,picco(segnale));
            acquisizione.(campo)=compatta(segnale);
        end
        assert(isfinite(massimo) && ~isempty(scope),'SEA:Scope','Scope non acquisiti o non finiti.');
        riga=riga+1; risultati{riga}=struct('modello',nome,'campione',campione, ...
            'stato',"PASS",'tempoFinale',fine,'controllore',scelta,'massimoScope',massimo, ...
            'segnali',{segnali},'overrideInit',true,'attuatori',numel(att),'massa2',massa,'generatoriAggiornati',aggiornati,'release',string(version('-release')));
        tracce{riga}=struct('scope',acquisizione,'parametri',parametri,'dati',data);
    end
    end
    clear cleanup
end
risultati=struct2table([risultati{1:riga}]);
writetable(risultati(:,[1:6 8:12]),fullfile(p.risultati,'simulink.csv'));
tracce=tracce(1:riga);
save(fullfile(p.risultati,'simulink.mat'),'risultati','tracce','-v7');
end
function valore=picco(segnale)
if isa(segnale,'Simulink.SimulationData.Dataset')
    valore=0;for j=1:segnale.numElements,valore=max(valore,picco(segnale.get(j).Values));end
elseif isa(segnale,'timeseries')
    assert(all(isfinite(segnale.Data),'all'),'SEA:Scope','Segnale non finito.');
    valore=max(abs(segnale.Data),[],'all');
elseif isstruct(segnale) && isfield(segnale,'signals')
    valore=0;
    for j=1:numel(segnale.signals)
        assert(all(isfinite(segnale.signals(j).values),'all'),'SEA:Scope','Segnale non finito.');
        valore=max(valore,max(abs(segnale.signals(j).values),[],'all'));
    end
else
    error('SEA:Scope','Formato Scope inatteso: %s.',class(segnale));
end
end
function risultato=compatta(segnale)
% Estratto per grafici; picco e controllo di finitezza usano tutti i campioni.
if isa(segnale,'Simulink.SimulationData.Dataset')
    risultato=cell(segnale.numElements,1);
    for j=1:segnale.numElements
        elemento=segnale.get(j); risultato{j}=struct('nome',elemento.Name,'valori',compatta(elemento.Values));
    end
elseif isa(segnale,'timeseries')
    n=numel(segnale.Time); indici=unique(round(linspace(1,n,min(n,2000))));
    risultato=struct('tempo',segnale.Time(indici),'dati',getdatasamples(segnale,indici), ...
        'campioniOriginali',n,'piccoOriginale',picco(segnale),'estratto',n>2000);
else
    n=numel(segnale.time); indici=unique(round(linspace(1,n,min(n,2000))));
    risultato=segnale; risultato.time=segnale.time(indici);
    for j=1:numel(segnale.signals)
        risultato.signals(j).values=segnale.signals(j).values(indici,:);
    end
    risultato.campioniOriginali=n; risultato.piccoOriginale=picco(segnale); risultato.estratto=n>2000;
end
end
