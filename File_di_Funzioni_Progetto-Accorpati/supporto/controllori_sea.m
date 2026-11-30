function [nomi,K,origine]=controllori_sea(p)
%CONTROLLORI_SEA Banca corrente, condivisa da analisi e modelli Simulink.
h=load(fullfile(p.risultati,'sintesi_hinf.mat'),'sintesi');
mu=load(fullfile(p.risultati,'sintesi_mu.mat'),'candidati','firma');
l=load(fullfile(p.risultati,'lqg.mat'),'lqg');
li=load(fullfile(p.risultati,'lqgi.mat'),'lqgi');
assert(isequal(h.sintesi.firma,mu.firma,l.lqg.firma,li.lqgi.firma,p.firma) && ...
    numel(mu.candidati)==2 && all(cellfun(@(d)height(d.storia)==p.dkIterazioni,mu.candidati)), ...
    'SEA:Cache','Sintesi incoerenti. Eseguire run_all(''completa'').');
nomi=["LQG","LQGI","Hinf1","Hinf2","PID","Mu_A","Mu_B"];
K={l.lqg.K,li.lqgi.K,h.sintesi.K1,h.sintesi.K2,h.sintesi.Kpid,mu.candidati{1}.K,mu.candidati{2}.K};
origine=[repmat("Sintesi nominale della traccia",1,5),"D-K su A","D-K su B"];
end
