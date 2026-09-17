function seed_sensitivity_driver()
% SEED_SENSITIVITY_DRIVER  Sensibilita' al seed di driver_giano.m (v1.0.0).
%
%   Stesso cfg LETTERALE di driver_giano.m (Falcon 9-like,
%   TSTO/input/validation_test_2, rif. giano-design.md), single-run
%   CMA-ES+ARCH, max_eval=2000, nessun plotting -- ripetuto per
%   seed=1..10 (cfg.opts.seed varia, tutto il resto invariato).
%
%   Pattern preso da real_case/compare_continuation_multiseed.m (loop
%   seed, struct di righe, CSV+MD in results/), adattato a giano()
%   single-run invece di run_continuation() -- qui non serve la logica
%   di backup/restore di warm_start.mat: giano single-run non lo tocca.
%
%   Function (non script): funzioni ausiliarie locali non supportate in
%   coda a uno script in Octave (stesso motivo gia' dichiarato in
%   compare_continuation_multiseed.m).
%
%   Output: results/giano_seed_sensitivity.{csv,md}
%
%   Uso: lanciare da Octave/MATLAB con questo file come working
%   directory (o comunque dalla cartella giano/ del pacchetto), come
%   driver_giano.m:
%     seed_sensitivity_driver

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
    cfg.opts.tol_con = 0.03 * [cfg.MIS.perigee_altitude_target; ...
                                cfg.MIS.apogee_altitude_target; ...
                                cfg.MIS.target_orbital_inclination];
    cfg.opts.log_level = 0;   % nessun bisogno del log per-eval qui
    cfg.opts.max_eval  = 2000;

    % === sweep seed ==========================================================
    seeds = 1:10;
    n = numel(seeds);
    rows = struct('seed', cell(1, n), 'mpayload', cell(1, n), 'feasible', cell(1, n), ...
        'n_eval', cell(1, n), 'n_restarts', cell(1, n), 'stop_reason', cell(1, n), ...
        'wall_clock_s', cell(1, n));

    for k = 1:n
        cfg.opts.seed = seeds(k);
        fprintf('\n##### seed=%d #####\n', seeds(k));
        t0 = tic;
        out = giano(cfg);
        wall_clock_s = toc(t0);

        rows(k).seed = seeds(k);
        rows(k).mpayload = out.Mpayload;
        rows(k).feasible = out.feasible;
        rows(k).n_eval = out.n_eval;
        rows(k).n_restarts = out.n_restarts;
        rows(k).stop_reason = out.stop_reason;
        rows(k).wall_clock_s = wall_clock_s;

        fprintf('>>> seed=%d: Mpayload=%.6g feasible=%d n_eval=%d n_restarts=%d stop=%s wall=%.1fs\n', ...
            seeds(k), out.Mpayload, out.feasible, out.n_eval, out.n_restarts, out.stop_reason, wall_clock_s);
    end

    % === output CSV ==========================================================
    results_dir = fullfile(root, 'results');
    if exist(results_dir, 'dir') ~= 7
        mkdir(results_dir);
    end
    csv_out = fullfile(results_dir, 'giano_seed_sensitivity.csv');
    fid = fopen(csv_out, 'w');
    fprintf(fid, 'seed,mpayload_kg,feasible,n_eval,n_restarts,stop_reason,wall_clock_s\n');
    for k = 1:n
        fprintf(fid, '%d,%.6g,%d,%d,%d,%s,%.3f\n', ...
            rows(k).seed, rows(k).mpayload, rows(k).feasible, rows(k).n_eval, ...
            rows(k).n_restarts, rows(k).stop_reason, rows(k).wall_clock_s);
    end
    fclose(fid);
    fprintf('\nCSV scritto: %s\n', csv_out);

    % === output Markdown =====================================================
    mp = [rows.mpayload];
    ne = [rows.n_eval];
    wc = [rows.wall_clock_s];
    fe = [rows.feasible];

    cv_mp = std(mp) / mean(mp);
    cv_ne = std(ne) / mean(ne);

    md_out = fullfile(results_dir, 'giano_seed_sensitivity.md');
    fid = fopen(md_out, 'w');
    fprintf(fid, '# Sensibilita'' al seed -- driver_giano.m (giano() single-run)\n\n');
    fprintf(fid, 'Stesso cfg di `giano/driver_giano.m` (Falcon 9-like, validation_test_2), ');
    fprintf(fid, 'CMA-ES+ARCH single-run, `max_eval=2000`, ripetuto per seed=1..%d ', n);
    fprintf(fid, '(nessun altro parametro variato).\n\n');

    fprintf(fid, '| seed | Mpayload [kg] | feasible | n_eval | n_restarts | stop_reason | wall_clock [s] |\n');
    fprintf(fid, '|---|---|---|---|---|---|---|\n');
    for k = 1:n
        fprintf(fid, '| %d | %.6g | %d | %d | %d | %s | %.1f |\n', ...
            rows(k).seed, rows(k).mpayload, rows(k).feasible, rows(k).n_eval, ...
            rows(k).n_restarts, rows(k).stop_reason, rows(k).wall_clock_s);
    end
    fprintf(fid, '\n');

    fprintf(fid, '## Aggregato\n\n');
    fprintf(fid, '- Mpayload: mediana=%.6g kg, media=%.6g kg, min=%.6g kg, max=%.6g kg, std=%.6g kg, CV=%.1f%%\n', ...
        median(mp), mean(mp), min(mp), max(mp), std(mp), 100 * cv_mp);
    fprintf(fid, '- n_eval: mediana=%.0f, media=%.0f, std=%.0f, CV=%.1f%%\n', ...
        median(ne), mean(ne), std(ne), 100 * cv_ne);
    fprintf(fid, '- wall clock: mediana=%.1fs, media=%.1fs\n', median(wc), mean(wc));
    fprintf(fid, '- feasible: %d/%d seed\n', sum(fe), n);
    fclose(fid);
    fprintf('Markdown scritto: %s\n', md_out);
end
