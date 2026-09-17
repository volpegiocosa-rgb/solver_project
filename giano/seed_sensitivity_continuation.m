function seed_sensitivity_continuation(seeds, opts_override, label)
% SEED_SENSITIVITY_CONTINUATION  Sensibilita' al seed di giano() in
%   modalita' 'continuation' (rif. giano/driver_giano_continuation.m),
%   controparte di seed_sensitivity_driver.m (che copre il single-run).
%
%   Stesso cfg fisico di driver_giano.m/driver_giano_continuation.m
%   (Falcon 9-like, validation_test_2), cfg.opts.mode='continuation'.
%   opts_override (struct, opzionale) sovrascrive campi di cfg.opts
%   dopo la costruzione base (es. struct('patience',9,'n_stage',8)) --
%   permette di ripetere l'esperimento con parametri di continuazione
%   diversi (obiettivo: CV(Mpayload) < 10%, rif. CLAUDE.md/sessione
%   "seed-sensitivity") senza duplicare lo script per ogni tentativo.
%   label (stringa, opzionale, default 'default') etichetta il file di
%   output cosi' esperimenti diversi non si sovrascrivono a vicenda.
%
%   RESUMIBILE per costruzione: ogni riga viene APPESA al CSV subito
%   dopo il seed corrispondente (non solo a fine loop, a differenza di
%   seed_sensitivity_driver.m) -- un run di continuazione costa
%   90-200s/seed (multi-stadio, non 13-20s del single-run), un run
%   completo a 10 seed puo' superare il timeout di una singola chiamata
%   in background. Se interrotto, un secondo lancio con lo stesso
%   argomento (o senza, default 1:10) salta i seed gia' presenti nel
%   CSV e completa solo quelli mancanti.
%
%   Uso: seed_sensitivity_continuation()                       % default, seeds=1:10
%        seed_sensitivity_continuation(1:5)                    % subset esplicito
%        seed_sensitivity_continuation(1:10, struct('patience',9), 'nopatience')
%
%   Output: results/giano_seed_sensitivity_continuation_<label>.csv (append)

    if nargin < 1 || isempty(seeds)
        seeds = 1:10;
    end
    if nargin < 2
        opts_override = struct();
    end
    if nargin < 3 || isempty(label)
        label = 'default';
    end

    here = fileparts(mfilename('fullpath'));
    root = fullfile(here, '..');

    addpath(root);
    addpath(here);
    addpath(fullfile(root, 'core'));
    addpath(fullfile(root, 'constraints'));
    addpath(fullfile(root, 'io'));
    addpath(fullfile(root, 'de'));
    addpath(fullfile(root, 'TSTO', 'source'), '-end');
    addpath(fullfile(root, 'TSTO', 'source', 'native'), '-end');

    results_dir = fullfile(root, 'results');
    if exist(results_dir, 'dir') ~= 7
        mkdir(results_dir);
    end
    csv_out = fullfile(results_dir, sprintf('giano_seed_sensitivity_continuation_%s.csv', label));

    % === seed gia' presenti (per resume) ====================================
    done_seeds = [];
    if exist(csv_out, 'file') == 2
        fid = fopen(csv_out, 'r');
        fgetl(fid);   % header
        while true
            line = fgetl(fid);
            if ~ischar(line)
                break;
            end
            parts = strsplit(line, ',');
            done_seeds(end + 1) = str2double(parts{1}); %#ok<AGROW>
        end
        fclose(fid);
    else
        fid = fopen(csv_out, 'w');
        fprintf(fid, 'seed,mpayload_kg,feasible,n_eval,n_stage,stop_reason,wall_clock_s\n');
        fclose(fid);
    end

    seeds_to_run = seeds(~ismember(seeds, done_seeds));
    if isempty(seeds_to_run)
        fprintf('Tutti i seed richiesti sono gia'' presenti in %s.\n', csv_out);
        return;
    end
    fprintf('Seed da eseguire: %s (gia'' presenti: %s)\n', ...
        mat2str(seeds_to_run), mat2str(intersect(seeds, done_seeds)));

    % === cfg: IDENTICO a driver_giano_continuation.m ========================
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
    cfg.opts.mode      = 'continuation';
    cfg.opts.log_level = 0;

    ov_fields = fieldnames(opts_override);
    for k = 1:numel(ov_fields)
        cfg.opts.(ov_fields{k}) = opts_override.(ov_fields{k});
    end

    % === sweep seed (resumibile, append per riga) ===========================
    for k = 1:numel(seeds_to_run)
        s = seeds_to_run(k);
        cfg.opts.seed = s;
        fprintf('\n##### seed=%d #####\n', s);
        t0 = tic;
        out = giano(cfg);
        wall_clock_s = toc(t0);

        fid = fopen(csv_out, 'a');
        fprintf(fid, '%d,%.6g,%d,%d,%d,%s,%.3f\n', ...
            s, out.Mpayload, out.feasible, out.n_eval, out.n_iter, out.stop_reason, wall_clock_s);
        fclose(fid);

        fprintf('>>> seed=%d: Mpayload=%.6g feasible=%d n_eval=%d n_stage=%d stop=%s wall=%.1fs\n', ...
            s, out.Mpayload, out.feasible, out.n_eval, out.n_iter, out.stop_reason, wall_clock_s);
    end

    fprintf('\nCSV aggiornato: %s\n', csv_out);
end
