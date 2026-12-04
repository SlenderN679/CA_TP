%% gravarAnimacaoAntiga.m - grava a animação antiga (Copilot) em MA e MF
% Corre o TP.m sem animações nem gráficos, simula a suspensão passiva
% (malha aberta) e a ativa (malha fechada) e grava, para cada uma, os
% ficheiros da versão antiga da animação (exemploSimulacao_.m) em img/:
%   antiga_MA_<tipo>_resposta.png, antiga_MA_<tipo>_animacao.png/.mp4
%   antiga_MF_<tipo>_resposta.png, antiga_MF_<tipo>_animacao.png/.mp4
% <tipo> é o estrada.tipo escolhido no TP.m (ex.: "artigo").

clear; close all;
animar = false;            % o TP.m não corre as animações novas
guardarGraficos = false;   % nem guarda os seus gráficos
TP;
close all;

% Estado inicial: molas sem deformação, como na versão antiga do Copilot.
% Para começar já assente (dentro dos eixos fixos), trocar pelas linhas
% comentadas.
x0MA = zeros(4, 1);
x0MF = zeros(4, 1);
% x0MA = -A \ (B(:, [1 3]) * u(1, :).');
% x0MF = -(A - B(:,2)*K) \ (B(:, [1 3]) * u(1, :).');

Bs = B(:, [1 3]);
modos = {"MA", A,              x0MA;      % malha aberta (passiva)
         "MF", A - B(:,2)*K,   x0MF};     % malha fechada (ativa)

for i = 1:size(modos, 1)
    [nomeModo, Asim, x0] = modos{i, :};
    [~, tt, xx] = lsim(ss(Asim, Bs, eye(4), 0), u, t, x0);
    points = struct("t", tt, "y", xx(:,1), "x", xx, "u", u);
    exemploSimulacao_(points, "antiga_" + nomeModo + "_" + estrada.tipo);
end