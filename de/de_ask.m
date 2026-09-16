% DE_ASK  Mutazione DE/rand/1 + crossover binomiale (rif. piano di sessione "confronto DE vs
%   CMA-ES+ARCH"). Fonte algoritmo (porting concettuale, non di codice): Storn, R. & Price, K.
%   (1997). "Differential Evolution - A Simple and Efficient Heuristic for Global
%   Optimization over Continuous Spaces." J. Global Optim. 11, 341-359.
%
%   Loop esplicito su pop_size (stile coerente con core/cmaes_core.m: leggibilita' contro il
%   riferimento testuale dell'algoritmo conta piu' che vettorizzare la scelta degli indici).
%   Bound handling: UNA sola chiamata a de_reflect_bounds sull'INTERA matrice trial a valle
%   (vettorizzata), non per-colonna dentro il loop.
%
%   RNG portabile (rif. giano/portable_rng.m, CLAUDE.md S8): rng_state viaggia
%   esplicito, nessun rand()/randn()/randperm()/randi() nativo -- per
%   riproducibilita' bit-identica fra Octave e MATLAB.
%
%   INPUT  X  : popolazione corrente, n x pop_size, in [0,1]^n
%          F  : fattore di scala mutazione (> 0)
%          CR : tasso di crossover binomiale, in [0,1]
%          rng_state : stato RNG portabile
%   OUTPUT V  : popolazione trial, n x pop_size, in [0,1]^n (dopo il fold di bound)
%          rng_state : stato RNG aggiornato
function [V, rng_state] = de_ask(X, F, CR, rng_state)
    [n, pop_size] = size(X);
    V = zeros(n, pop_size);
    R = portable_rng();

    for i = 1:pop_size
        pool = 1:pop_size;
        pool(i) = [];
        [r, rng_state] = local_sample_distinct(R, rng_state, pool, 3);   % r1,r2,r3 distinti fra loro e dal target i

        donor = X(:, r(1)) + F * (X(:, r(2)) - X(:, r(3)));

        trial = X(:, i);
        [j_rand, rng_state] = R.randi(rng_state, n, 1, 1);   % prng_randi(s,imax,m,n): imax=n (dimensione DE), m=1,n=1 (shape)
        [u, rng_state] = R.rand(rng_state, n, 1);
        cross = u < CR;
        cross(j_rand) = true;                  % almeno una componente forzata dal donor
        trial(cross) = donor(cross);

        V(:, i) = trial;
    end

    V = de_reflect_bounds(V);
end

function [picked, rng_state] = local_sample_distinct(R, rng_state, pool, count)
% Partial Fisher-Yates: campiona `count` elementi DISTINTI da `pool` senza
% reinserimento, solo via R.rand (portable_rng.m non ha un equivalente di
% randperm per design -- helper locale, non parte dell'interfaccia pubblica
% del modulo, rif. CLAUDE.md S7).
    m = numel(pool);
    picked = zeros(1, count);
    for t = 1:count
        [u, rng_state] = R.rand(rng_state, 1, 1);
        idx = floor(u * (m - t + 1)) + 1;
        picked(t) = pool(idx);
        pool(idx) = pool(m - t + 1);
    end
end
