function zE = perfilEstrada(t, estrada)
% PERFILESTRADA  Altura da estrada zE(t) [m] para o tipo escolhido em estrada.tipo.
%   Tipos: "artigo", "degrau", "suave", "lombas", "sinusoide", "aleatoria" (ISO 8608).
%   Usada pelo TP.m e pelo gerarFiguras.m.
t = t(:);
switch lower(string(estrada.tipo))
    case "artigo"
        % Caso do artigo: degrau permanente (a estrada sobe e não volta a descer)
        zE = estrada.altura * (t >= estrada.tSobe);

    case "degrau"
        % Lancil: sobe em tSobe, desce em tDesce, transições instantâneas
        zE = estrada.altura * (t >= estrada.tSobe & t < estrada.tDesce);

    case "suave"
        % Lancil com rampas em meio cosseno (sem saltos de posição nem de velocidade)
        zE = estrada.altura * (rampa(t - estrada.tSobe,  estrada.tRampa) ...
                             - rampa(t - estrada.tDesce, estrada.tRampa));

    case "lombas"
        % nLombas lombas curtas: zE = h/2 (1 - cos(2*pi*tau/T)), 0 <= tau <= T
        T  = estrada.comprimento / estrada.v;      % duração de cada lomba [s]
        zE = zeros(size(t));
        for n = 0:estrada.nLombas-1
            tau = t - (estrada.tSobe + n*estrada.espacamento);
            dentro = tau >= 0 & tau <= T;
            zE(dentro) = zE(dentro) + estrada.alturaLomba/2 * (1 - cos(2*pi*tau(dentro)/T));
        end

    case "sinusoide"
        % Estrada ondulada: frequência de excitação f = v / comprimento de onda
        f  = estrada.v / estrada.comprimentoOnda;
        dentro = t >= estrada.tSobe & t < estrada.tDesce;
        zE = zeros(size(t));
        zE(dentro) = estrada.amplitudeOnda * sin(2*pi*f*(t(dentro) - estrada.tSobe));

    case "aleatoria"
        % Estrada ISO 8608 gerada por ruído branco filtrado:
        %   dzE/dt = -2*pi*n00*v*zE + 2*pi*n0*sqrt(Gd*v)*w(t)
        % n0 = 0.1 ciclos/m (frequência espacial de referência),
        % n00 = 0.011 ciclos/m (frequência de corte), Gd = rugosidade da classe.
        Gd  = containers.Map({'A','B','C','D'}, {16e-6, 64e-6, 256e-6, 1024e-6});
        Gd0 = Gd(char(upper(estrada.classeISO)));   % [m^3]
        n0 = 0.1;  n00 = 0.011;  v = estrada.v;
        dtE = t(2) - t(1);
        rng(estrada.semente);
        w  = randn(size(t));
        zE = zeros(size(t));
        for k = 1:numel(t)-1
            if t(k) >= estrada.tSobe && t(k) < estrada.tDesce
                zE(k+1) = zE(k) - dtE*2*pi*n00*v*zE(k) ...
                          + 2*pi*n0*sqrt(Gd0*v)*sqrt(dtE)*w(k);
            else
                zE(k+1) = zE(k) * (t(k) >= estrada.tDesce);   % 0 antes; mantém depois
            end
        end

    otherwise
        error('estrada.tipo deve ser "artigo", "degrau", "suave", "lombas", "sinusoide" ou "aleatoria".');
end
end

function s = rampa(tau, Tr)
% Transição suave de 0 para 1 em Tr segundos: s = (1 - cos(pi*tau/Tr))/2
x = min(max(tau / Tr, 0), 1);
s = 0.5 * (1 - cos(pi * x));
end