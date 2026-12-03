%% gerarFiguras.m - Figuras do relatório a partir do TP.m
% Corre o TP.m (sem animações) e usa as variáveis que ele cria (A, B, K, p,
% Eq0, Eq5, estrada, t, dt e os parâmetros físicos) para gerar as figuras
% de resultados do relatório. Guarda cada figura na pasta "img" em PDF
% (vetorial, para o LaTeX) e em PNG (para os slides). No fim imprime os
% valores citados no texto do relatório.
%
% Uso: na pasta do projeto (com TP.m, perfilEstrada.m, simularSistema.m,
% exemploSimulacao.m e guardarFigura.m), correr   gerarFiguras
%
% Formato para impressão: PDF vetorial, fundo branco, tamanho real em cm
% (16 cm = largura do texto numa página A4) e cores que continuam
% distinguíveis impressas a preto e branco (o azul é escuro e o laranja
% claro, e as linhas têm estilos diferentes).
% Requer: Control System Toolbox e Matlab R2020a ou mais recente.
%
% No LaTeX:  \includegraphics[width=\textwidth]{img/fig_4_1_degrau.pdf}

clear; close all;
animar = false;          % o TP.m salta as animações
guardarGraficos = false; % ... e não guarda os seus próprios gráficos
TP;                      % cria A, B, K, p, Eq0, Eq5, estrada, t, dt, mc, mr, ...
close all;               % fecha as figuras do próprio TP.m

pasta = "img";
if ~isfolder(pasta), mkdir(pasta); end

% ---------------------------------------------------------------- estilo
cMA  = [0.12 0.35 0.70];      % passiva  (azul escuro: ~32 % de cinzento)
cMF  = [0.957 0.447 0.188];   % ativa    (laranja: ~57 % de cinzento)
c3   = [0.000 0.722 0.580];   % 3.ª série (#00B894)
c4   = [0.416 0.298 0.886];   % 4.ª série (#6A4CE2)
cEst = [0.40 0.40 0.40];      % estrada / referências
set(groot, "defaultAxesFontSize", 9, "defaultTextInterpreter", "tex", ...
    "defaultLineLineWidth", 1.3, "defaultAxesBox", "off", ...
    "defaultAxesXGrid", "on", "defaultAxesYGrid", "on", "defaultAxesGridAlpha", 0.12);
L = 16;                        % largura das figuras [cm] (~ largura do texto)

% ------------------------------------------------- dados vindos do TP.m
p0   = struct("mc", mc, "mr", mr, "ks", ks, "kp", kp, "bs", bs, "bp", bp, "g", g);
pArt = p;                % polos desejados do TP.m
t15  = (0:dt:15)';       % 15 s (os perfis de estrada do cap. 4)
est  = estrada;          % perfil de estrada do TP.m (o tipo é mudado em cada figura)
est.tSobe = 5;  est.tDesce = 10;  est.altura = 0.05;   % mesmo que o TP.m esteja no caso "artigo"

%% ===================== Capítulo 2 =====================
% Fig. 2.1 - validação da malha aberta (a partir das molas sem deformação)
t20 = (0:dt:20)';
zE20 = 0.05 * (t20 >= 10);
Bs = B(:, [1 3]);
[~, ~, x] = lsim(ss(A, Bs, eye(4), 0), [zE20 ones(size(t20))], t20);
eq0 = Eq0;               % equilíbrios calculados no TP.m
eq5 = Eq5;

fig = novaFigura(L, 6);
plot(t20, 100*x(:,1), "Color", cMA); hold on;
yline(100*eq0(1), "--", "Color", cEst, "LineWidth", 0.8);
yline(100*eq5(1), "--", "Color", cEst, "LineWidth", 0.8);
text(5.2, 100*eq0(1) - 2.3, "equilíbrio: " + num(100*eq0(1), 2) + " cm (artigo: −13,8 cm)", "Color", cEst);
text(13, 100*eq5(1) + 1.2, num(100*eq5(1), 2) + " cm (artigo: −8,8 cm)", "Color", cEst);
text(10.15, 0.8, "degrau de 50 mm na estrada", "Color", cEst);
xlim([0 20]); ylim([-27 2]);
xlabel("Tempo [s]"); ylabel("Posição da carroçaria z_C [cm]");
guardar(fig, pasta, "fig_2_1_validacao_malha_aberta");

% Fig. 2.2 - transmissibilidade estrada -> carroçaria
f = logspace(-1, log10(50), 500);  w = 2*pi*f;
[dMA, aMA] = transmissibilidade(A, B, zeros(1,4), w);
[dMF, aMF] = transmissibilidade(A, B, K, w);
fig = novaFigura(L, 6.5);
tl = tiledlayout(fig, 1, 2, "TileSpacing", "compact", "Padding", "compact");
ax = nexttile(tl);
loglog(ax, f, dMA, "Color", cMA); hold(ax, "on");
loglog(ax, f, dMF, "--", "Color", cMF);
xline(ax, [1.35 11.6], "Color", [0.75 0.75 0.75]);
xlim(ax, [0.1 50]); ylim(ax, [0.01 30]);
xlabel(ax, "Frequência [Hz]"); ylabel(ax, "|z_C / z_E|"); title(ax, "(a) Deslocamento", "FontWeight", "normal");
legend(ax, ["Passiva", "Ativa (colocação de polos)"], "Location", "southwest", "Box", "off");
ax = nexttile(tl);
loglog(ax, f, aMA, "Color", cMA); hold(ax, "on");
loglog(ax, f, aMF, "--", "Color", cMF);
xline(ax, [1.35 11.6], "Color", [0.75 0.75 0.75]);
xlim(ax, [0.1 50]); ylim(ax, [0.3 1000]);
xlabel(ax, "Frequência [Hz]"); ylabel(ax, "|aceleração / z_E| [(m/s^2)/m]"); title(ax, "(b) Aceleração (conforto)", "FontWeight", "normal");
guardar(fig, pasta, "fig_2_2_transmissibilidade");

%% ===================== Capítulo 3 =====================
% Fig. 3.1 - mapa de polos
pMA = eig(A);  pMF = eig(A - B(:,2)*K);
fig = novaFigura(L, 6.5);
xline(0, "Color", [0.6 0.6 0.6]); hold on; yline(0, "Color", [0.6 0.6 0.6]);
h1 = plot(real(pMA), imag(pMA), "x", "Color", cMA, "MarkerSize", 9, "LineWidth", 1.8);
h2 = plot(real(pMF), imag(pMF), "o", "Color", cMF, "MarkerSize", 7, "LineWidth", 1.8);
[~, iR] = max(imag(pMA));  pRoda = pMA(iR);
iC = find(imag(pMA) > 0 & imag(pMA) < 20, 1);  pCarr = pMA(iC);
text(real(pRoda) - 5, imag(pRoda), "modo da roda " + num(real(pRoda),1) + " \pm " + num(imag(pRoda),1) + "j", ...
    "HorizontalAlignment", "right", "Color", cEst);
text(-10, imag(pCarr) + 14, "modo da carroçaria " + num(real(pCarr),2) + " \pm " + num(imag(pCarr),2) + "j", ...
    "HorizontalAlignment", "right", "Color", cEst);
xlim([-215 10]); ylim([-90 90]);
xlabel("Parte real [rad/s]"); ylabel("Parte imaginária [rad/s]");
legend([h1 h2], ["Malha aberta", "Malha fechada (−200, −30 triplo)"], "Location", "southwest", "Box", "off");
guardar(fig, pasta, "fig_3_1_mapa_polos");

% Fig. 3.2 - efeito do período de amostragem
Tss = logspace(log10(2e-4), log10(2e-2), 80);
emul = zeros(size(Tss));  disc = zeros(size(Tss));
for i = 1:numel(Tss)
    [Ad, Bd] = discretizar(A, B(:,2), Tss(i));
    emul(i) = max(abs(eig(Ad - Bd*K)));
    Kd = acker(Ad, Bd, exp(pArt*Tss(i)));
    disc(i) = max(abs(eig(Ad - Bd*Kd)));
end
iCruz = find(emul > 1, 1);
TsCrit = fzero(@(Ts) raioEmulacao(A, B(:,2), K, Ts) - 1, Tss([iCruz-1 iCruz]));
fig = novaFigura(L, 6);
semilogx(1000*Tss(emul < 1.8), emul(emul < 1.8), "Color", cMA); hold on;
semilogx(1000*Tss, disc, "--", "Color", cMF);
yline(1, "--", "Color", cEst, "LineWidth", 0.8);
xline([1 1000*TsCrit], "Color", [0.8 0.8 0.8]);
text(0.22, 1.08, "limite de estabilidade |z| = 1", "Color", cEst);
text(1.06, 0.68, "T_s escolhido (1 ms)", "Color", cEst);
text(1000*TsCrit*0.93, 1.4, "emulação instável a partir de T_s \approx " + num(1000*TsCrit,1) + " ms", ...
    "HorizontalAlignment", "right", "Color", cEst);
xlim([0.2 20]); ylim([0 1.8]);
xlabel("Período de amostragem T_s [ms]"); ylabel("Maior |z| em malha fechada");
legend(["Emulação (K contínuo amostrado)", "Projeto discreto (K_d)"], "Location", "southeast", "Box", "off");
guardar(fig, pasta, "fig_3_2_periodo_amostragem");

% Fig. 3.3 - escolha dos polos (degrau de 50 mm)
zEd = perfilEstrada(t15, setfield(est, "tipo", "degrau")); %#ok<SFLD>
conjPolos = {pArt, [-100 -15 -15 -15], [pRoda conj(pRoda) -6+6j -6-6j]};
nomes = ["Artigo: −200, −30 (\times3)", "Mais lentos: −100, −15 (\times3)", ...
         "Roda natural + carroçaria −6 \pm 6j"];
estilos = {{"-", cMF}, {"--", c3}, {":", c4}};
fig = novaFigura(L, 6.5);
tl = tiledlayout(fig, 1, 2, "TileSpacing", "compact", "Padding", "compact");
ax1 = nexttile(tl); hold(ax1, "on");
ax2 = nexttile(tl); hold(ax2, "on");
[xP, ~, ~, x0P] = simular(A, B, zeros(1,4), zEd, t15);
plot(ax1, t15, 1000*(xP(:,1) - x0P(1)), "Color", cMA, "LineWidth", 0.9);
res33 = zeros(3, 3);
for k = 1:3
    Kp = real(acker(A, B(:,2), conjPolos{k}));
    [x, ~, F, x0] = simular(A, B, Kp, zEd, t15);
    plot(ax1, t15, 1000*(x(:,1) - x0(1)), estilos{k}{1}, "Color", estilos{k}{2});
    plot(ax2, t15, (F - F(1))/1000, estilos{k}{1}, "Color", estilos{k}{2});
    m = t15 >= 5 & t15 < 10;
    d = 1000*(x(:,1) - x0(1));
    res33(k, :) = [max(d(m)), d(round(9.9/dt) + 1), max(abs(F - F(1)))/1000];
end
yline(ax1, 50, "--", "Color", cEst, "LineWidth", 0.8);
xlim(ax1, [4.5 8]); xlim(ax2, [4.5 8]); ylim(ax1, [-270 110]);
xlabel(ax1, "Tempo [s]"); ylabel(ax1, "Desvio de z_C [mm]");
xlabel(ax2, "Tempo [s]"); ylabel(ax2, "Variação de F [kN]");
text(ax1, 5.45, -120, {"sem ação integral, o valor", "final depende de K"}, "Color", cEst);
legend(ax1, ["Passiva", nomes], "Location", "southoutside", "NumColumns", 2, "Box", "off");
guardar(fig, pasta, "fig_3_3_escolha_polos");

%% ===================== Capítulo 4 =====================
% Fig. 4.0 - caso do artigo: molas sem deformação em t = 0, degrau
% permanente de 5 cm aos 10 s, 20 s de simulação; malha aberta, malha
% fechada contínua (K) e discreta (Kd, Ts do TP.m)
t20  = (0:dt:20)';
zEa  = 0.05 * (t20 >= 10);
Bs   = B(:, [1 3]);
ua   = [zEa ones(size(t20))];
[~, ~, xA] = lsim(ss(A, Bs, eye(4), 0), ua, t20);              % malha aberta
Acl  = A - B(:,2)*K;
[~, ~, xF] = lsim(ss(Acl, Bs, eye(4), 0), ua, t20);            % MF contínua
FF   = -xF*K.';
sd   = c2d(ss(A, B, eye(4), 0), Ts, "zoh");                    % MF discreta
KdA  = acker(sd.A, sd.B(:,2), exp(pArt*Ts));
tdA  = (0:Ts:20)';
udA  = interp1(t20, ua, tdA, "previous");
xD   = zeros(4, numel(tdA));  FD = zeros(numel(tdA), 1);
for k = 1:numel(tdA)
    FD(k) = -KdA*xD(:,k);
    if k < numel(tdA)
        xD(:,k+1) = sd.A*xD(:,k) + sd.B(:,2)*FD(k) + sd.B(:,[1 3])*udA(k,:).';
    end
end
fig = novaFigura(L, 11);
tl = tiledlayout(fig, 2, 1, "TileSpacing", "compact", "Padding", "compact");
ax = nexttile(tl); hold(ax, "on");
plot(ax, t20, 100*xA(:,1), "Color", cMA);
plot(ax, t20, 100*xF(:,1), "Color", cMF, "LineWidth", 1.6);
plot(ax, tdA, 100*xD(1,:), "k--", "LineWidth", 0.9);
plot(ax, t20, 100*zEa, ":", "Color", cEst, "LineWidth", 1.1);
yline(ax, 100*eq0(1), "--", "artigo: −13,8 cm", "Color", cEst, "LineWidth", 0.7, ...
      "LabelHorizontalAlignment", "right", "HandleVisibility", "off");
yline(ax, 100*eq5(1), "--", "artigo: −8,8 cm", "Color", cEst, "LineWidth", 0.7, ...
      "LabelHorizontalAlignment", "right", "HandleVisibility", "off");
xlim(ax, [0 20]); ylim(ax, [-27 8]); xticklabels(ax, {});
ylabel(ax, "Posição z_C [cm]");
legend(ax, ["Passiva", "Ativa, contínua (K)", "Ativa, discreta (K_d, T_s = " + num(1000*Ts,0) + " ms)", ...
            "Estrada z_E"], "Location", "southeast", "NumColumns", 2, "Box", "off");
ax = nexttile(tl); hold(ax, "on");
plot(ax, t20, FF/1000, "Color", cMF, "LineWidth", 1.6);
plot(ax, tdA, FD/1000, "k--", "LineWidth", 0.9);
xlim(ax, [0 20]);
xlabel(ax, "Tempo [s]"); ylabel(ax, "Força F [kN]");
legend(ax, ["Contínua", "Discreta"], "Location", "northwest", "Box", "off");
guardar(fig, pasta, "fig_4_0_caso_artigo");
iAntA = find(t20 < 10, 1, "last");
artigo = [100*xA(iAntA,1) 100*xA(end,1) 100*xF(iAntA,1) 100*xF(end,1) ...
          min(FF)/1000 max(FF)/1000 1000*max(abs(interp1(t20, xF(:,1), tdA) - xD(1,:).'))];

resposta(A, B, K, perfilEstrada(t15, setfield(est, "tipo", "degrau")), t15, [4.5 12], false, ...
    cMA, cMF, cEst, L, pasta, "fig_4_1_degrau"); %#ok<SFLD>
resposta(A, B, K, perfilEstrada(t15, setfield(est, "tipo", "sinusoide")), t15, [4.5 11.5], false, ...
    cMA, cMF, cEst, L, pasta, "fig_4_2_ressonancia_carrocaria"); %#ok<SFLD>
resposta(A, B, K, perfilEstrada(t15, setfield(est, "tipo", "lombas")), t15, [4.9 7.3], true, ...
    cMA, cMF, cEst, L, pasta, "fig_4_3_lombas"); %#ok<SFLD>

% Fig. 4.4 + tabela de métricas por tipo de estrada
casos = {"degrau", "Degrau 50 mm", est;
         "suave",  "Rampa 0,2 s",  est;
         "lombas", "Lombas curtas", est;
         "sinusoide", "Onda 1,35 Hz", setfield(est, "comprimentoOnda", 7.4);    %#ok<SFLD>
         "sinusoide", "Onda 11,6 Hz", setfield(est, "comprimentoOnda", 0.862);  %#ok<SFLD>
         "aleatoria", "ISO 8608 B", est};
nC = size(casos, 1);
M = zeros(nC, 10);   % [aRMS_MA aRMS_MF curso_MA curso_MF pneu_MA pneu_MF Fmin Fmax ...]
for i = 1:nC
    e = casos{i, 3};  e.tipo = casos{i, 1};
    zE = perfilEstrada(t15, e);
    m = t15 >= 5 & t15 < 10.5;
    [xa, aa, ~, x0a] = simular(A, B, zeros(1,4), zE, t15);
    [xf, af, Ff, x0f] = simular(A, B, K, zE, t15);
    [ca, pa] = cursoPneu(xa, x0a, zE);
    [cf, pf] = cursoPneu(xf, x0f, zE);
    M(i, :) = [vrms(aa(m)) vrms(af(m)) max(abs(ca(m))) max(abs(cf(m))) ...
               max(abs(pa(m))) max(abs(pf(m))) min(Ff(m))/1000 max(Ff(m))/1000 0 0];
end
fig = novaFigura(L, 6.5);
idx = 2:nC;                                     % o degrau fica fora do gráfico
b = bar(M(idx, 1:2), "grouped", "BarWidth", 0.75);
b(1).FaceColor = cMA;  b(1).EdgeColor = "none";
b(2).FaceColor = cMF;  b(2).EdgeColor = "none";
for s = 1:2
    xt = b(s).XEndPoints;  yt = b(s).YEndPoints;
    for j = 1:numel(xt)
        text(xt(j), yt(j) + 0.05, num(yt(j), 2), ...
            "HorizontalAlignment", "center", "VerticalAlignment", "bottom", "FontSize", 7);
    end
end
set(gca, "XTickLabel", ["Rampa 0,2 s", "Lombas curtas", "Onda 1,35 Hz", "Onda 11,6 Hz", "ISO 8608 B"], "XGrid", "off");
ylim([0 1.2*max(M(idx, 1:2), [], "all")]);
ylabel("Aceleração RMS da carroçaria [m/s^2]");
legend(["Passiva", "Ativa (colocação de polos)"], "Location", "northwest", "Box", "off");
guardar(fig, pasta, "fig_4_4_conforto_por_estrada");

% Fig. 4.5 - robustez à massa da carroçaria (K fixo para 290 kg)
massas = 250:10:450;
zE = perfilEstrada(t15, setfield(est, "tipo", "suave")); %#ok<SFLD>
pico = zeros(size(massas)); picoMA = pico; Fmax = pico; erro = pico;
for i = 1:numel(massas)
    pm = p0;  pm.mc = massas(i);
    [Am, Bm] = matrizes(pm);
    [x, ~, F, x0] = simular(Am, Bm, K, zE, t15);
    m = t15 >= 5 & t15 < 10;
    d = 1000*(x(:,1) - x0(1));
    pico(i) = max(d(m));  Fmax(i) = max(abs(F))/1000;  erro(i) = 50 - d(round(9.9/dt) + 1);
    xa = simular(Am, Bm, zeros(1,4), zE, t15);
    picoMA(i) = 1000*max(xa(m,1) - xa(1,1));
end
fig = novaFigura(L, 6);
tl = tiledlayout(fig, 1, 2, "TileSpacing", "compact", "Padding", "compact");
ax = nexttile(tl);
plot(ax, massas, picoMA, "Color", cMA); hold(ax, "on");
plot(ax, massas, pico, "--", "Color", cMF);
yline(ax, 50, "--", "Color", cEst, "LineWidth", 0.8);
xline(ax, 290, "Color", [0.8 0.8 0.8]);
ylim(ax, [0 100]); xlabel(ax, "Massa m_c [kg]"); ylabel(ax, "Pico de z_C [mm]");
legend(ax, ["Passiva", "Ativa"], "Location", "southeast", "Box", "off");
ax = nexttile(tl);
plot(ax, massas, Fmax, "--", "Color", cMF); hold(ax, "on");
xline(ax, 290, "Color", [0.8 0.8 0.8]);
text(ax, 296, max(Fmax), "K projetado para 290 kg", "VerticalAlignment", "top", "Color", cEst);
xlabel(ax, "Massa m_c [kg]"); ylabel(ax, "Força máxima [kN]");
guardar(fig, pasta, "fig_4_5_robustez_massa");

%% ===================== Valores citados no relatório =====================
fprintf("\n================ VALORES PARA O RELATÓRIO ================\n");
fprintf("Equilíbrios MA: %.2f cm (sem estrada) | %.2f cm (após degrau)\n", 100*eq0(1), 100*eq5(1));
eqF0 = -(A - B(:,2)*K) \ B(:,3);  eqF5 = -(A - B(:,2)*K) \ (B(:,3) + 0.05*B(:,1));
fprintf("Equilíbrios MF: %.2f cm | %.2f cm | força em repouso %.2f kN\n", 100*eqF0(1), 100*eqF5(1), -K*eqF0/1000);
fprintf("K = [%.2f  %.2f  %.2f  %.2f]\n", K);
fprintf("Caso do artigo: MA %.2f -> %.2f cm | MF %.2f -> %.2f cm | F %.2f a %.2f kN | dif. contínuo-discreto %.3f mm\n", artigo);
fprintf("Ts crítico da emulação: %.2f ms\n", 1000*TsCrit);
fprintf("\nEscolha de polos (degrau): pico [mm] | zC aos 9,9 s [mm] | max |dF| [kN]\n");
for k = 1:3, fprintf("  %-40s %7.1f %8.1f %7.2f\n", nomes(k), res33(k, :)); end
fprintf("\nMétricas (MA -> MF):\n%-14s %15s %15s %15s %15s\n", "Perfil", "aRMS [m/s2]", "curso [mm]", "pneu [mm]", "F [kN]");
for i = 1:nC
    fprintf("%-14s %6.2f -> %5.2f %6.1f -> %5.1f %6.1f -> %5.1f %6.1f a %4.1f\n", casos{i, 2}, M(i, 1:8));
end
fprintf("\nRobustez à massa: pico MF %.1f -> %.1f mm | pico MA %.1f -> %.1f mm | Fmax %.1f -> %.1f kN | erro %.2f mm\n", ...
    pico(1), pico(end), picoMA(1), picoMA(end), Fmax(1), Fmax(end), erro(1));
fprintf("Deflexão estática do pneu: %.1f mm\n", 1000*(p0.mc + p0.mr)*p0.g/p0.kp);
fprintf("Figuras guardadas em %s/\n", pasta);

%% ===================== Funções locais =====================
function r = vrms(v)
% Valor eficaz (sem depender da Signal Processing Toolbox)
r = sqrt(mean(v.^2));
end

function [A, B] = matrizes(p)
mc = p.mc; mr = p.mr; ks = p.ks; kp = p.kp; bs = p.bs; bp = p.bp; g = p.g;
A = [ 0                        0                                        1       0
      bs/mr                   -(bs+bp)/mr                               0       1
      bs^2/(mc*mr) - ks/mc    -(bs^2/(mc*mr) + bs*bp/(mc*mr) - ks/mc)  -bs/mc  bs/mc
      ks/mr                   -(ks+kp)/mr                               0       0 ];
B = [0                 0             0;
     bp/mr             0             0;
     bs*bp/(mc*mr)     1/mc         -g;
     kp/mr             -1/mr        -g];
end

function [x, acc, F, x0] = simular(A, B, K, zE, t)
% Simula a partir do equilíbrio estático. K = zeros(1,4) para a malha aberta.
Acl = A - B(:,2)*K;
Bs  = B(:, [1 3]);
u   = [zE(:) ones(numel(t), 1)];
x0  = -Acl \ (Bs * u(1, :).');
[~, ~, x] = lsim(ss(Acl, Bs, eye(4), 0), u, t, x0);
acc = x*Acl(3, :).' + u*Bs(3, :).';    % aceleração da carroçaria
F   = -x*K.';                           % força do atuador
end

function [curso, pneu] = cursoPneu(x, x0, zE)
dC = x(:,1) - x0(1);  dR = x(:,2) - x0(2);
curso = 1000*(dC - dR);
pneu  = 1000*(dR - (zE(:) - zE(1)));
end

function [d, a] = transmissibilidade(A, B, K, w)
Acl = A - B(:,2)*K;
H = zeros(size(w));
for i = 1:numel(w)
    H(i) = [1 0 0 0] * ((1j*w(i)*eye(4) - Acl) \ B(:,1));
end
d = abs(H);
a = abs(w.^2 .* H);
end

function [Ad, Bd] = discretizar(A, b, Ts)
sd = c2d(ss(A, b, eye(4), 0), Ts, "zoh");
Ad = sd.A;  Bd = sd.B;
end

function r = raioEmulacao(A, b, K, Ts)
[Ad, Bd] = discretizar(A, b, Ts);
r = max(abs(eig(Ad - Bd*K)));
end

function resposta(A, B, K, zE, t, jan, acel, cMA, cMF, cEst, L, pasta, nome)
% Figura de 3 painéis: deslocamentos, curso e força (ou aceleração)
[xa, aa, ~, x0a] = simular(A, B, zeros(1,4), zE, t);
[xf, af, Ff, x0f] = simular(A, B, K, zE, t);
m = t >= jan(1) & t <= jan(2);  tt = t(m);
fig = novaFigura(L, 11);
tl = tiledlayout(fig, 3, 1, "TileSpacing", "compact", "Padding", "compact");
ax = nexttile(tl);
plot(ax, tt, 1000*zE(m), "--", "Color", cEst, "LineWidth", 0.8); hold(ax, "on");
plot(ax, tt, 1000*(xa(m,1) - x0a(1)), "Color", cMA);
plot(ax, tt, 1000*(xf(m,1) - x0f(1)), "--", "Color", cMF);
ylabel(ax, "Desloc. [mm]"); xticklabels(ax, {});
legend(ax, ["Estrada z_E", "z_C passiva", "z_C ativa"], "Location", "northoutside", "NumColumns", 3, "Box", "off");
ax = nexttile(tl);
[ca, ~] = cursoPneu(xa, x0a, zE);  [cf, ~] = cursoPneu(xf, x0f, zE);
plot(ax, tt, ca(m), "Color", cMA); hold(ax, "on");
plot(ax, tt, cf(m), "--", "Color", cMF);
ylabel(ax, "Curso [mm]"); xticklabels(ax, {});
ax = nexttile(tl);
if acel
    plot(ax, tt, aa(m), "Color", cMA); hold(ax, "on");
    plot(ax, tt, af(m), "--", "Color", cMF);
    ylabel(ax, "Aceleração [m/s^2]");
else
    plot(ax, tt, Ff(m)/1000, "--", "Color", cMF);
    ylabel(ax, "Força F [kN]");
end
xlabel(ax, "Tempo [s]");
for a = findall(fig, "Type", "axes").', xlim(a, jan); end
guardar(fig, pasta, nome);
end

function fig = novaFigura(larg, alt)
fig = figure("Units", "centimeters", "Position", [2 2 larg alt], "Color", "w");
try, theme(fig, "light"); catch, end   % Matlab em modo escuro (R2025a+)
end

function guardar(fig, pasta, nome)
% PDF vetorial + PNG 300 dpi, fundo branco, vírgula decimal (guardarFigura.m)
guardarFigura(fig, nome, pasta);
end

function s = num(v, d)
% Número com vírgula decimal e sinal menos tipográfico
s = strrep(strrep(sprintf("%.*f", d, v), ".", ","), "-", "−");
end