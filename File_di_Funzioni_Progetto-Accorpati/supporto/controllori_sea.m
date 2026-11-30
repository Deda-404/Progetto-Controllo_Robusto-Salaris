function [nomi,K,origine]=controllori_sea(p)
%CONTROLLORI_SEA Elenco dei controllori confrontati (Capitolo 12).
%
% Sette controllori: LQG, LQGI, Hinf1, Hinf2, PID, Mu_A, Mu_B, letti dai
% MAT della campagna corrente (con controllo di firma). Tutti hanno
% ingressi [r1 r2 y...] e uscite [u1 u2].
h=load(fullfile(p.risultati,'sintesi_hinf.mat')); mu=load(fullfile(p.risultati,'sintesi_mu.mat'));
l=load(fullfile(p.risultati,'lqg.mat')); li=load(fullfile(p.risultati,'lqgi.mat'));
assert(isequal(h.sintesi.firma,p.firma) && isequal(mu.firma,p.firma) && ...
    isequal(l.lqg.firma,p.firma) && isequal(li.lqgi.firma,p.firma),'SEA:Cache','Sintesi incoerenti.');
nomi=["LQG","LQGI","Hinf1","Hinf2","PID","Mu_A","Mu_B"];
K={l.lqg.K,li.lqgi.K,h.sintesi.K1,h.sintesi.K2,h.sintesi.Kpid,mu.candidati{1}.K,mu.candidati{2}.K};
origine=[repmat("Sintesi nominale della traccia",1,5),"D-K su A","D-K su B"];
end
