function exemploSimulacao(points, opcoes)
% EXEMPLOSIMULACAO  Animação da suspensão de 1/4 de veículo + gráficos sincronizados.
%
%   exemploSimulacao(points)
%   exemploSimulacao(points, opcoes)
%
%   points (igual a versão do Copilot):
%     points.t   vetor de tempo [s]
%     points.u   entradas; a 1a coluna e a estrada zE [m]
%     points.y   saída: posição da carroçaria zC [m]
%     points.x   estados; a 2a coluna e a posição da roda zR [m]
%     points.F   (opcional) força do atuador [N] -> mostra seta e gráfico de F
%     points.xEq (opcional) estado de equilíbrio estático -> referência "repouso"
%
%   opcoes (todos os campos são opcionais):
%     escala               fator de exagero vertical (vazio = automático)
%     velocidadeVisual     velocidade a que a estrada desfila no desenho [m/s]
%                          (só afeta o desenho; a roda segue sempre zE(t))
%     velocidadeReproducao 1 = tempo real, 0.5 = câmara lenta, 2 = acelerado
%     fps                  frames por segundo da animação
%     gravarVideo          true -> grava MP4 (para a apresentação / Mural)
%     ficheiroVideo        nome do ficheiro de vídeo
%     tInicio, tFim        anima só esta janela de tempo [s]
%     tLentoInicio, tLentoFim  janela mostrada em câmara lenta [s]; fora dela
%                          a animação corre a velocidadeReproducao
%     velocidadeLenta      velocidade dentro da janela lenta (ex.: 0.1)
%     limDesl, limCurso,   limites verticais [min max] dos gráficos de
%     limPneu, limForca    deslocamentos [mm], curso [mm], deflexão do pneu
%                          [mm] e força [kN] (vazio = automático). Usar os
%                          mesmos valores em malha aberta e fechada para as
%                          duas animações terem a mesma escala.
%
%   As posições são mostradas como desvios em relação ao equilíbrio estático
%   (points.xEq ou, se não existir, o último instante antes de a estrada
%   mudar), para o carro não aparecer "afundado" pelo peso. Se a simulação
%   começar com as molas sem deformação, vê-se o carro a cair e a ressaltar.
%
%   Exemplo:
%     exemploSimulacao(points, struct("velocidadeReproducao", 0.5, "gravarVideo", true))

if nargin < 2
    opcoes = struct();
end
op = lerOpcoes(opcoes);

close(findall(0, "Type", "figure", "Tag", "suspensionResponse"));
close(findall(0, "Type", "figure", "Tag", "suspensionAnimation"));

%% 1. Dados
t  = points.t(:);
zE = points.u(:, 1);
zC = points.y(:, 1);
zR = points.x(:, 2);
temF = isfield(points, "F") && ~isempty(points.F);
if temF
    F = points.F(:);
else
    F = zeros(size(t));
end

% Solvers de passo variável podem repetir instantes
[t, ia] = unique(t);
zE = zE(ia);  zC = zC(ia);  zR = zR(ia);  F = F(ia);

% Referência: último instante antes de a estrada mudar
iRef = find(abs(zE - zE(1)) > 1e-9, 1) - 1;
if isempty(iRef)
    iRef = numel(t);          % a estrada nunca muda: usa o estado final
elseif iRef < 1
    iRef = 1;                 % a estrada muda logo no início
end
dE = zE - zE(iRef);
if isfield(points, "xEq") && ~isempty(points.xEq)
    dC = zC - points.xEq(1);   % desvio em relação ao equilíbrio estático
    dR = zR - points.xEq(2);
    dE = zE - zE(1);
else
    dC = zC - zC(iRef);
    dR = zR - zR(iRef);
end
curso = dC - dR;              % curso da suspensão
pneu  = dR - dE;              % deflexão do pneu
cursoMax = max(max(abs(curso)), eps);

% Exagero vertical automático: maior desvio ~ 35 cm no desenho
if isempty(op.escala)
    m = max(abs([dE; dC; dR]));
    if m == 0, m = 1e-3; end
    escala = max(1, round(0.35 / m));
else
    escala = op.escala;
end

%% 2. Geometria e cores
g.R     = 0.30;               % raio da roda
g.yC0   = 1.00;               % altura de repouso da base da carroçaria
g.largC = 1.50;  g.altC = 0.40;
g.xMola = -0.40; g.xAmort = 0.40;
g.xLim  = [-2.5 2.5];
g.yChao = -0.9;
xEstr   = linspace(g.xLim(1), g.xLim(2), 300);
espaco  = 0.5;                % espaçamento das marcas no asfalto
xMarcas0 = g.xLim(1):espaco:(g.xLim(2) - espaco);
th = linspace(0, 2*pi, 60);

cor.estrada = [0.10 0.10 0.10];
cor.asfalto = [0.60 0.60 0.63];
cor.carr    = [0.16 0.40 0.75];
cor.roda    = [0.85 0.45 0.10];
cor.curso   = [0.50 0.20 0.65];
cor.F       = [0.10 0.60 0.30];

fig = figure("Tag", "suspensionAnimation", "Name", "Simulação da suspensão", ...
    "Color", "w", "Position", [60 60 1280 660]);
try
    theme(fig, "light");   % Matlab em modo escuro (R2025a+): força tema claro
catch
    % versões anteriores não têm tema escuro: nada a fazer
end

%% 3. Painel da animação (esquerda)
axA = axes(fig, "Position", [0.02 0.06 0.52 0.86]);
hold(axA, "on"); axis(axA, "equal"); axis(axA, "off");
xlim(axA, g.xLim); ylim(axA, [g.yChao 2.3]);
esconderBarra(axA);
title(axA, sprintf("Suspensão (vertical \\times%d)", escala), ...
    "FontSize", 13, "Color", [0.1 0.1 0.1]);

yE0 = escala * estradaEm(t, dE, t(1) + xEstr / op.velocidadeVisual);
hAsf  = patch(axA, [xEstr, g.xLim(2), g.xLim(1)], [yE0, g.yChao, g.yChao], ...
    cor.asfalto, "EdgeColor", "none");
hEstr = plot(axA, xEstr, yE0, "Color", cor.estrada, "LineWidth", 2.5);
hMarc = plot(axA, xMarcas0, zeros(size(xMarcas0)), "s", "MarkerSize", 5, ...
    "MarkerFaceColor", "w", "MarkerEdgeColor", "none");
text(axA, g.xLim(1) + 0.05, g.yChao + 0.10, ...
    "Mola: vermelho = comprimida, azul = distendida", ...
    "Color", "w", "FontSize", 9);

% Linha de referência da carroçaria em repouso
plot(axA, [-1.0 1.0], [g.yC0 g.yC0], "--", "Color", [0.6 0.6 0.6]);
text(axA, -1.05, g.yC0, "repouso", "Color", [0.5 0.5 0.5], "FontSize", 9, ...
    "HorizontalAlignment", "right");          % a esquerda, longe da seta de F

hMola  = plot(axA, 0, 0, "LineWidth", 2.5);
hCil   = plot(axA, [0 0], [0 0], "Color", [0.25 0.25 0.25], "LineWidth", 9);
hHaste = plot(axA, [0 0], [0 0], "Color", [0.25 0.25 0.25], "LineWidth", 3);
hEixo  = plot(axA, [0 0], [0 0], "Color", [0.35 0.35 0.35], "LineWidth", 5);
hPneu  = patch(axA, g.R*cos(th), g.R*sin(th), [0.12 0.12 0.12], "EdgeColor", "none");
hJante = patch(axA, 0.55*g.R*cos(th), 0.55*g.R*sin(th), cor.roda, "EdgeColor", "none");
hCarr  = patch(axA, [0 0 0 0], [0 0 0 0], cor.carr, "EdgeColor", "k");
hCab   = patch(axA, [0 0 0 0], [0 0 0 0], [0.75 0.85 0.95], "EdgeColor", "k");

if temF
    escalaF = 0.5 / max(max(abs(F)), eps);   % maior força -> seta de 0.5
    hF    = quiver(axA, 1.0, 0, 0, 0, 0, "Color", cor.F, "LineWidth", 3, ...
        "MaxHeadSize", 0.8);
    hFtxt = text(axA, 1.1, 0, "", "Color", cor.F, "FontWeight", "bold");
end

hInfo = text(axA, g.xLim(1) + 0.05, 2.25, "", "VerticalAlignment", "top", ...
    "FontName", "monospaced", "FontSize", 10, "Interpreter", "none", ...
    "Color", [0.1 0.1 0.1]);

%% 4. Gráficos sincronizados (direita)
axG1 = axes(fig, "Position", [0.61 0.70 0.36 0.22]);
G(1) = criarGrafico(axG1, t, 1000*[dE dR dC], [cor.estrada; cor.roda; cor.carr], ...
    ["Estrada z_E", "Roda z_R", "Carroçaria z_C"], "Deslocamento [mm]", op.limDesl);
title(axG1, "Deslocamentos");

axG2 = axes(fig, "Position", [0.61 0.40 0.36 0.22]);
G(2) = criarGrafico(axG2, t, 1000*curso, cor.curso, "z_C - z_R", "Curso [mm]", op.limCurso);
title(axG2, "Curso da suspensão");

axG3 = axes(fig, "Position", [0.61 0.10 0.36 0.22]);
if temF
    G(3) = criarGrafico(axG3, t, F/1000, cor.F, "F", "Força [kN]", op.limForca);
    title(axG3, "Força do atuador");
else
    G(3) = criarGrafico(axG3, t, 1000*pneu, cor.roda, "z_R - z_E", "Deflexão [mm]", op.limPneu);
    title(axG3, "Deflexão do pneu (aderência)");
end
xlabel(axG3, "Tempo [s]");

%% 5. Ciclo de animação (sincronizado com o relógio)
fps = op.fps;
tIni = max(t(1), op.tInicio);
tFin = min(t(end), op.tFim);
tFr = instantesFrames(tIni, tFin, fps, op);
if tIni > t(1) || tFin < t(end)
    set([axG1 axG2 axG3], "XLim", [tIni tFin]);   % gráficos mostram só a janela animada
end
if op.gravarVideo
    vw = VideoWriter(op.ficheiroVideo, "MPEG-4");
    vw.FrameRate = fps;
    open(vw);
end

tic;
for j = 1:numel(tFr)
    if ~isvalid(fig)
        break;                                 % figura fechada pelo utilizador
    end
    tAlvo = (j - 1) / fps;
    if ~op.gravarVideo && j < numel(tFr) && toc > tAlvo + 1/fps
        continue;                              % atrasado: salta este frame
    end

    tk  = tFr(j);
    i   = find(t <= tk, 1, "last");
    dEk = interp1(t, dE, tk);
    dCk = interp1(t, dC, tk);
    dRk = interp1(t, dR, tk);
    Fk  = interp1(t, F,  tk);
    ck  = dCk - dRk;

    % Estrada a desfilar: o ponto x a frente chega a roda em tk + x/v
    yE = escala * estradaEm(t, dE, tk + xEstr / op.velocidadeVisual);
    set(hEstr, "YData", yE);
    set(hAsf,  "YData", [yE, g.yChao, g.yChao]);
    xm = g.xLim(1) + mod(xMarcas0 - g.xLim(1) - op.velocidadeVisual*(tk - t(1)), ...
        g.xLim(2) - g.xLim(1));
    ym = escala * estradaEm(t, dE, tk + xm / op.velocidadeVisual) - 0.15;
    set(hMarc, "XData", xm, "YData", ym);

    % Roda, carroçaria, mola, amortecedor
    yW = g.R + escala*dRk;                     % centro da roda
    yB = g.yC0 + escala*dCk;                   % base da carroçaria
    set(hPneu,  "YData", yW + g.R*sin(th));
    set(hJante, "YData", yW + 0.55*g.R*sin(th));
    set(hEixo,  "XData", [g.xMola g.xAmort], "YData", [yW yW]);

    [xs, ys] = molaXY(g.xMola, yW, yB);
    set(hMola, "XData", xs, "YData", ys, "Color", corMola(ck / cursoMax));
    yMeio = (yW + yB) / 2;
    set(hCil,   "XData", [g.xAmort g.xAmort], "YData", [yW, yMeio + 0.06]);
    set(hHaste, "XData", [g.xAmort g.xAmort], "YData", [yMeio - 0.06, yB]);

    xc = g.largC / 2;
    set(hCarr, "XData", [-xc xc xc -xc], "YData", [yB yB yB+g.altC yB+g.altC]);
    yT = yB + g.altC;
    set(hCab,  "XData", [-0.45 0.55 0.35 -0.30], "YData", [yT yT yT+0.30 yT+0.30]);

    if temF
        yF = yB + g.altC/2;
        set(hF, "YData", yF, "VData", escalaF*Fk);
        set(hFtxt, "Position", [1.1, yF, 0], "String", sprintf("F = %+.2f kN", Fk/1000));
    end

    set(hInfo, "String", sprintf( ...
        "t     = %5.2f s\nzE    = %+6.1f mm\nzR    = %+6.1f mm\nzC    = %+6.1f mm\ncurso = %+6.1f mm", ...
        tk, 1000*dEk, 1000*dRk, 1000*dCk, 1000*ck));

    for n = 1:numel(G)
        atualizarGrafico(G(n), i, tk);
    end

    if op.gravarVideo
        drawnow;
        writeVideo(vw, getframe(fig));
    else
        drawnow limitrate;
        pausa = tAlvo - toc;
        if pausa > 0
            pause(pausa);
        end
    end
end

if op.gravarVideo
    close(vw);
    fprintf("Vídeo gravado em %s\n", op.ficheiroVideo);
end
end

%% ===================== Funções locais =====================

function op = lerOpcoes(opcoes)
% Valores por omissão, substituídos pelos campos que o utilizador passar
op.escala               = [];
op.velocidadeVisual     = 2;
op.velocidadeReproducao = 1;
op.fps                  = 30;
op.gravarVideo          = false;
op.ficheiroVideo        = "suspensao.mp4";
op.tInicio              = -Inf;   % animar só a partir deste instante [s]
op.tFim                 = Inf;    % ... até este instante [s]
op.tLentoInicio         = Inf;    % janela em câmara lenta (por omissão, nenhuma)
op.tLentoFim            = -Inf;
op.velocidadeLenta      = 0.1;
op.limDesl              = [];     % limites verticais dos gráficos (vazio = automático)
op.limCurso             = [];
op.limPneu              = [];
op.limForca             = [];
campos = fieldnames(opcoes);
for k = 1:numel(campos)
    op.(campos{k}) = opcoes.(campos{k});
end
end

function tFr = instantesFrames(tIni, tFin, fps, op)
% Instantes simulados de cada frame: passo = velocidade/fps, com a
% velocidadeLenta dentro da janela [tLentoInicio, tLentoFim]
n = ceil((tFin - tIni) * fps / min(op.velocidadeReproducao, op.velocidadeLenta)) + 2;
tFr = zeros(n, 1);
tk = tIni;  j = 0;
while tk <= tFin + 1e-12
    j = j + 1;
    tFr(j) = tk;
    if tk >= op.tLentoInicio && tk < op.tLentoFim
        tk = tk + op.velocidadeLenta / fps;
    else
        tk = tk + op.velocidadeReproducao / fps;
    end
end
tFr = tFr(1:j);
end

function y = estradaEm(t, dE, tq)
% Altura da estrada nos instantes tq (fora do intervalo: valor da ponta)
tq = min(max(tq, t(1)), t(end));
y  = interp1(t, dE, tq);
end

function G = criarGrafico(ax, t, Y, cores, nomes, rotulo, lim)
% Curva completa em tom claro + curva "desenhada até agora" + cursor de tempo
% lim (opcional): limites verticais [min max]; vazio = automático
hold(ax, "on"); grid(ax, "on"); box(ax, "on");
esconderBarra(ax);
nS = size(Y, 2);
G.lin = gobjects(1, nS);
for s = 1:nS
    c = cores(s, :);
    plot(ax, t, Y(:, s), "Color", c + 0.75*(1 - c), "LineWidth", 1);
    G.lin(s) = plot(ax, t(1), Y(1, s), "Color", c, "LineWidth", 1.8);
end
legend(ax, G.lin, nomes, "Location", "best", "Box", "off", "FontSize", 8);
ylabel(ax, rotulo);
xlim(ax, [t(1) t(end)]);
if nargin >= 7 && ~isempty(lim)
    ylim(ax, lim);                             % escala comum (ex.: MA e MF)
end
yl = ylim(ax);
ylim(ax, yl);                                  % fixa os limites
G.cursor = plot(ax, [t(1) t(1)], yl, "k-", "LineWidth", 1, "HandleVisibility", "off");
G.t = t;
G.Y = Y;
end

function atualizarGrafico(G, i, tk)
for s = 1:numel(G.lin)
    set(G.lin(s), "XData", G.t(1:i), "YData", G.Y(1:i, s));
end
set(G.cursor, "XData", [tk tk]);
end

function esconderBarra(ax)
% Esconde a barra de ferramentas dos eixos (ícones de zoom/pan), que
% aparecia nos frames do vídeo
try
    ax.Toolbar.Visible = "off";
catch
    % versões antigas do Matlab não têm esta barra
end
end

function c = corMola(f)
% f = curso normalizado em [-1, 1]: negativo = comprimida, positivo = distendida
f = max(-1, min(1, f));
cinz = [0.35 0.35 0.35];
azul = [0.20 0.45 0.90];
verm = [0.90 0.20 0.15];
if f >= 0
    c = cinz + f*(azul - cinz);
else
    c = cinz - f*(verm - cinz);
end
end

function [x, y] = molaXY(x0, y1, y2)
% Mola em ziguezague entre y1 e y2, na posição horizontal x0
n = 8;  w = 0.09;
y = linspace(y1, y2, 2*n + 3);
x = x0 + [0, w*(-1).^(1:2*n+1), 0];
end