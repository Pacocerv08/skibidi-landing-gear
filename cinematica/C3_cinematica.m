clear; clc; close all;

%% 1. Geometria (de GeoGebra / C2)
T  = [0 0];          % trunnion
A  = [490 290];      % pivote fijo del main brace
B  = [72 338];       % pivote fijo del jury
C  = [580 260];      % pivote fijo del actuador principal
F  = [-150 150];     % pivote fijo del actuador de downlock
S  = [-60 300];      % pivote fijo del resorte over-center
L0 = [175 -340];     % oreja L con la pata extendida (theta = 0)
E0 = [70 121];       % oreja E con la pata extendida (theta = 0)

r1  = norm(A - T);       th1 = atan2(A(2), A(1));     % 569.38 mm, 30.61 deg
r2  = norm(L0 - T);      dlt = atan2(L0(2), L0(1));   % 382.39 mm, -62.77 deg
r3  = 280;               % LK  brace inferior
r4  = 430;               % AK  brace superior
r5  = 226;               % BJ  jury superior
r6  = 226;               % JK  jury inferior
QB  = 120;               % anclaje Q del downlock sobre BJ

%% 2. Entrada: pata de 0 a 90 deg en 6 s a velocidad constante
tf  = 6;                         % s (requisito de C1)
w2  = (pi/2)/tf;                 % rad/s = pi/12
a2  = 0;                         % rad/s^2
N   = 901;                       % paso de 0.1 deg (para comprobar con gradient)
th  = linspace(0, pi/2, N);      % angulo de la pata
t   = th/w2;                     % tiempo
thd = rad2deg(th);

%% 3. Ramas declaradas
s3 = -1;   % lazo principal: rodilla K del lado de T de la recta A-L (coincide con GeoGebra en theta = 0)
           % s3 = +1 es la rama cruzada (rodilla doblada al otro lado)
s5 = +1;   % jury: rama de retraccion J1 (coincide con GeoGebra en 45 y 90 deg)
           % s5 = -1 es la rama bloqueada J2 (solo valida en theta = 0)

%% 4. Valores calculados a mano en theta = 0 (hojas del equipo, 16/12/2026)
mano.th3 = -287.60;    % deg
mano.th4 = -122.42;    % deg
mano.w3  =  1.207;     % rad/s
mano.w4  = -0.6422;    % rad/s
mano.a3  = -7.8028;    % rad/s^2
mano.a4  =  NaN;       % rad/s^2 (no se hizo a mano: se obtiene solo con este script)

%% 5. Reserva de memoria
z = nan(1, N);
[th3, th4, w3, w4, al3, al4, res1, detJ, knee, mu] = deal(z);
[th5, th6, w5, w6, al5, al6, res2, detJ2, jury, g]  = deal(z);
[CE, vCE, arm, FQ, SJ] = deal(z);
K = nan(N,2);  Jp = nan(N,2);  Qp = nan(N,2);
e  = @(a) [cos(a) sin(a)];        % vector unitario
ep = @(a) [-sin(a) cos(a)];       % su derivada respecto al angulo

%% 6. Ciclo
for i = 1:N
    th2 = dlt + th(i);

    % ===== 6.1 Posicion, lazo principal =====
    Px  = r2*cos(th2) - r1*cos(th1);
    Py  = r2*sin(th2) - r1*sin(th1);
    Q   = (r4^2 - r3^2 - Px^2 - Py^2)/(2*r3);
    p   = hypot(Px, Py);
    phi = atan2(Py, Px);
    if p^2 < Q^2
        error('El lazo principal no cierra en theta = %.2f deg', thd(i));
    end
    th3(i) = phi + s3*atan2(sqrt(p^2 - Q^2), Q);
    th4(i) = atan2(Py + r3*sin(th3(i)), Px + r3*cos(th3(i)));

    res1(i) = norm(r2*e(th2) + r3*e(th3(i)) - r1*e(th1) - r4*e(th4(i)));
    K(i,:)  = A + r4*e(th4(i));
    knee(i) = abs(mod(th3(i) - th4(i) + pi, 2*pi) - pi);   % angulo en la rodilla K
    mu(i)   = min(knee(i), pi - knee(i));                   % angulo de transmision

    % ===== 6.2 Velocidad, lazo principal =====
    J = [-r3*sin(th3(i))   r4*sin(th4(i));
          r3*cos(th3(i))  -r4*cos(th4(i))];
    b = [ r2*w2*sin(th2);
         -r2*w2*cos(th2)];
    detJ(i) = det(J);                 % = r3*r4*sin(th3 - th4)
    w = J\b;   w3(i) = w(1);   w4(i) = w(2);

    % ===== 6.3 Aceleracion, lazo principal =====
    c1 =  r2*a2*sin(th2) + r2*w2^2*cos(th2) + r3*w3(i)^2*cos(th3(i)) - r4*w4(i)^2*cos(th4(i));
    c2 = -r2*a2*cos(th2) + r2*w2^2*sin(th2) + r3*w3(i)^2*sin(th3(i)) - r4*w4(i)^2*sin(th4(i));
    al = J\[c1; c2];   al3(i) = al(1);   al4(i) = al(2);

    % ===== 6.4 Posicion, jury (B-J-K) =====
    G      = K(i,:) - B;
    g(i)   = norm(G);
    Q2     = (g(i)^2 + r5^2 - r6^2)/(2*r5);
    phi2   = atan2(G(2), G(1));
    rad2   = max(g(i)^2 - Q2^2, 0);   % = 0 en el punto muerto (g = r5 + r6)
    th5(i) = phi2 + s5*atan2(sqrt(rad2), Q2);
    th6(i) = atan2(G(2) - r5*sin(th5(i)), G(1) - r5*cos(th5(i)));
    Jp(i,:) = B + r5*e(th5(i));
    Qp(i,:) = B + QB*e(th5(i));
    res2(i) = norm(r5*e(th5(i)) + r6*e(th6(i)) - G);
    jury(i) = abs(mod(th5(i) + pi - th6(i) + pi, 2*pi) - pi);  % angulo en J

    % ===== 6.5 Velocidad del jury =====
    vK = r4*w4(i)*ep(th4(i));                       % velocidad de K
    J2 = [-r5*sin(th5(i))  -r6*sin(th6(i));
           r5*cos(th5(i))   r6*cos(th6(i))];
    detJ2(i) = det(J2);                              % = r5*r6*sin(th6 - th5)
    w = J2\vK(:);   w5(i) = w(1);   w6(i) = w(2);

    % ===== 6.6 Aceleracion del jury =====
    aK = r4*al4(i)*ep(th4(i)) - r4*w4(i)^2*e(th4(i));
    b2 = aK(:) + r5*w5(i)^2*e(th5(i))' + r6*w6(i)^2*e(th6(i))';
    al = J2\b2;   al5(i) = al(1);   al6(i) = al(2);

    % ===== 6.7 Actuadores y resorte =====
    E      = [E0(1)*cos(th(i)) - E0(2)*sin(th(i)), E0(1)*sin(th(i)) + E0(2)*cos(th(i))];
    CE(i)  = norm(E - C);
    u      = (E - C)/CE(i);
    vE     = w2*[-E(2) E(1)];
    vCE(i) = u*vE';                                 % velocidad de extension del actuador
    arm(i) = abs(E(1)*u(2) - E(2)*u(1));            % brazo de palanca sobre T
    FQ(i)  = norm(Qp(i,:) - F);
    SJ(i)  = norm(Jp(i,:) - S);
end

% Configuracion bloqueada en theta = 0 (rama J2)
G0 = K(1,:) - B;  g0 = norm(G0);  Q20 = (g0^2 + r5^2 - r6^2)/(2*r5);
th5L = atan2(G0(2), G0(1)) - atan2(sqrt(max(g0^2 - Q20^2, 0)), Q20);
th6L = atan2(G0(2) - r5*sin(th5L), G0(1) - r5*cos(th5L));
JL   = B + r5*e(th5L);
juryL = rad2deg(abs(mod(th5L + pi - th6L + pi, 2*pi) - pi));

%% 7. Resultados y comprobaciones
wrapd = @(x) mod(rad2deg(x) + 180, 360) - 180;
fprintf('\n===== RESULTADOS PRINCIPALES =====\n');
fprintf('theta = 0 (bloqueado): K = (%.1f, %.1f) mm, J = (%.1f, %.1f) mm\n', K(1,:), JL);
fprintf('  rodilla K = %.2f deg, jury = %.2f deg (%.2f deg pasado del punto muerto)\n', ...
        rad2deg(knee(1)), juryL, 180 - juryL);
fprintf('  CE = %.1f mm, FQ = %.1f mm, SJ = %.1f mm\n', CE(1), norm(B + QB*e(th5L) - F), norm(JL - S));
fprintf('theta = 90: K = (%.1f, %.1f) mm, J = (%.1f, %.1f) mm, CE = %.1f mm\n', K(end,:), Jp(end,:), CE(end));
[mumin, imu] = min(mu);
fprintf('Angulo de transmision minimo: %.2f deg en theta = %.1f deg\n', rad2deg(mumin), thd(imu));
[armmin, iarm] = min(arm);
fprintf('Brazo de palanca minimo del actuador: %.1f mm en theta = %.1f deg\n', armmin, thd(iarm));
fprintf('Carrera del actuador principal: %.1f mm\n', max(CE) - min(CE));
fprintf('min |det J| lazo principal = %.0f mm^2 (no hay singularidad si no llega a 0)\n', min(abs(detJ)));
fprintf('Distancia BK maxima = %.2f mm (punto muerto del jury en %d mm)\n', max(g), r5 + r6);

fprintf('\n===== COMPROBACIONES PROPIAS =====\n');
fprintf('Residuo maximo, lazo principal: %.2e mm\n', max(res1));
fprintf('Residuo maximo, jury:           %.2e mm\n', max(res2));
ok = thd >= 2;      % se excluyen los primeros grados (cerca de la posicion limite)
chk = @(an, num) max(abs(an(ok) - num(ok)));
fprintf('max |w4 - d(th4)/dt| = %.2e rad/s\n',     chk(w4,  gradient(unwrap(th4), t)));
fprintf('max |w3 - d(th3)/dt| = %.2e rad/s\n',     chk(w3,  gradient(unwrap(th3), t)));
fprintf('max |a4 - d(w4)/dt|  = %.2e rad/s^2\n',   chk(al4, gradient(w4, t)));
fprintf('max |a3 - d(w3)/dt|  = %.2e rad/s^2\n',   chk(al3, gradient(w3, t)));
fprintf('max |w5 - d(th5)/dt| = %.2e rad/s\n',     chk(w5,  gradient(unwrap(th5), t)));
fprintf('max |vCE - d(CE)/dt| = %.2e mm/s\n',      chk(vCE, gradient(CE, t)));

fprintf('\n===== MANO vs SCRIPT en theta = 0 =====\n');
ref = [wrapd(th3(1)) wrapd(th4(1)) w3(1) w4(1) al3(1) al4(1)];
hnd = [mod(mano.th3 + 180, 360) - 180, mano.th4, mano.w3, mano.w4, mano.a3, mano.a4];
nom = {'th3 (deg)', 'th4 (deg)', 'w3 (rad/s)', 'w4 (rad/s)', 'a3 (rad/s^2)', 'a4 (rad/s^2)'};
for k = 1:6
    fprintf('%-13s mano = %9.3f   script = %9.3f   |dif| = %.3f (%.1f %%)\n', ...
            nom{k}, hnd(k), ref(k), abs(hnd(k) - ref(k)), 100*abs(hnd(k) - ref(k))/abs(ref(k)));
end
fprintf('Las diferencias vienen del redondeo a mano; cerca de theta = 0 el mecanismo esta\n');
fprintf('cerca de su posicion limite y sin(th3 - th4) es chico, lo que amplifica el redondeo.\n');

%% 8. Graficas
lw = 1.3;
f1 = figure('Name', 'Lazo principal', 'Color', 'w', 'Position', [60 60 1100 750]);
subplot(2,2,1)
plot(thd, wrapd(th3), thd, wrapd(th4), 'LineWidth', lw); grid on
xlabel('\theta_{pata} (°)'); ylabel('Ángulo (°)'); legend('\theta_3 (LK)', '\theta_4 (AK)', 'Location', 'best')
title('Posición')
subplot(2,2,2)
plot(thd, w3, thd, w4, 'LineWidth', lw); grid on
xlabel('\theta_{pata} (°)'); ylabel('\omega (rad/s)'); legend('\omega_3', '\omega_4', 'Location', 'best')
title(sprintf('Velocidad (\\omega_2 = %.4f rad/s)', w2))
subplot(2,2,3)
plot(thd, al3, thd, al4, 'LineWidth', lw); grid on
xlabel('\theta_{pata} (°)'); ylabel('\alpha (rad/s^2)'); legend('\alpha_3', '\alpha_4', 'Location', 'best')
title('Aceleración (\alpha_2 = 0)')
subplot(2,2,4)
plot(thd, rad2deg(knee), thd, rad2deg(mu), 'LineWidth', lw); grid on; hold on
plot(thd(imu), rad2deg(mumin), 'ko', 'MarkerFaceColor', 'k')
xlabel('\theta_{pata} (°)'); ylabel('Ángulo (°)')
legend('Rodilla K', '\mu transmisión', sprintf('\\mu_{min} = %.1f°', rad2deg(mumin)), 'Location', 'best')
title('Rodilla y ángulo de transmisión')

f2 = figure('Name', 'Jury', 'Color', 'w', 'Position', [100 60 1100 750]);
v = thd >= 2;   % fuera de la zona del punto muerto para que la escala sea legible
subplot(2,2,1)
plot(thd, wrapd(th5), thd, wrapd(th6), 'LineWidth', lw); grid on
xlabel('\theta_{pata} (°)'); ylabel('Ángulo (°)'); legend('\theta_5 (BJ)', '\theta_6 (JK)', 'Location', 'best')
title('Posición del jury (rama de retracción)')
subplot(2,2,2)
plot(thd(v), w5(v), thd(v), w6(v), 'LineWidth', lw); grid on
xlabel('\theta_{pata} (°)'); ylabel('\omega (rad/s)'); legend('\omega_5', '\omega_6', 'Location', 'best')
title('Velocidad del jury (\theta \geq 2°)')
subplot(2,2,3)
plot(thd(v), al5(v), thd(v), al6(v), 'LineWidth', lw); grid on
xlabel('\theta_{pata} (°)'); ylabel('\alpha (rad/s^2)'); legend('\alpha_5', '\alpha_6', 'Location', 'best')
title('Aceleración del jury (\theta \geq 2°)')
subplot(2,2,4)
plot(thd, rad2deg(jury), 'LineWidth', lw); grid on; hold on
yline(180, 'k--', 'punto muerto');
xlabel('\theta_{pata} (°)'); ylabel('Ángulo en J (°)'); title('Ángulo del jury')

f3 = figure('Name', 'Actuadores', 'Color', 'w', 'Position', [140 60 1100 750]);
subplot(2,2,1)
plot(thd, CE, thd, FQ, thd, SJ, 'LineWidth', lw); grid on
xlabel('\theta_{pata} (°)'); ylabel('Longitud (mm)'); legend('C–E actuador', 'F–Q downlock', 'S–J resorte', 'Location', 'best')
title('Longitudes ojo a ojo')
subplot(2,2,2)
plot(thd, vCE, 'LineWidth', lw); grid on
xlabel('\theta_{pata} (°)'); ylabel('dCE/dt (mm/s)'); title('Velocidad de extensión del actuador')
subplot(2,2,3)
plot(thd, arm, 'LineWidth', lw); grid on; hold on
yline(90, 'r--', 'requisito \geq 90 mm');
xlabel('\theta_{pata} (°)'); ylabel('Brazo (mm)'); title('Brazo de palanca del actuador sobre T')
subplot(2,2,4)
plot(K(:,1), K(:,2), Jp(:,1), Jp(:,2), 'LineWidth', lw); grid on; axis equal; hold on
plot([T(1) A(1) B(1)], [T(2) A(2) B(2)], 'k^', 'MarkerFaceColor', 'k')
xlabel('x (mm)'); ylabel('y (mm)'); legend('Trayectoria de K', 'Trayectoria de J', 'Pivotes fijos', 'Location', 'best')
title('Trayectorias')

f4 = figure('Name', 'Comprobaciones', 'Color', 'w', 'Position', [180 60 1100 750]);
subplot(2,2,1)
semilogy(thd, res1 + eps, thd, res2 + eps, 'LineWidth', lw); grid on
xlabel('\theta_{pata} (°)'); ylabel('Residuo (mm)'); legend('Lazo principal', 'Jury'); title('Cierre de lazo')
subplot(2,2,2)
plot(thd, w4, thd, gradient(unwrap(th4), t), '--', 'LineWidth', lw); grid on
xlabel('\theta_{pata} (°)'); ylabel('\omega_4 (rad/s)'); legend('Analítica', 'Numérica (gradient)')
title('\omega_4: analítica vs. numérica')
subplot(2,2,3)
plot(thd, al4, thd, gradient(w4, t), '--', 'LineWidth', lw); grid on
xlabel('\theta_{pata} (°)'); ylabel('\alpha_4 (rad/s^2)'); legend('Analítica', 'Numérica (gradient)')
title('\alpha_4: analítica vs. numérica')
subplot(2,2,4)
plot(thd, detJ/(r3*r4), thd, detJ2/(r5*r6), 'LineWidth', lw); grid on; hold on
yline(0, 'k--');
xlabel('\theta_{pata} (°)'); ylabel('det J / (r_a r_b)'); legend('Lazo principal: sin(\theta_3-\theta_4)', 'Jury: sin(\theta_6-\theta_5)')
title('Singularidades (det J = 0)')

saveas(f1, 'C3_lazo_principal.png');  saveas(f2, 'C3_jury.png');
saveas(f3, 'C3_actuadores.png');      saveas(f4, 'C3_comprobaciones.png');

%% 9. Tablas para C6
idx = 1:150:N;      
Tab15 = table(thd(idx)', wrapd(th3(idx))', wrapd(th4(idx))', w3(idx)', w4(idx)', al3(idx)', al4(idx)', ...
              rad2deg(mu(idx))', rad2deg(knee(idx))', rad2deg(jury(idx))', CE(idx)', FQ(idx)', SJ(idx)', ...
    'VariableNames', {'theta_deg','th3_deg','th4_deg','w3_rads','w4_rads','a3_rads2','a4_rads2', ...
                      'mu_deg','K_deg','jury_deg','CE_mm','FQ_mm','SJ_mm'});
disp(Tab15)
writetable(Tab15, 'C3_mano_cada15.csv');

TabAll = table(thd', t', wrapd(th3)', wrapd(th4)', w3', w4', al3', al4', wrapd(th5)', wrapd(th6)', ...
               w5', w6', CE', vCE', arm', FQ', SJ', ...
    'VariableNames', {'theta_deg','t_s','th3_deg','th4_deg','w3_rads','w4_rads','a3_rads2','a4_rads2', ...
                      'th5_deg','th6_deg','w5_rads','w6_rads','CE_mm','vCE_mms','arm_mm','FQ_mm','SJ_mm'});
writetable(TabAll, 'C3_mano_completo.csv');
fprintf('\nArchivos: C3_mano_cada15.csv, C3_mano_completo.csv y 4 figuras PNG.\n');
