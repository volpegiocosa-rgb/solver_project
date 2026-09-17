% DRIVER_GIANO_CONTINUATION  Variante di driver_giano.m con giano()
%   in modalita' 'continuation' (ratchet multi-stadio, porting di
%   real_case/run_continuation.m) invece di 'single'.
%
%   Motivazione (rif. giano/seed_sensitivity_driver.m,
%   results/giano_seed_sensitivity.md): il single-run a max_eval=2000 e'
%   fortemente sensibile al seed (CV Mpayload=67.7% su 10 seed, 5/10
%   bloccati a Mpayload=lb=4000 kg con ZERO restart IPOP scattato entro
%   il budget). Causa: il "muro" del payload e' una biforcazione di
%   tangenza quasi discontinua (rif. CLAUDE.md S11, sessione
%   "continuazione sul payload"), non un gradiente liscio -- una
%   popolazione piccola (lambda del primo segmento CMA-ES) fatica a
%   scoprirla; serve il restart IPOP (lambda raddoppiato) o, meglio
%   ancora, il ratchet di continuazione (ogni stadio riparte CALDO da un
%   punto feasible gia' certificato, mai perso). Stesso cfg fisico di
%   driver_giano.m (Falcon 9-like, validation_test_2): NON toccato,
%   questo file affianca driver_giano.m senza modificarlo (il suo
%   commento in testa documenta un risultato single-run verificato,
%   invalidato da un cambio di modalita' in loco).
%
%   Nessuna persistenza su disco (a differenza di real_case/
%   run_continuation.m + warm_start.mat): out.warm_state resta in
%   memoria per questa sola chiamata, coerente con CON-001 di giano.m
%   (zero file I/O oltre all'addpath).
%
%   Atteso (rif. RELEASE 2.0.0, CLAUDE.md S11): con gli 8 stadi di
%   default (n_stage=8, stage_eval=2500, ~20000 valutazioni totali)
%   Mpayload converge in zona ~20000-25000 kg feasible, indipendentemente
%   dal seed di partenza (il ratchet non puo' mai retrocedere).
%
%   Uso: lanciare da Octave/MATLAB dalla cartella giano/:
%     driver_giano_continuation

here = fileparts(mfilename('fullpath'));      % .../solver_project/giano
root = fullfile(here, '..');                  % .../solver_project

addpath(root);
addpath(here);
addpath(fullfile(root, 'core'));
addpath(fullfile(root, 'constraints'));
addpath(fullfile(root, 'io'));
addpath(fullfile(root, 'de'));
addpath(fullfile(root, 'TSTO', 'source'), '-end');
addpath(fullfile(root, 'TSTO', 'source', 'native'), '-end');

% === cfg: IDENTICO a driver_giano.m (valori REALI validation_test_2) ===
cfg = struct();

cfg.LV = struct('Sref', 10.52, 'Mfairing', 1900, 'M0', 550000, ...
    'Minert1', 25600, 'Minert2', 4000, 'MProp1', 411000, 'MProp2', 107500, ...
    'Thrust1', 981000, 'Thrust2', 981000, 'MR1', 321.7, 'MR2', 287.5, ...
    'Aexit1', 0.665, 'Aexit2', 7.07, 'n_engine1', 9, 'n_engine2', 1, ...
    'Mpayload', 2000);

cfg.ENV = struct('Req', 6378137.0, 'Rpole', 6356752.314245, ...
    'f', 0.0033528106647475, 'omega_E', 7.292115e-5, 'mu', 3.986004418e14, ...
    'lat', 0.49850721, 'lon', -1.40631231, 'hpad', 0.0);

alt = [0 1000 2000 5000 8000 11000 15000 20000 25000 30000 40000 50000 60000 80000 100000]';
cfg.atmosphere = struct('altitude', alt, ...
    'PAtm',   [101325.000 89874.568 79495.211 54019.904 35599.802 22632.060 ...
               12044.567 5474.889 2511.023 1171.866 277.521 75.945 20.314 0.886 0.018]', ...
    'rho',    [1.224999 1.111642 1.006490 0.736115 0.525167 0.363918 0.193674 ...
               0.088035 0.039466 0.018012 0.003851 0.000978 0.000288 0.000016 0.0000004]', ...
    'Vsound', [340.29 336.43 332.53 320.53 308.06 295.07 295.07 295.07 298.46 ...
               301.80 317.63 329.80 314.07 281.12 250.91]');
cfg.aero_ascent = struct('Mach', [0.0 0.5 0.8 1.0 1.2 2.0 3.0 5.0]', 'AoA', [0 2 5 10 15], ...
    'Cd', [0.30 0.31 0.34 0.42 0.55; 0.28 0.29 0.33 0.41 0.54; 0.30 0.32 0.36 0.45 0.60; ...
           0.55 0.57 0.62 0.73 0.90; 0.60 0.62 0.67 0.78 0.96; 0.45 0.47 0.51 0.61 0.76; ...
           0.35 0.37 0.41 0.50 0.64; 0.28 0.30 0.33 0.41 0.53]);

cfg.GUID = struct('AZ', 1.5707963, 'timeHS_Sep_control', 180, 'flux_HS_Sep', 1135);

cfg.GUIDANCE_VARS = struct('zkick', 120, 'pitch_over_starting', 10, ...
    'pitch_c1', -1.0e-4, 'pitch_c2', -1.0e-2, 'transition_starting', 30, ...
    'pitch_rate_transition', 5.0e-3, 'pitch_at_transition', 1.4, ...
    'insertion_starting', 200, 'AoA_rate', 1.0e-3, ...
    'plane_controller_kp', 0.5, 'plane_controller_kd', 0.1, 'plane_controller_ki', 0.01);

cfg.MIS = struct('apogee_altitude_target', 400000, ...
    'perigee_altitude_target', 400000, 'target_orbital_inclination', 0.49741883);

cfg.design_variables.zkick                 = struct('x0', 120, 'lb', 20,   'ub', 180);
cfg.design_variables.pitch_over_starting   = struct('x0', 10,  'lb', 5,    'ub', 40);
cfg.design_variables.pitch_c1              = struct('x0', -1,  'lb', -2.5, 'ub', -0.2);
cfg.design_variables.pitch_c2              = struct('x0', 0,   'lb', -1,   'ub', 0);
cfg.design_variables.transition_starting   = struct('x0', 30,  'lb', 5,    'ub', 60);
cfg.design_variables.pitch_rate_transition = struct('x0', 0,   'lb', 0,    'ub', 2.5);
cfg.design_variables.insertion_starting    = struct('x0', 200, 'lb', 5,    'ub', 300);
cfg.design_variables.AoA_rate              = struct('x0', 0,   'lb', -5,   'ub', 5);
cfg.design_variables.plane_controller_kp   = struct('x0', 0.5, 'lb', 0.25, 'ub', 0.75);
cfg.design_variables.Mpayload              = struct('x0', 4000, 'lb', 4000, 'ub', 30000);

cfg.opts = struct();
% assoluti: 3% dei target di missione (perigeo/apogeo [m], inclinazione [rad])
cfg.opts.tol_con = 0.03 * [cfg.MIS.perigee_altitude_target; ...
                            cfg.MIS.apogee_altitude_target; ...
                            cfg.MIS.target_orbital_inclination];
cfg.opts.mode      = 'continuation';   % unica differenza rispetto a driver_giano.m
cfg.opts.seed      = 1;
cfg.opts.log_level = 1;
% n_stage/stage_eval/... NON impostati: restano sui default di giano.m
% (n_stage=8, stage_eval=2500, rif. CLAUDE.md S11 "RELEASE 2.0.0" per la
% derivazione di ciascun valore), nessun max_eval qui -- campo ignorato
% in modalita' continuation (usa stage_eval*n_stage, non max_eval).

fprintf('Lancio giano() -- continuation ratchet, n_stage default...\n');
out = giano(cfg);

fprintf('\n=== risultato ===\n');
fprintf('Mpayload    = %.1f kg\n', out.Mpayload);
fprintf('feasible    = %d\n', out.feasible);
fprintf('n_eval      = %d\n', out.n_eval);
fprintf('n_stage_eseguiti = %d\n', out.n_iter);
fprintf('stop_reason = %s\n', out.stop_reason);

fprintf('\nstage_log [stadio, lb_pl, x0_pl, pl_stadio, pl_dopo_push, feasible]:\n');
disp(out.stage_log);

if ~isempty(out.RES)
    fprintf('Apogeo raggiunto       = %.1f m   (target %.1f m)\n', ...
        out.RES.theApogeeAltitude(end), cfg.MIS.apogee_altitude_target);
    fprintf('Perigeo raggiunto      = %.1f m   (target %.1f m)\n', ...
        out.RES.thePerigeeAltitude(end), cfg.MIS.perigee_altitude_target);
    fprintf('Inclinazione raggiunta = %.6f rad (target %.6f rad)\n', ...
        out.RES.theInclination(end), cfg.MIS.target_orbital_inclination);
else
    fprintf('Nessun punto feasible mai certificato: out.RES vuoto.\n');
end
