%% Suspensão ativa de 1/4 de veículo: controlo por colocação de polos
% Este live script modeliza a suspensão de um quarto de veículo, projeta um
% controlador por realimentação de estado com colocação de polos (fórmula de
% Ackermann), em contínuo e em discreto, e compara a suspensão passiva com a
% ativa em vários perfis de estrada. O modelo e os parâmetros seguem
% Wéber e Kuczmann (2019), _State Feedback Controller Design of an Active
% Suspension System for Vehicles Using Pole Placement Technique_.
%
% Ficheiros: |TP.mlx| (este live script), |simularSistema.m| (simulação em
% malha aberta ou fechada) e |exemploSimulacao.m| (animação com gráficos
% sincronizados).

%% Variáveis do sistema
% O sistema tem duas massas: a carroçaria $m_c$ (um quarto do carro) e a
% roda $m_r$. Estão ligadas pela mola $k_s$, pelo amortecedor $b_s$ e pelo
% atuador de força $F$. O pneu é modelado pela rigidez $k_p$ e pelo
% amortecimento $b_p$. Os valores são os da Tabela 1 do artigo, com uma
% exceção: $b_p = 1120$ Ns/m em vez de 1220, porque só com 1120 se obtêm as
% matrizes da eq. (14) e os polos da eq. (20) do artigo.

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
% Aplicando as equações de Euler-Lagrange a cada massa obtêm-se as equações
% do movimento, com $z_C$, $z_R$ e $z_E$ as posições da carroçaria, da roda e
% da estrada:
%
% $$m_c \ddot z_C + k_s (z_C - z_R) + b_s (\dot z_C - \dot z_R) + m_c g = F$$
%
% $$m_r \ddot z_R - k_s (z_C - z_R) + k_p (z_R - z_E) - b_s (\dot z_C - \dot z_R) + b_p (\dot z_R - \dot z_E) + m_r g = -F$$
%
% Os estados são $x_1 = z_C$, $x_2 = z_R$, $x_3 = \dot z_C$ e a variável
% auxiliar
%
% $$x_4 = \dot z_R - \frac{b_s}{m_r}(z_C - z_R) + \frac{b_p}{m_r}(z_R - z_E)$$
%
% que absorve os termos dos amortecedores e evita que a derivada da estrada
% $\dot z_E$ apareça como entrada. Assim o modelo aceita um degrau na estrada.
% O resultado é
%
% $$\dot x = A x + B_1 z_E + B_2 F + B_3 \cdot 1$$
%
% em que $B_3$ representa a gravidade. Na matriz |B| do código as colunas são,
% por esta ordem, $B_1$ (estrada), $B_2$ (força) e $B_3$ (gravidade), como
% no relatório.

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
% Os polos em malha aberta são os valores próprios de $A$. Para cada par
% complexo $\lambda = -\sigma \pm j\omega$ calcula-se a frequência natural
% $\omega_n = |\lambda|$, o amortecimento $\zeta = \sigma / |\lambda|$ e o
% tempo de estabelecimento a 2%, $t_s \approx 4/\sigma$.
%
% Resultado esperado: o modo da carroçaria (−0,70 ± 8,46j, 1,35 Hz)
% tem $\zeta$ ≈ 0,08 e demora cerca de 6 s a estabilizar, o que
% justifica o controlador. O modo da roda (−20,4 ± 70,1j) está a
% 11,6 Hz.

[wn, zeta, polos] = damp(sys);
f = wn ./ (2*pi);
T = 1 ./ f;
ts = 4 ./ (-real(polos));
disp(table(polos, wn, zeta, f, T, ts, ...
            'VariableNames', {'Polos','wn (rad/s)', 'zeta', 'f (HZ)', 'T (s)', 'ts (s)'}))

%% Perfil da estrada
% Escolha aqui o perfil da estrada com |estrada.tipo|. A frequência a que um
% perfil excita a suspensão é $f = v / \lambda$, com $v$ a velocidade do carro
% e $\lambda$ o comprimento de onda da estrada.
%
% * |"artigo"|: reproduz a simulação do artigo: molas sem deformação em
% t = 0, degrau permanente de 5 cm aos 10 s e 20 s de simulação.
% * |"degrau"|: lancil vertical de 50 mm, que sobe e volta a descer.
% * |"suave"|: a mesma lomba com rampas em meio cosseno.
% * |"lombas"|: lombas curtas de 2 cm (excitação rápida).
% * |"sinusoide"|: estrada ondulada; 7,4 m excita a carroçaria e 0,86 m a roda.
% * |"aleatoria"|: estrada irregular segundo a norma ISO 8608.

% estrada.tipo:
%   "artigo"    -> reproduz a simulação do artigo (ver em baixo)
%   "degrau"    -> lancil vertical (sobe e desce)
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

% "artigo": as mesmas condições de Wéber e Kuczmann (2019):
%   - molas sem deformação em t = 0 (estado inicial nulo): o carro "assenta"
%     sob o próprio peso nos primeiros segundos;
%   - degrau PERMANENTE de 5 cm na estrada aos 10 s;
%   - 20 s de simulação.
casoArtigo = estrada.tipo == "artigo";
if casoArtigo
    estrada.tSobe  = 10;
    estrada.altura = 0.05;
end

%% Simulação em malha aberta (validação)
% Simula-se a suspensão passiva ($F = 0$) a partir das molas sem deformação,
% como no artigo, para validar o modelo. Os equilíbrios calculam-se
% diretamente de $\dot x = 0$:
%
% $$x_{eq} = -A^{-1}\left(B_1 z_E + B_3\right)$$
%
% Resultado esperado: $z_C$ = −13,81 cm sem estrada e −8,81 cm após o
% degrau de 50 mm, iguais aos valores do artigo (−13,8 e −8,8 cm).
%
% Os gráficos são guardados na pasta |img| em PDF vetorial (para imprimir e
% para o LaTeX) e em PNG a 300 dpi, com fundo branco e vírgula decimal.
% Para não os guardar, defina |guardarGraficos = false| antes de correr.

if casoArtigo
    tFim = 20;       % tempo final [s] (como no artigo)
else
    tFim = 15;       % tempo final [s]
end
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
% Gráficos para impressão: fundo branco, tamanho em cm (as letras ficam com o
% tamanho certo no papel) e cores que se distinguem em tons de cinzento,
% com estilos de linha diferentes para quem imprimir a preto e branco.
if ~exist("guardarGraficos", "var")
    guardarGraficos = true;   % true -> guarda cada gráfico em img/ (PDF vetorial + PNG)
end
cMA = [0.12 0.35 0.70];       % malha aberta (azul escuro)
cMF = [0.96 0.45 0.19];       % malha fechada (laranja)
cEst = [0.40 0.40 0.40];      % estrada / referências (cinzento)

figMA = figure('Name','Malha aberta', 'Units','centimeters', 'Position',[2 2 16 7], 'Color','w');
try, theme(figMA, "light"); catch, end
plot(t, 100*yMA, 'Color', cMA, 'LineWidth', 1.3); grid on; hold on;
plot(t, 100*zE, ':', 'Color', cEst, 'LineWidth', 1);
xlabel('Tempo [s]'); ylabel('z_C [cm]');
title('Malha aberta (comparar com a Fig. 4 do artigo)', 'FontWeight', 'normal');
legend('Carroçaria z_C', 'Estrada z_E', 'Location', 'best', 'Box', 'off');
if guardarGraficos
    guardarFigura(figMA, "TP_malha_aberta_" + estrada.tipo);
end

%% Controlabilidade
% O sistema é controlável pela força $F$ se a matriz de controlabilidade
%
% $$M_c = \left[\, B_2 \;\; A B_2 \;\; A^2 B_2 \;\; A^3 B_2 \,\right]$$
%
% tiver característica 4 (ou seja, $\det M_c \neq 0$). Nesse caso, qualquer conjunto de polos pode ser
% imposto por realimentação de estado. Usa-se só a coluna da força,
% |B(:,2)|, porque a estrada e a gravidade não são entradas manipuláveis.

Mc = ctrb(A, B(:,2))
det(Mc)   % deve ser diferente de zero
fprintf('\n--- Controlabilidade ---\n');
fprintf('rank(Mc) = %d (precisa de ser 4)\n', rank(Mc));

%% Colocação de polos (contínuo)
% Com a realimentação $F = -K x$, a malha fechada é $\dot x = (A - B_2 K) x$.
% Escolhem-se os polos do artigo, $-200$ e $-30$ (triplo). Para um polo
% triplo em $-a$, o tempo de estabelecimento a 2% é $t_s \approx 7.5/a$,
% ou seja, cerca de 0.25 s com $a = 30$, sem sobre-elevação. O valor é
% confirmado com |stepinfo|.
%
% O polinómio característico desejado é
%
% $$\varphi(s) = (s + 200)(s + 30)^3$$
%
% e a fórmula de Ackermann dá o ganho
%
% $$K = \left[\, 0 \;\; 0 \;\; 0 \;\; 1 \,\right] M_c^{-1} \, \varphi(A)$$
%
% Calcula-se à mão e com |acker|; os dois devem coincidir com a eq. (22) do
% artigo: K = [237 768   −221 170   32 173   −5 473].
% A função |place| não serve aqui, porque não aceita um polo repetido três
% vezes com uma só entrada.

p = [-200 -30 -30 -30];                 % polos desejados (plano s)
PhiA = real(poly(p));                   % polinómio característico desejado
phi  = polyvalm(PhiA, A);               % phi(A)
K_manual = [0 0 0 1] / Mc * phi;        % fórmula de Ackermann "à mão"
K = acker(A, B(:,2), p);                % o mesmo com acker

s = tf('s');
stepinfo(1/((s/200+1)*(s/30+1)^3))   % SettlingTime ≈ 0.25 s

fprintf('\n--- Colocação de polos (contínuo) ---\n');
disp('Polinómio desejado phi(s):'); disp(PhiA);
disp('K manual:'); disp(K_manual);
disp('K (acker):'); disp(K);               % deve dar a eq. (22) do artigo
disp('Polos em malha fechada eig(A - B2*K):'); disp(eig(A - B(:,2)*K));

%% Discretização e escolha de Ts
% Um controlador digital lê os sensores a cada $T_s$ segundos e mantém a força
% constante entre amostras (retentor de ordem zero). O modelo discreto é
%
% $$x[k+1] = A_d\, x[k] + B_d\, u[k], \qquad A_d = e^{A T_s}$$
%
% e os polos passam do plano $s$ para o plano $z$ por $z = e^{s T_s}$. O polo
% mais rápido ($-200$ rad/s) tem uma constante de tempo de 5 ms, por isso
% escolhe-se $T_s = 1$ ms. O ganho discreto $K_d$ calcula-se com |acker|
% sobre $A_d$ e $B_d$ com os polos $z = e^{p T_s}$.
%
% Nota: aplicar o ganho contínuo $K$ num controlador amostrado (emulação)
% torna a malha fechada instável a partir de $T_s$ ≈ 7,9 ms; o projeto
% discreto é estável para qualquer $T_s$.

% Polo mais rápido: -200 rad/s -> constante de tempo 5 ms.
% Regra prática: Ts pelo menos 5x menor -> Ts <= 1 ms.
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
% Compara-se a malha aberta com o controlador contínuo ($F = -K x$) e com o
% controlador discreto, simulado amostra a amostra como num
% microcontrolador:
%
% $$F[k] = -K_d\, x[k], \qquad x[k+1] = A_d x[k] + B_{d,1} z_E[k] + B_{d,2} F[k] + B_{d,3}$$
%
% Resultado esperado no degrau: sem oscilação, com a carroçaria 2,5 mm abaixo
% da estrada (erro em regime por falta de ação integral) e uma força máxima
% de cerca de 7 kN.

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

figMF = figure('Name','Malha fechada', 'Units','centimeters', 'Position',[2 2 16 11], 'Color','w');
try, theme(figMF, "light"); catch, end
tl = tiledlayout(figMF, 2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
ax1 = nexttile(tl);
plot(ax1, t, 100*yMA, 'Color', cMA, 'LineWidth', 1.1); hold(ax1, 'on'); grid(ax1, 'on');
plot(ax1, t, 100*xMFc(:,1), 'Color', cMF, 'LineWidth', 1.6);
plot(ax1, td, 100*x(1,:), 'k--', 'LineWidth', 1);
legend(ax1, 'Malha aberta', 'MF contínuo (K)', sprintf('MF discreto (T_s = %g ms)', 1000*Ts), ...
       'Location', 'best', 'Box', 'off');
ylabel(ax1, 'z_C [cm]'); title(ax1, 'Posição da carroçaria', 'FontWeight', 'normal');
ax2 = nexttile(tl);
plot(ax2, t, FMFc/1000, 'Color', cMF, 'LineWidth', 1.6); hold(ax2, 'on'); grid(ax2, 'on');
plot(ax2, td, Fd/1000, 'k--', 'LineWidth', 1);
legend(ax2, 'Contínuo', 'Discreto', 'Location', 'best', 'Box', 'off');
ylabel(ax2, 'F [kN]'); xlabel(ax2, 'Tempo [s]');
title(ax2, 'Força do atuador', 'FontWeight', 'normal');
if guardarGraficos
    guardarFigura(figMF, "TP_malha_fechada_" + estrada.tipo);
end

fprintf('zC final: %.2f cm | força máxima: %.1f kN\n', 100*x(1,end), max(abs(Fd))/1000);

%% Caso do artigo (Wéber e Kuczmann, 2019)
% Esta secção só corre com |estrada.tipo = "artigo"|. Reproduz as condições
% do artigo: a simulação começa com as molas sem deformação, por isso o
% carro "assenta" sob o próprio peso nos primeiros segundos, e a estrada
% sobe 5 cm aos 10 s e não volta a descer. O gráfico junta a malha aberta,
% a malha fechada contínua e a discreta, e o texto impresso compara os
% valores de regime com os do artigo.
%
% Resultado esperado: em malha aberta, $z_C$ = −13,81 cm antes do degrau e
% −8,81 cm depois (artigo: −13,8 e −8,8 cm), com oscilações que demoram
% cerca de 6 s a desaparecer. Em malha fechada, −3,27 cm antes e
% +1,48 cm depois, sem oscilação, com a força entre 0 e 7,0 kN. As curvas
% contínua e discreta praticamente coincidem com $T_s$ = 1 ms (diferença
% máxima de cerca de 3 mm, no instante do degrau).

if casoArtigo
    Acl  = A - B(:,2)*K;
    EqF0 = -Acl \ B(:,3);                              % MF com zE = 0
    EqF5 = -Acl \ (B(:,3) + estrada.altura*B(:,1));    % MF após o degrau
    iAnt = find(t < estrada.tSobe, 1, 'last');         % instante antes do degrau
    virg = @(v) strrep(sprintf('%.1f', v), '.', ',');  % número com vírgula

    figArt = figure('Name','Caso do artigo', 'Units','centimeters', 'Position',[2 2 16 12], 'Color','w');
    try, theme(figArt, "light"); catch, end
    tl = tiledlayout(figArt, 2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
    ax1 = nexttile(tl);
    plot(ax1, t, 100*yMA, 'Color', cMA, 'LineWidth', 1.2); hold(ax1, 'on'); grid(ax1, 'on');
    plot(ax1, t, 100*xMFc(:,1), 'Color', cMF, 'LineWidth', 1.6);
    plot(ax1, td, 100*x(1,:), 'k--', 'LineWidth', 1);
    plot(ax1, t, 100*zE, ':', 'Color', cEst, 'LineWidth', 1.2);
    yline(ax1, 100*Eq0(1), '--', "artigo: −13,8 cm", 'Color', cEst, 'LineWidth', 0.7, ...
          'LabelHorizontalAlignment', 'right', 'HandleVisibility', 'off');
    yline(ax1, 100*Eq5(1), '--', "artigo: −8,8 cm", 'Color', cEst, 'LineWidth', 0.7, ...
          'LabelHorizontalAlignment', 'right', 'HandleVisibility', 'off');
    ylim(ax1, [-27 8]);
    ylabel(ax1, 'z_C [cm]');
    title(ax1, 'Caso do artigo: molas sem deformação em t = 0, degrau de 5 cm aos 10 s', ...
          'FontWeight', 'normal');
    legend(ax1, 'Malha aberta', 'MF contínuo (K)', sprintf('MF discreto (T_s = %g ms)', 1000*Ts), ...
           'Estrada z_E', 'Location', 'southeast', 'Box', 'off', 'NumColumns', 2);
    ax2 = nexttile(tl);
    plot(ax2, t, FMFc/1000, 'Color', cMF, 'LineWidth', 1.6); hold(ax2, 'on'); grid(ax2, 'on');
    plot(ax2, td, Fd/1000, 'k--', 'LineWidth', 1);
    ylabel(ax2, 'F [kN]'); xlabel(ax2, 'Tempo [s]');
    title(ax2, "Força do atuador (máx. " + virg(max(FMFc)/1000) + " kN)", 'FontWeight', 'normal');
    legend(ax2, 'Contínuo', 'Discreto', 'Location', 'northwest', 'Box', 'off');
    if guardarGraficos
        guardarFigura(figArt, "TP_caso_artigo");
    end

    difDisc = max(abs(interp1(t, xMFc(:,1), td) - x(1,:).'));
    fprintf('\n--- Caso do artigo ---\n');
    fprintf('                    antes do degrau   depois do degrau\n');
    fprintf('Malha aberta  zC:   %7.2f cm        %7.2f cm   (artigo: -13.8 / -8.8 cm)\n', ...
            100*yMA(iAnt), 100*yMA(end));
    fprintf('Malha fechada zC:   %7.2f cm        %7.2f cm   (equilíbrio: %.2f / %.2f cm)\n', ...
            100*xMFc(iAnt,1), 100*xMFc(end,1), 100*EqF0(1), 100*EqF5(1));
    fprintf('Força: %.2f a %.2f kN | diferença contínuo-discreto: %.3f mm\n', ...
            min(FMFc)/1000, max(FMFc)/1000, 1000*difDisc);
end

%% Animações
% As animações (|simularSistema| e |exemploSimulacao|) mostram o carro a
% passar sobre a estrada, com gráficos sincronizados dos deslocamentos, do
% curso da suspensão e da força. As duas simulações começam com as molas
% sem deformação, como no artigo: o carro cai sob o próprio peso e ressalta
% antes de assentar. Usam a mesma escala vertical, para se compararem lado
% a lado. Para estradas rápidas, a passagem pela perturbação corre em câmara
% lenta. Com |gravar = true| os vídeos são gravados em MP4 (demora mais).

if ~exist("animar", "var")
    animar = true;   % false -> não corre as animações (o gerarFiguras.m usa false)
end

if animar
    simul.tFim = tFim;
    simul.dt = dt;
    simul.t = t;
    simul.zE = zE;
    simul.u = u;
    simul.x0 = zeros(4, 1);   % molas sem deformação (como no artigo): o carro cai
                              % sob o próprio peso e ressalta antes de assentar

    gravar = false;    % true -> grava os vídeos MP4 (no live script, false é mais rápido)

    % Câmara lenta: lombas e estradas rápidas duram dezenas de milissegundos e,
    % a 30 fps em tempo real, a animação nem as mostraria. A queda inicial
    % (0 a tSobe - 0.5 s) corre sempre em tempo real; só a passagem pela
    % perturbação é mostrada em câmara lenta.
    if any(estrada.tipo == ["artigo", "degrau", "suave"])
        anim = struct("velocidadeVisual", 2, "velocidadeReproducao", 1);
    elseif estrada.tipo == "sinusoide" && estrada.v/estrada.comprimentoOnda < 3
        % Onda lenta (ex.: ressonância da carroçaria): meia velocidade
        anim = struct("velocidadeVisual", estrada.v, "velocidadeReproducao", 1, ...
                      "tLentoInicio", estrada.tSobe - 0.5, "tLentoFim", estrada.tDesce + 1.5, ...
                      "velocidadeLenta", 0.5, "tFim", estrada.tDesce + 1.5);
    else
        anim = struct("velocidadeVisual", estrada.v, "velocidadeReproducao", 1, ...
                      "tLentoInicio", estrada.tSobe - 0.5, "tLentoFim", estrada.tSobe + 2.5, ...
                      "velocidadeLenta", 0.1, "tFim", estrada.tSobe + 2.5);
    end
    anim.gravarVideo = gravar;

    % Mesma escala vertical nas duas animações, para se poderem comparar lado a
    % lado. Calculada a partir da resposta passiva com a queda inicial (é a que
    % se mexe mais), medida em relação ao equilíbrio estático.
    Bma   = B(:, [1 3]);
    xEqMA = -A \ (Bma * u(1, :).');
    [~, ~, xEsc] = lsim(ss(A, Bma, eye(4), 0), u, t, simul.x0);
    desvMax = max(abs([xEsc(:,1) - xEqMA(1); xEsc(:,2) - xEqMA(2); zE - zE(1)]));
    anim.escala = max(1, round(0.35 / max(desvMax, 1e-3)));

    % O nome do vídeo inclui o tipo de estrada: suspensao_MA_lombas.mp4, etc.
    anim.ficheiroVideo = "suspensao_MA_" + estrada.tipo + ".mp4";
    simularSistema(sys, simul, "aberta", [], anim);
    anim.ficheiroVideo = "suspensao_MF_" + estrada.tipo + ".mp4";
    simularSistema(sys, simul, "fechada", K, anim);
end

% Os interruptores "animar" e "guardarGraficos" só valem para esta execução
% (senão, depois de correr o gerarFiguras.m, ficavam a false no workspace
% e o TP.m deixava de animar)
clear animar guardarGraficos

%% Perfis de estrada (perfilEstrada.m)
% A função |perfilEstrada| (ficheiro |perfilEstrada.m|) devolve a altura da
% estrada $z_E(t)$ para o tipo escolhido.
% As rampas e as lombas usam meio cosseno, para não haver saltos de posição
% nem de velocidade:
%
% $$s(\tau) = \frac{1}{2}\left(1 - \cos\frac{\pi \tau}{T_r}\right), \qquad 0 \le \tau \le T_r$$
%
% A estrada aleatória ISO 8608 é gerada filtrando ruído branco $w(t)$:
%
% $$\dot z_E = -2\pi n_{00} v\, z_E + 2\pi n_0 \sqrt{G_d\, v}\; w(t)$$
%
% com $n_0$ = 0,1 ciclos/m, $n_{00}$ = 0,011 ciclos/m e $G_d$ a rugosidade
% da classe da estrada.