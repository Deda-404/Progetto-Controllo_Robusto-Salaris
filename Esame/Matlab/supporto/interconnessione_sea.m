function [P,CL]=interconnessione_sea(pianta,p,ny,K)
%INTERCONNESSIONE_SEA Pianta generalizzata comune a sintesi e analisi (Cap. 6, 8, 9).
%
%   P = interconnessione_sea(pianta,p,ny)       pianta generalizzata
%   [P,CL] = interconnessione_sea(pianta,p,ny,K) anche il chiuso con K
%
% pianta: impianto [u1 u2 d1 d2] -> [q1 q2 theta1 theta2] (nominale, A o B).
% ny=2: il controllore misura solo q; ny=4: misura q e theta.
%
% P: [r;d;(n);u] -> [We*e; Wu*u; (Wt*q); r; y],  con e = r - q e
%   y = q + Wn*n (ingresso n presente solo se p.Wn>0). Con p.fase="semplice"
%   P ha ingressi [r;u]: sintesi senza disturbi e rumore.
%   L'errore e misurato rispetto al riferimento, come nella mixed
%   sensitivity. Con K 1-DoF (u = K*(r-q)) dal solo r si ottiene
%   [We*S; Wu*K*S]; con K 2-DoF (u = Kr*r - Ky*q) la mappa r -> e e
%   I-(I+G*Ky)^-1*G*Kr, diversa dalla sensibilita (I+G*Ky)^-1.
%   ze = We*e, zu = Wu*u (e zt = Wt*q se p.usaWt) sono le uscite pesate.
% CL: [r;d;v] -> [q;u;ze;zu;(zt)], con rumore v aggiunto ai soli encoder.
% NP: norma < 1 della mappa della fase sul nominale: r -> z nella fase
%   semplice, [r;d;n] -> z nella completa (vedi postanalisi_sea).
% Pesi diagonali 2x2 (stesso peso sui due giunti), vedi parametri_sea.
arguments
    pianta
    p (1,1) struct
    ny (1,1) double {mustBeMember(ny,[2 4])}
    K = []
end
s=tf('s'); nomi={'q1','q2','theta1','theta2'};
G=pianta(1:ny,:); G.InputName={'u1','u2','d1','d2'}; G.OutputName=nomi(1:ny);
We=ss((s/p.Ms+p.omegaW1)/(s+p.omegaW1*p.As)*eye(2));
We.InputName={'e1','e2'}; We.OutputName={'ze1','ze2'};
Wu=ss(p.ku*((s+p.omegaU)/(s/p.alpha+p.omegaU))^p.nWu*eye(2));
Wu.InputName={'u1','u2'}; Wu.OutputName={'zu1','zu2'};
blocchi={G,We,Wu,sumblk('e1=r1-q1'),sumblk('e2=r2-q2')}; z={'ze1','ze2','zu1','zu2'};
if p.usaWt
    Wt=ss((s+p.omegaT/p.Mt)/(p.At*s+p.omegaT)*eye(2));
    Wt.InputName={'q1','q2'}; Wt.OutputName={'zt1','zt2'};
    blocchi{end+1}=Wt; z=[z,{'zt1','zt2'}];
end
opzioni=connectOptions('Simplify',false);
% Rumore di misura nella sintesi: y = q + Wn*n (n normalizzato). Senza
% questo ingresso un controllore 2-DoF vede r e q separatamente e il suo
% guadagno misura -> comando ad alta frequenza non viene penalizzato.
% Fase "semplice": solo il riferimento r (nessun disturbo, nessun rumore).
% Fase "completa": anche il disturbo d e il rumore n (se p.Wn>0).
misure=nomi(1:ny); ingressi={'r1','r2','d1','d2'}; rumore={};
if p.fase=="completa" && p.Wn>0
    misure=cellstr("yn"+(1:ny));
    for j=1:ny
        rumore{end+1}=sumblk(char("yn"+j+"="+nomi{j}+"+nn"+j)); %#ok<AGROW>
        Wn=ss(p.Wn); Wn.InputName={char("n"+j)}; Wn.OutputName={char("nn"+j)}; rumore{end+1}=Wn; %#ok<AGROW>
    end
    ingressi=[ingressi,cellstr("n"+(1:ny))];
end
P=connect(blocchi{:},rumore{:},[ingressi,{'u1','u2'}],[z,{'r1','r2'},misure],opzioni);
if p.fase=="semplice",P=P(:,{'r1','r2','u1','u2'});end  % solo r: niente d
CL=[];
if ~isempty(K)
    K.InputName=[{'r1','r2'},cellstr("ym"+(1:ny))]; K.OutputName={'u1','u2'};
    somme=cell(1,ny);
    for j=1:ny,somme{j}=sumblk(char("ym"+j+"="+nomi{j}+"+v"+j));end
    CL=connect(blocchi{:},K,somme{:}, ...
        [{'r1','r2','d1','d2'},cellstr("v"+(1:ny))],[{'q1','q2','u1','u2'},z],opzioni);
end
end
