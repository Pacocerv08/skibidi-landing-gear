% PARAMETROS_TREN  Datos de entrada de TrenNariz_Sim (longitudes en mm, ángulos en grados).
%   TrenNariz_Sim lo ejecuta solo al iniciar cada simulación.
%   Cambia aquí el tiempo de retracción, el resorte o la transparencia del fuselaje.

clear tren
carpeta_tren = fileparts(mfilename('fullpath'));   % para encontrar los .mat desde cualquier carpeta

%% Valores que puede cambiar el equipo
tren.tf            = 6;        % s, duración de la retracción (SUPUESTO: los planos no lo indican)
tren.resorte_k     = 8;        % N/mm, resorte over-center (planos, hoja 21)
tren.resorte_L0    = 220;      % mm, longitud libre ojo a ojo (planos, hoja 21)
tren.opacidad_P01  = 0.12;     % 1 = fuselaje opaco, 0 = invisible
tren.gravedad      = [0 0 -9.80665];  % m/s^2. En el ensamble de Onshape la vertical es Z

%% Pivotes en la posición bloqueada, plano X-Z (leídos del CAD importado)
T = [0 0];       A = [490 290];            B = [72 338];
C = [580 260];   F = [-150 150];           S = [-60 300];
L = [175 -340];  E = [70 121];
K = [259.6691 -73.1084];   J = [161.9168 130.6573];   Q = [119.7434 227.9066];

%% Ángulo de cada eslabón en la posición bloqueada, medido desde +X
angulo = @(p1,p2) atan2d(p2(2)-p1(2), p2(1)-p1(1));
tren.ang0 = [0; angulo(A,K); angulo(K,L); angulo(B,J); angulo(J,K)];
tren.nombres = {'Pata','Brace_superior_AK','Brace_inferior_KL','Jury_superior_BJ','Jury_inferior_JK'};

% Entradas: giros de Revoluci_n1 (T), n5 (A), n6 (L), n8 (K) y n10 (B).
% Los signos dependen de cuál pieza quedó como base en cada mate de Onshape.
tren.M = [-1  0  0  0  0      % pata
           0 -1  0  0  0      % brace superior A-K
          -1  0 -1  0  0      % brace inferior K-L
           0  0  0  0 -1      % jury superior B-J
           0 -1  0  1  0];    % jury inferior J-K
% Diferencias entre eslabones: (A-K) - (K-L) y (B-J) - (J-K)
tren.D = [0 1 -1 0 0; 0 0 0 1 -1];

%% Longitudes ojo a ojo en la posición bloqueada
tren.CE0 = norm(C-E);   tren.FQ0 = norm(F-Q);   tren.SJ0 = norm(S-J);
tren.PzResorte0  = 43.1487;    % mm, lectura de Cil_ndrico3 en la posición bloqueada
tren.resorte_PzEq = tren.PzResorte0 + (tren.resorte_L0 - tren.SJ0);

%% Movimiento de entrada: giro del jury superior en B
% 48.501° es el giro con el que la pata llega a 90° (medido en este mismo modelo).
% perfil_jury.mat lo genera calibrar_perfil.m; se escala aquí al tiempo tren.tf.
tren.giroB = 48.501;
if isfile(fullfile(carpeta_tren,'perfil_jury.mat'))
    pj = load(fullfile(carpeta_tren,'perfil_jury.mat'));
else                                % antes de calibrar: polinomio simple de quinto grado
    pj.s = linspace(0,1,3001)';
    pj.x = tren.giroB*(10*pj.s.^3-15*pj.s.^4+6*pj.s.^5);
    pj.dx = tren.giroB*(30*pj.s.^2-60*pj.s.^3+30*pj.s.^4);
    pj.ddx = tren.giroB*(60*pj.s-180*pj.s.^2+120*pj.s.^3);
end
tren.t = pj.s*tren.tf;
tren.entrada = -deg2rad([pj.x, pj.dx/tren.tf, pj.ddx/tren.tf^2]);   % rad, rad/s, rad/s^2

%% Fuerza del actuador principal (la genera calibrar_fuerza.m)
tren.F_act = zeros(size(tren.t));
if isfile(fullfile(carpeta_tren,'fuerza_actuador.mat'))
    fa = load(fullfile(carpeta_tren,'fuerza_actuador.mat'));   tren.F_act = interp1(fa.s, fa.F_act, pj.s);
end

clear T A B C F S L E K J Q angulo pj fa carpeta_tren
