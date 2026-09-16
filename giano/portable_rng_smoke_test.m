% PORTABLE_RNG_SMOKE_TEST  Check interno di meccanica per giano/portable_rng.m
%   (rif. CLAUDE.md S8: riproducibilita' bit-identica Octave/MATLAB).
%
% NON un test statistico rigoroso (nessuna suite di test nel progetto, stile
%   identico a de/de_smoke_test.m): controlli grossolani di sanita' -- stessa
%   sequenza a parita' di seed, sequenze diverse a seed diversi, media/varianza
%   plausibili, spread uniforme grossolano, parametro 'warmup' (opzionale,
%   rif. prng_seed) cablato correttamente.

    here = fileparts(mfilename('fullpath'));
    addpath(here);

    n_fail = 0;

    R = portable_rng();

    % === 1) stesso seed due volte -> sequenza identica =======================
    fprintf('--- stesso seed, due chiamate ---\n');
    s1 = R.seed(42);
    [a, ~] = R.rand(s1, 1, 100);
    s2 = R.seed(42);
    [b, ~] = R.rand(s2, 1, 100);
    ok = isequal(a, b);
    fprintf('  sequenze identiche: %d\n', ok);
    if ~ok, n_fail = n_fail + 1; end

    % === 2) seed diversi -> sequenze diverse ==================================
    fprintf('--- seed diversi ---\n');
    s1 = R.seed(1);
    s2 = R.seed(2);
    [a, ~] = R.rand(s1, 1, 50);
    [b, ~] = R.rand(s2, 1, 50);
    ok = ~isequal(a, b);
    fprintf('  sequenze diverse: %d\n', ok);
    if ~ok, n_fail = n_fail + 1; end

    % === 3) sanita' statistica randn (N=1e5) ==================================
    fprintf('--- randn: media/varianza ---\n');
    s = R.seed(7);
    [x, ~] = R.randn(s, 1, 1e5);
    m = mean(x);
    sd = std(x);
    ok = abs(m) < 0.05 && abs(sd - 1) < 0.05;
    fprintf('  mean=%.4f std=%.4f entro tolleranza: %d\n', m, sd, ok);
    if ~ok, n_fail = n_fail + 1; end

    % === 4) sanita' statistica rand (N=1e5) ===================================
    fprintf('--- rand: media + spread uniforme ---\n');
    s = R.seed(7);
    [u, ~] = R.rand(s, 1, 1e5);
    m = mean(u);
    ok = abs(m - 0.5) < 0.02;
    edges = linspace(0, 1, 11);
    counts = histc(u, edges);
    counts = counts(1:10);   % scarta il bin degenere dell'estremo destro di histc
    n_expected = numel(u) / 10;
    spread_ok = all(abs(counts - n_expected) < 0.30 * n_expected);
    ok = ok && spread_ok;
    fprintf('  mean=%.4f entro tolleranza: %d | spread istogramma ok: %d\n', ...
        m, abs(m - 0.5) < 0.02, spread_ok);
    if ~ok, n_fail = n_fail + 1; end

    % === 5) parametro warmup cablato correttamente ============================
    fprintf('--- warmup parametrico (rif. CLAUDE.md S1, no magic number) ---\n');
    s_default = R.seed(42);
    s_explicit32 = R.seed(42, 32);   % 32 = default attuale, deve combaciare
    s_explicit0 = R.seed(42, 0);     % warmup diverso, deve divergere
    ok = isequal(s_default, s_explicit32) && ~isequal(s_default, s_explicit0);
    fprintf('  default==warmup(32): %d | default~=warmup(0): %d\n', ...
        isequal(s_default, s_explicit32), ~isequal(s_default, s_explicit0));
    if ~ok, n_fail = n_fail + 1; end

    fprintf('\n=== portable_rng_smoke_test: %d fallimenti ===\n', n_fail);
