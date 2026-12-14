# Verifica Simulink e guadagno rumore -> comando (14.12.2026)

Script MATLAB usati per controllare gli SLX di `Esame/Simulink`, correggerli e misurare il guadagno del controllore ad alta frequenza.

- `correggi_slx.m`: collega il rumore encoder in `Hinf_linear_sim` (prima scollegato), dà a ogni canale di rumore un seed diverso (prima tutti uguali, sequenze identiche), porta `LQG_nonlinear_sim` a 10 s e corregge due titoli degli Scope. Già applicato agli SLX di questo commit.
- `verifica_simulink.m`: confronta q e u di Simulink con `lsim` del chiuso MATLAB (stesso K, impianto nominale) su gradino e disturbo, e misura il comando con il solo rumore encoder. Lavora su una copia in `tempdir`.
- `guadagno_alta_frequenza.m`: valore singolare massimo di rumore -> comando e riferimento -> comando per ogni controllore, fase semplice e completa.

Risultati in `risultati/` (MATLAB R2026a Update 4, main ed9395a con gli SLX corretti):
- lineari = MATLAB con errore relativo <= 3e-4; non lineari entro 0,5%;
- solo rumore encoder (sigma 0,05 gradi), picco del comando: LQG 0,36, LQGI 0,37, Hinf1 0,36, Hinf2 2,2, PID 31, Mu_A 9,5 N m (fase completa);
- la D-K della fase semplice ha guadagno rumore -> comando di 6,4e6 (Mu_A) a 1000 rad/s, contro 1510 in fase completa.
