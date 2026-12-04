function [t, y, x, sysSim, u] = simularSistema(sys, simul, modo, K, opcoesAnim)
%SIMULARSISTEMA Simula o modelo da suspensao em malha aberta ou fechada.
%
%   [t, y, x, sysSim, u] = simularSistema(sys, simul, "aberta")
%   [t, y, x, sysSim, u] = simularSistema(sys, simul, "fechada", K)
%   ... = simularSistema(sys, simul, modo, K, opcoesAnim)
%       opcoesAnim: struct passada a exemploSimulacao (ex.: gravarVideo,
%       ficheiroVideo, velocidadeReproducao). Em malha aberta use K = [].
%
% Na malha fechada, a forca do atuador e definida por F = -K*x.
% K deve ser o vetor de ganhos CONTINUO (calculado com A e B continuas).

if nargin < 3 || isempty(modo)
    modo = "aberta";
end

modo = lower(string(modo));

switch modo
    case {"aberta", "open"}
        % Sem o F
        A_sim = sys.A;
        B_sim = sys.B(:, [1 3]);    % entradas: zE e 1
        C_sim = sys.C;
        D_sim = sys.D(:, [1 3]);
        K = zeros(1, size(sys.A, 1));

    case {"fechada", "closed"}
        if nargin < 4 || isempty(K)
            error("Para a malha fechada, forneca o ganho K de realimentacao.");
        end
        if ~isvector(K) || numel(K) ~= size(sys.A, 1)
            error("K deve ser um vetor com %d elementos.", size(sys.A, 1));
        end
        K = reshape(K, 1, []);

        A_sim = sys.A - sys.B(:, 2) * K;
        B_sim = sys.B(:, [1 3]);
        C_sim = sys.C;
        D_sim = sys.D(:, [1 3]);

        % Verificacao: um K errado (ex.: calculado com matrizes discretas)
        % da uma malha fechada instavel e NaN na simulacao.
        if any(real(eig(A_sim)) >= 0)
            error("Malha fechada instavel: confirme que K foi calculado com A e B continuas.");
        end

    otherwise
        error("Modo invalido. Use ""aberta"" ou ""fechada"".");
end

sysSim = ss(A_sim, B_sim, C_sim, D_sim);

% Equilibrio estatico (so gravidade, estrada no valor inicial):
% 0 = A_sim*xEq + B_sim*u(0). E a referencia "repouso" da animacao.
xEq = -A_sim \ (B_sim * simul.u(1, :).');

% Estado inicial:
%  - por omissao, molas sem deformacao (x0 = 0), como no artigo: o carro
%    cai sob o proprio peso e ressalta antes de assentar;
%  - simul.x0 = "equilibrio": comeca ja assente, sem o ressalto;
%  - simul.x0 = vetor 4x1: qualquer outro estado inicial.
if ~isfield(simul, "x0") || isempty(simul.x0)
    x0 = zeros(size(A_sim, 1), 1);
elseif (ischar(simul.x0) || isstring(simul.x0)) && simul.x0 == "equilibrio"
    x0 = xEq;
else
    x0 = simul.x0(:);
end
[y, t, x] = lsim(sysSim, simul.u, simul.t, x0);
u = simul.u;

F = -(K * x.').';                   % forca do atuador (zero em malha aberta)

points = struct("t", t, "y", y, "x", x, "u", u);
points.xEq = xEq;                    % repouso (desenho e graficos em desvios)
if modo == "fechada" || modo == "closed"
    points.F = F;                    % mostra a seta e o grafico da forca
end
if nargin < 5 || isempty(opcoesAnim)
    opcoesAnim = struct();
end
exemploSimulacao(points, opcoesAnim);
%exemploSimulacao_(points, 'antiga');

end