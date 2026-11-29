%% Variáveis do sistema
mc = 290; mr = 40;          % massas [kg]
ks = 23500; kp = 190000;    % rigidezes [N/m]
bs = 500; bp = 1120;        % amortecimentos [Ns/m]
                            % (a Tabela 1 do artigo diz 1220, mas a eq. (14)
                            %  só se obtém com 1120: gralha do artigo)
g  = 9.81;                  % gravidade [m/s²]

%x1 = zC; x2 = zR; x3 = zC'; x4 = zR' - (bs/mr)(zC-zR) + (bp/mr)(zR-zE)
%u1 = zE; u2 = F; u3 = 1;
%y1 = zC;

%% Espaço de estados
A = [ 0                        0                                        1       0
      bs/mr                   -(bs+bp)/mr                               0       1
      bs^2/(mc*mr) - ks/mc    -(bs^2/(mc*mr) + bs*bp/(mc*mr) - ks/mc)  -bs/mc  bs/mc
      ks/mr                   -(ks+kp)/mr                               0       0 ];
% Colunas de B: [zE, F, 1]
B = [0                 0             0;
     bp/mr             0             0;
     bs*bp/(mc*mr)     1/mc         -g;     
     kp/mr             -1/mr        -g];
C = [1 0 0 0];
D = [0 0 0];
sys = ss(A, B, C, D);

%% Análise de polos e parametros do sistema
[wn, zeta, polos] = damp(sys);
f = wn ./ (2*pi);
T = 1 ./ f;
ts = 4 ./ (-real(polos));
disp(table(polos, wn, zeta, f, T, ts, ...
            'VariableNames', {'Polos','wn (rad/s)', 'zeta', 'f (HZ)', 'T (s)', 'ts (s)'}))

%% Perfil da estrada
% estrada.tipo:
%   "degrau"    -> lancil vertical (como no artigo)
%   "suave"     -> rampa em cosseno com duração estrada.tRampa
%   "lombas"    -> sequência de lombas curtas e rápidas (meio cosseno)
%   "sinusoide" -> estrada ondulada, frequência f = v/comprimento
%   "aleatoria" -> estrada irregular realista (norma ISO 8608)
estrada.tipo   = "suave";  % tipo de estrada
estrada.v      = 10;     % velocidade do carro [m/s] (10 m/s = 36 km/h)
estrada.tSobe  = 5;      % início da perturbação [s]
estrada.tDesce = 10;     % fim da perturbação ("degrau", "suave", "sinusoide", "aleatoria") [s]

% "degrau" e "suave"
estrada.altura = 0.05;   % altura da lomba [m]
estrada.tRampa = 0.2;    % duração de cada rampa no modo "suave" [s]

% "lombas": duração de cada lomba = comprimento / v (0.3 m a 10 m/s = 30 ms)
estrada.alturaLomba = 0.02;   % altura de cada lomba [m]
estrada.comprimento = 0.3;    % comprimento de cada lomba [m]
estrada.nLombas     = 5;      % número de lombas
estrada.espacamento = 0.5;    % tempo entre lombas [s]

% "sinusoide": frequência de excitação f = v / comprimentoOnda
%   modo da carroçaria ~1.35 Hz -> comprimentoOnda = v/1.35 ~ 7.4 m (a carroçaria entra em ressonância)
%   modo da roda       ~11.6 Hz -> comprimentoOnda = v/11.6 ~ 0.86 m (a roda entra em ressonância)
%   ondas muito curtas (< 0.5 m, > 20 Hz): a suspensão filtra quase tudo
estrada.amplitudeOnda  = 0.01;  % amplitude da onda [m]
estrada.comprimentoOnda = 7.4;  % comprimento de onda [m]

% "aleatoria": classe da estrada ISO 8608 ("A" muito boa ... "D" má)
estrada.classeISO = "B";
estrada.semente   = 1;        % semente do gerador aleatório (resultados repetíveis)

%% Simulação em malha aberta (validação)
tFim = 15;           % tempo final [s]
dt = 0.001;          % passo de integração [s]
t = (0:dt:tFim)';    % tempo da simulação [s]
zE = perfilEstrada(t, estrada);
u = [zE, ones(size(t))];       % entradas: [zE, 1]

sysMA = ss(A, [B(:,1) B(:,3)], C, 0);
yMA = lsim(sysMA, u, t);
Eq0 = -A \ B(:,3);                           % equilíbrio com zE = 0
Eq5 = -A \ (B(:,3) + 0.05*B(:,1));           % equilíbrio com zE = 50 mm
fprintf('\n--- Validação de malha aberta ---\n');
fprintf('zC em regime: %.2f cm (artigo: -13.8) | após degrau: %.2f cm (artigo: -8.8)\n', ...
        100*Eq0(1), 100*Eq5(1));
figure('Name','Malha aberta');
plot(t, 100*yMA, 'm'); grid on;
xlabel('t (s)'); ylabel('z_C (cm)'); title('Malha aberta (comparar com Fig. 4 do artigo)');

%% Controlabilidade
Mc = ctrb(A, B(:,2));
fprintf('\n--- Controlabilidade ---\n');
fprintf('rank(Mc) = %d (precisa de ser 4)\n', rank(Mc));

%% Colocação de polos (contínuo)
p = [-200 -30 -30 -30];                 % polos desejados (plano s)
PhiA = real(poly(p));                   % polinómio característico desejado
phi  = polyvalm(PhiA, A);               % phi(A)
K_manual = [0 0 0 1] / Mc * phi;        % fórmula de Ackermann "à mão"
K = acker(A, B(:,2), p);                % o mesmo com acker

fprintf('\n--- Colocação de polos (contínuo) ---\n');
disp('Polinómio desejado phi(s):'); disp(PhiA);
disp('K manual:'); disp(K_manual);
disp('K (acker):'); disp(K);               % deve dar a eq. (22) do artigo
disp('Polos em malha fechada eig(A - B2*K):'); disp(eig(A - B(:,2)*K));

%% Discretização e escolha de Ts
% Polo mais rápido: -200 rad/s -> constante de tempo 5 ms.
% Regra prática: amostrar ~10x mais rápido -> Ts <= 0.5 ms a 1 ms.
% (Com Ts = 10 ms o período é MAIOR que essa constante de tempo.)
Ts = 0.001;                       % tempo de amostragem [s]
sysd = c2d(sys, Ts, 'zoh');
disp('Polos discretos eig(Ad) e verificação z = exp(s*Ts):');
disp([eig(sysd.A), exp(eig(A)*Ts)]);
disp('|z| (estável se < 1):'); disp(abs(eig(sysd.A)));

pz = exp(p*Ts);                             % polos desejados no plano z
Kd = acker(sysd.A, sysd.B(:,2), pz);        % ganhos do controlador discreto
fprintf('\n--- Colocação de polos (discreto, Ts = %.1f ms) ---\n', 1000*Ts);
disp('Kd:'); disp(Kd);
disp('Polos discretos desejados:'); disp(pz);
disp('Polos em malha fechada discretos:'); disp(eig(sysd.A - sysd.B(:,2)*Kd));

%% Malha fechada: contínua vs discreta
% Contínua (K)
sysMFc = ss(A - B(:,2)*K, [B(:,1) B(:,3)], eye(4), 0);
[~, ~, xMFc] = lsim(sysMFc, u, t);
FMFc = -(K*xMFc')';

% Discreta (Kd), amostra a amostra, como num microcontrolador
N = size(sysd.A, 1);
td = (0:Ts:tFim)';
ud = [interp1(t, zE, td), ones(size(td))];   % mesma estrada da simulação contínua
x = zeros(N, length(td));
Fd = zeros(1, length(td));
for k = 1:length(td)-1
      Fd(k) = -Kd*x(:,k);
      x(:,k+1) = sysd.A*x(:,k) + sysd.B(:,2)*Fd(k) + sysd.B(:,1)*ud(k,1) + sysd.B(:,3)*ud(k,2);
end
Fd(end) = -Kd*x(:,end);

figure('Name','Malha fechada');
subplot(2,1,1);
plot(t, 100*yMA, t, 100*xMFc(:,1), td, 100*x(1,:), '--', 'LineWidth', 1.2); grid on;
legend('Malha aberta', 'MF contínuo (K)', sprintf('MF discreto (Ts = %.1f ms)', 1000*Ts), 'Location','best');
ylabel('z_C (cm)'); title('Posição da carroçaria');
subplot(2,1,2);
plot(t, FMFc/1000, td, Fd/1000, '--', 'LineWidth', 1.2); grid on;
legend('Contínuo', 'Discreto'); ylabel('F (kN)'); xlabel('t (s)');
title('Força do atuador');

fprintf('zC final: %.2f cm | força máxima: %.1f kN\n', 100*x(1,end), max(abs(Fd))/1000);

%% Animações
if ~exist("animar", "var")
    animar = true;   % false -> não corre as animações (o gerarFiguras.m usa false)
end

if animar
    simul.tFim = tFim;
    simul.dt = dt;
    simul.t = t;
    simul.zE = zE;
    simul.u = u;

    gravar = true;     % false -> só mostra as animações, sem gravar vídeo

    % Lombas e estradas rápidas duram dezenas de milissegundos: a 30 fps, em
    % tempo real, a animação nem as mostraria. Por isso usa câmara lenta,
    % a velocidade real do carro e só uma janela de 3 s.
    if any(estrada.tipo == ["degrau", "suave"])
        anim = struct("velocidadeVisual", 2, "velocidadeReproducao", 1);
    elseif estrada.tipo == "sinusoide" && estrada.v/estrada.comprimentoOnda < 3
        % Onda lenta (ex.: ressonância da carroçaria): basta meia velocidade,
        % mas mostra a janela toda para se ver a oscilação a crescer
        anim = struct("velocidadeVisual", estrada.v, "velocidadeReproducao", 0.5, ...
                      "tInicio", estrada.tSobe - 0.5, "tFim", estrada.tDesce + 1.5);
    else
        anim = struct("velocidadeVisual", estrada.v, "velocidadeReproducao", 0.1, ...
                      "tInicio", estrada.tSobe - 0.5, "tFim", estrada.tSobe + 2.5);
    end
    anim.gravarVideo = gravar;

    % Mesma escala vertical nas duas animações, para se poderem comparar lado a
    % lado. Calculada a partir da resposta passiva (a que se mexe mais na
    % ressonância), a partir do equilíbrio estático, como em simularSistema.
    Bma = B(:, [1 3]);
    [~, ~, xEsc] = lsim(ss(A, Bma, eye(4), 0), u, t, -A \ (Bma * u(1, :).'));
    desvMax = max(abs([xEsc(:,1) - xEsc(1,1); xEsc(:,2) - xEsc(1,2); zE - zE(1)]));
    anim.escala = max(1, round(0.35 / max(desvMax, 1e-3)));

    % O nome do vídeo inclui o tipo de estrada: suspensao_MA_lombas.mp4, etc.
    anim.ficheiroVideo = "suspensao_MA_" + estrada.tipo + ".mp4";
    simularSistema(sys, simul, "aberta", [], anim);
    anim.ficheiroVideo = "suspensao_MF_" + estrada.tipo + ".mp4";
    simularSistema(sys, simul, "fechada", K, anim);
end