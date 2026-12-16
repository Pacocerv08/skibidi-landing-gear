function calibrar_fuerza()
%CALIBRAR_FUERZA  Calcula la fuerza que debe dar el actuador principal (dinámica inversa).
%   1. Corre el modelo con el actuador en 0 N; el downlock calcula la fuerza F_dwl que
%      cumpliría el movimiento por sí solo.
%   2. El mecanismo tiene 1 grado de libertad y juntas sin fricción, así que la misma
%      potencia la puede entregar el actuador:  F_act*v_act = F_dwl*v_dwl.
%   3. El actuador toma la carga gradualmente entre 0.5° y 2° de la pata, cuando el jury
%      ya pasó su punto muerto. Antes de eso solo trabaja el downlock.
%   Guarda el resultado en fuerza_actuador.mat. Vuelve a ejecutarlo (o simular_tren) si
%   cambias el tiempo, el resorte, la gravedad o las masas.

m = 'TrenNariz_Sim';
evalin('base','TrenNariz_Datos; parametros_tren;');
tren = evalin('base','tren');
tren.F_act = zeros(size(tren.t));
in = Simulink.SimulationInput(m);
in = in.setModelParameter('SimMechanicsOpenEditorOnUpdate','off','InitFcn','');
in = in.setVariable('tren',tren);
o = sim(in);   L = o.simlog.Mecanismo;

t     = L.Revoluci_n1.Rz.q.series.time;
pata  = -L.Revoluci_n1.Rz.q.series.values('deg');
vAct  = L.Cil_ndrico1.Pz.v.series.values('m/s');
vDwl  = L.Cil_ndrico2.Pz.v.series.values('m/s');
Fdwl  = -1000*interp1(o.fuerzas_kN.Time, o.fuerzas_kN.Data(:,2), t);    % N, signo de la junta

ok = pata > 0.4 & abs(vAct) > 0.01*max(abs(vAct));
[tu,k] = unique(t(ok));   F = Fdwl(ok).*vDwl(ok)./vAct(ok);   F = F(k);
Ft = interp1(tu,F,tren.t,'pchip',NaN);
Ft(tren.t > tu(end)) = interp1(tu(end-20:end),F(end-20:end),tren.t(tren.t > tu(end)),'linear','extrap');
Ft(isnan(Ft)) = 0;

[tt,k] = unique(t);   th = interp1(tt,pata(k),tren.t);
r = min(max((th-0.5)/(2-0.5),0),1);   r = r.^2.*(3-2*r);                % relevo suave
s = tren.t/tren.tf;   F_act = r.*Ft;
save(fullfile(fileparts(mfilename('fullpath')),'fuerza_actuador.mat'),'s','F_act');
evalin('base','parametros_tren;');
fprintf('6. Fuerza del actuador calculada: máximo %.2f kN\n',max(abs(F_act))/1000);
end
