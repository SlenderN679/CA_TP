function exemploSimulacao_(points, nome)
% EXEMPLOSIMULACAO_  Versão antiga da animação (gerada pelo Copilot), mantida
% para mostrar a evolução do código.
%   exemploSimulacao_(points)          -> só mostra
%   exemploSimulacao_(points, "antiga") -> mostra e grava em img/:
%       antiga_resposta.png  (gráficos da resposta)
%       antiga_animacao.png  (último frame da animação)
%       antiga_animacao.mp4  (vídeo da animação)
if nargin < 2 || isempty(nome)
    gravar = false;
else
    gravar = true;
    pasta = "img";
    if ~isfolder(pasta), mkdir(pasta); end
    base = fullfile(pasta, string(nome));
end

close(findall(0, "Type", "figure", "Tag", "suspensionResponse"));
close(findall(0, "Type", "figure", "Tag", "suspensionAnimation"));

respFigure = figure("Tag", "suspensionResponse", "Name", "Resposta da suspensao", ...
    "Color", "w");
try
    theme(respFigure, "light");   % Matlab em modo escuro (R2025a+): força tema claro
catch
    % versões anteriores não têm tema escuro: nada a fazer
end
subplot(2, 1, 1);
plot(points.t, 1000 * points.u(:, 1), "k", "LineWidth", 1.2);
grid on;
ylabel("Estrada [mm]");
title("Resposta da suspensao a um degrau na estrada");

subplot(2, 1, 2);
plot(points.t, 1000 * points.y, "b", "LineWidth", 1.2);
grid on;
xlabel("Tempo [s]");
ylabel("Carroceria [mm]");
if gravar
    exportgraphics(respFigure, base + "_resposta.png", "Resolution", 300);
end

animationFigure = figure("Name", "Animacao da suspensao", ...
    "Tag", "suspensionAnimation", "Color", "w");
try
    theme(animationFigure, "light");
catch
end
animationAxes = axes(animationFigure);
axis(animationAxes, [-1.5 1.5 -80 120]);
grid(animationAxes, "on");
xlabel(animationAxes, "Posicao horizontal");
ylabel(animationAxes, "Deslocamento vertical [mm]");
title(animationAxes, "Movimento da suspensao");

estrada = 1000 * points.u(1, 1);
carroceria = 1000 * points.y(1);
roda = 1000 * points.x(1, 2);

hold(animationAxes, "on");
estradaPlot = plot(animationAxes, [-1.5 1.5], [estrada estrada], ...
    "k", "LineWidth", 2);
carroceriaPlot = plot(animationAxes, [-0.45 0.45], ...
    [carroceria + 35 carroceria + 35], "b", "LineWidth", 18);
rodaPlot = plot(animationAxes, [-0.25 0.25], [roda + 10 roda + 10], ...
    "ko", "MarkerSize", 18, "MarkerFaceColor", [0.2 0.2 0.2]);
suspensaoPlot = plot(animationAxes, [0 0], [roda + 18 carroceria + 35], ...
    "r", "LineWidth", 2);
tempoText = text(animationAxes, -1.4, 105, ...
    sprintf("t = %.2f s", points.t(1)));
hold(animationAxes, "off");

passo = max(1, round(0.02 / (points.t(2) - points.t(1))));
if gravar
    vw = VideoWriter(base + "_animacao.mp4", "MPEG-4");
    vw.FrameRate = 50;            % 1 frame a cada 20 ms -> vídeo em tempo real
    open(vw);
end
for k = 1:passo:numel(points.t)
    estrada = 1000 * points.u(k, 1);
    carroceria = 1000 * points.y(k);
    roda = 1000 * points.x(k, 2);

    set(estradaPlot, "YData", [estrada estrada]);
    set(carroceriaPlot, "YData", [carroceria + 35 carroceria + 35]);
    set(rodaPlot, "YData", [roda + 10 roda + 10]);
    set(suspensaoPlot, "YData", [roda + 18 carroceria + 35]);
    set(tempoText, "String", sprintf("t = %.2f s", points.t(k)));
    drawnow;                 % sem limitrate: desenha todos os frames
    if gravar
        writeVideo(vw, getframe(animationFigure));
    else
        pause(0.02);         % 20 ms entre frames (o mesmo passo da animação)
    end
end
if gravar
    close(vw);
    exportgraphics(animationFigure, base + "_animacao.png", "Resolution", 300);
    fprintf("Gravado: %s_resposta.png, %s_animacao.png e %s_animacao.mp4\n", base, base, base);
end