function guardarFigura(fig, nome, pasta)
% GUARDARFIGURA  Guarda uma figura num formato próprio para impressão.
%
%   guardarFigura(fig, nome)          -> guarda em img/nome.pdf e img/nome.png
%   guardarFigura(fig, nome, pasta)
%
%   - PDF vetorial: para o LaTeX e para imprimir (não perde qualidade ao
%     ampliar, o texto continua a ser texto)
%   - PNG a 300 dpi: para os slides ou para o Word
%   - fundo branco e tema claro (mesmo com o Matlab em modo escuro)
%   - vírgula decimal nos eixos, só no ficheiro: a figura no ecrã volta ao
%     normal depois de guardada (o zoom continua a funcionar)
%
%   Usada pelo TP.m e pelo gerarFiguras.m. Requer Matlab R2020a ou mais recente.

if nargin < 3 || isempty(pasta)
    pasta = "img";
end
if ~isfolder(pasta)
    mkdir(pasta);
end
nome = string(nome);

set(fig, "Color", "w");
try
    theme(fig, "light");       % Matlab R2025a+ em modo escuro
catch
    % versões anteriores: nada a fazer
end

eixos = findall(fig, "Type", "axes").';
for ax = eixos
    virgula(ax);
end
drawnow;

exportgraphics(fig, fullfile(pasta, nome + ".pdf"), ...
    "ContentType", "vector", "BackgroundColor", "white");
exportgraphics(fig, fullfile(pasta, nome + ".png"), ...
    "Resolution", 300, "BackgroundColor", "white");

% Repõe as etiquetas automáticas no ecrã
for ax = eixos
    ax.XTickLabelMode = "auto";
    ax.YTickLabelMode = "auto";
end
fprintf("Figura guardada: %s (.pdf e .png)\n", fullfile(pasta, nome));
end

function virgula(ax)
% Troca o ponto decimal por vírgula nas etiquetas dos eixos
for eixo = ["X" "Y"]
    lab = ax.(eixo + "TickLabel");
    if ~isempty(lab) && ~all(cellfun(@isempty, cellstr(lab)))
        ax.(eixo + "TickLabel") = strrep(cellstr(lab), ".", ",");
    end
end
end