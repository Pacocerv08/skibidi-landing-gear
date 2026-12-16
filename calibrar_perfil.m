function calibrar_perfil()
%CALIBRAR_PERFIL  Calcula el perfil suave de entrada y lo guarda en perfil_jury.mat.
%   La pata gira mucho más rápido que el jury entre 15° y 60°. Si el jury se mueve con un
%   polinomio simple, la pata casi no avanza al principio y luego se acelera de golpe.
%   Aquí el avance se define como  u = 0.4*(giro jury/total) + 0.6*(giro pata/90)  y es u,
%   no el jury, quien sigue el polinomio de quinto grado.
%   La relación pata-jury se mide en una corrida del propio TrenNariz_Sim.
%   El perfil se guarda sin unidades de tiempo, así que sirve para cualquier tren.tf.

m = 'TrenNariz_Sim';
evalin('base','TrenNariz_Datos; parametros_tren;');
tren = evalin('base','tren');
s = linspace(0,1,3001)';

% Corrida de medición: jury con polinomio simple
[U,dU] = quintico(s);
simple = tren;
simple.entrada = -deg2rad(tren.giroB)*[U, dU/tren.tf, (60*s-180*s.^2+120*s.^3)/tren.tf^2];
in = Simulink.SimulationInput(m);
in = in.setModelParameter('SimMechanicsOpenEditorOnUpdate','off','InitFcn','');
in = in.setVariable('tren',simple);
L = sim(in).simlog.Mecanismo;
jury = -L.Revoluci_n10.Rz.q.series.values('deg');
wB   = -L.Revoluci_n10.Rz.w.series.values('deg/s');
wT   = -L.Revoluci_n1.Rz.w.series.values('deg/s');

% Pendiente d(pata)/d(jury) en función del giro del jury
ok = wB > 0.05*max(wB);
[j,k] = unique(jury(ok));  r = wT(ok)./wB(ok);  r = r(k);
pend = griddedInterpolant(j,r,'spline','linear');

% du/ds = quintico'  ->  d(jury)/ds = U'(s) / (0.4/total + 0.6*pend/90)
den = @(x) 0.4/tren.giroB + 0.6*pend(x)/90;
vel = @(s_,x) (30*s_.^2-60*s_.^3+30*s_.^4)./den(x);
[~,x] = ode45(vel, s, 0, odeset('RelTol',1e-9,'AbsTol',1e-9));
escala = tren.giroB/x(end);                     % error de integración, debe ser casi 1
assert(abs(escala-1) < 5e-3,'El perfil no cierra: factor %.5f',escala);
x = x*escala;   dx = vel(s,x/escala)*escala;   ddx = gradient(dx,s);   ddx([1 end]) = 0;
save(fullfile(fileparts(mfilename('fullpath')),'perfil_jury.mat'),'s','x','dx','ddx');
evalin('base','parametros_tren;');
fprintf('5. Perfil de entrada calibrado (factor de cierre %.6f)\n',escala);
end

function [u,du] = quintico(s)
u = 10*s.^3-15*s.^4+6*s.^5;   du = 30*s.^2-60*s.^3+30*s.^4;
end
