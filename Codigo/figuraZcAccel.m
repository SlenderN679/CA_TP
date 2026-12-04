%% figuraZcAcel.m - z_C e aceleração da carroçaria (passiva vs ativa)
clear; close all;
animar = false; guardarGraficos = false;
TP; close all;                               % cria A, B, K, estrada, dt

% ---- escolher o perfil e a janela de tempo ----
tipo   = "sinusoide";      % "degrau", "suave", "lombas", "sinusoide", "aleatoria"
janela = [4.9 7.3];     % [s]  (lombas: 4.9-7.3 | degrau/suave: 4.5-12 | sinusoide: 4.5-11.5)

f = 2;

t15 = (0:dt:15)';
est = estrada;  est.tipo = tipo;  est.tSobe = 5;  est.tDesce = 10;  est.altura = 0.05;
est.comprimentoOnda = 10/f;
zE  = perfilEstrada(t15, est);
u   = [zE ones(size(t15))];
Bs  = B(:, [1 3]);

% simula a partir do equilíbrio estático (como no gerarFiguras)
res = struct();
for modo = ["MA" "MF"]
    if modo == "MA", Acl = A; else, Acl = A - B(:,2)*K; end
    x0 = -Acl \ (Bs * u(1,:).');
    [~, ~, x] = lsim(ss(Acl, Bs, eye(4), 0), u, t15, x0);
    res.(modo).zC  = 1000*(x(:,1) - x0(1));          % desvio [mm]
    res.(modo).acc = x*Acl(3,:).' + u*Bs(3,:).';     % aceleração [m/s^2]
end

% ---- figura ----
cMA = [0.12 0.35 0.70];  cMF = [0.96 0.45 0.19];  cEst = [0.4 0.4 0.4];
m = t15 >= janela(1) & t15 <= janela(2);  tt = t15(m);
fig = figure("Units", "centimeters", "Position", [2 2 16 9], "Color", "w");
try, theme(fig, "light"); catch, end
tl = tiledlayout(fig, 2, 1, "TileSpacing", "compact", "Padding", "compact");

ax = nexttile(tl); hold(ax, "on"); grid(ax, "on");
plot(ax, tt, 1000*zE(m), ":", "Color", cEst, "LineWidth", 1);
plot(ax, tt, res.MA.zC(m), "Color", cMA, "LineWidth", 1.3);
plot(ax, tt, res.MF.zC(m), "--", "Color", cMF, "LineWidth", 1.5);
ylabel(ax, "z_C [mm]"); xticklabels(ax, {});
legend(ax, ["Estrada z_E", "Passiva", "Ativa"], "Location", "northoutside", ...
       "NumColumns", 3, "Box", "off");

ax = nexttile(tl); hold(ax, "on"); grid(ax, "on");
plot(ax, tt, res.MA.acc(m), "Color", cMA, "LineWidth", 1.3);
plot(ax, tt, res.MF.acc(m), "--", "Color", cMF, "LineWidth", 1.5);
ylabel(ax, "Aceleração [m/s^2]"); xlabel(ax, "Tempo [s]");

for a = findall(fig, "Type", "axes").', xlim(a, janela); end
guardarFigura(fig, "zc_acel_" + tipo + f);       % -> img/zc_acel_lombas.pdf e .png