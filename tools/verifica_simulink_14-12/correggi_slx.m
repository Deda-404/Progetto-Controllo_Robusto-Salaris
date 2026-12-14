function correggi_slx(repo)
%CORREGGI_SLX Correzioni degli SLX trovate nella verifica del 14.12.2026.
% 1) Hinf_linear_sim: collega i tre "Rumori di misura" al secondo ingresso
%    dei Sum che formano y misurata (Sum3 = Hinf1, Sum2 = Hinf2, Sum1 = PID).
% 2) Seed diversi per ogni canale di rumore (prima tutti 20261... uguali =>
%    sequenze identiche). Ogni tipo di rumore ha gli stessi seed in tutti i
%    modelli, cosi i controllori sono confrontati sullo stesso rumore.
% 3) LQG_nonlinear_sim: StopTime 10 s come gli altri modelli.
% 4) Titoli degli Scope con refusi.
dirSim=fullfile(repo,'Esame','Simulink');
seed.misura='[20261102 20261103 20261104 20261105]';
seed.link='[20261106 20261107]';
seed.u='[20261108 20261109]';
files=dir(fullfile(dirSim,'*.slx'));
for f=files'
    [~,nome]=fileparts(f.name); load_system(fullfile(dirSim,f.name));
    fprintf('== %s\n',nome);
    rn=find_system(nome,'LookUnderMasks','all','BlockType','RandomNumber');
    for j=1:numel(rn)
        n=lower(get_param(rn{j},'Name'));
        if contains(n,'misura'),s=seed.misura;elseif contains(n,'link'),s=seed.link;else,s=seed.u;end
        set_param(rn{j},'Seed',s); fprintf('  seed %s -> %s\n',get_param(rn{j},'Name'),s);
    end
    if strcmp(nome,'Hinf_linear_sim')
        coppie={'Rumori di misura','Sum3';'Rumori di misura1','Sum2';'Rumori di misura2','Sum1'};
        for j=1:size(coppie,1)
            pc=get_param([nome '/' coppie{j,2}],'PortConnectivity');
            assert(isempty(pc(2).SrcBlock)||pc(2).SrcBlock<0,'Ingresso 2 di %s gia collegato',coppie{j,2});
            add_line(nome,[coppie{j,1} '/1'],[coppie{j,2} '/2'],'autorouting','smart');
            fprintf('  collegato %s -> %s/2\n',coppie{j,1},coppie{j,2});
        end
    end
    if strcmp(nome,'LQG_nonlinear_sim'),set_param(nome,'StopTime','10');fprintf('  StopTime 10\n');end
    sc=find_system(nome,'SearchDepth',1,'BlockType','Scope');
    for j=1:numel(sc)
        try
            t=get_param(sc{j},'Title'); t2=strrep(t,'Uuscita','Uscita');
            if strcmp(nome,'mu_linear_sim') && strcmp(get_param(sc{j},'Name'),'Uscita misurata'),t2='y (uscita misurata)';end
            if ~strcmp(t,t2),set_param(sc{j},'Title',t2);fprintf('  titolo %s: %s -> %s\n',get_param(sc{j},'Name'),t,t2);end
        catch err
            fprintf('  titolo non modificato (%s)\n',err.message);
        end
    end
    save_system(nome); close_system(nome,0);
end
end
