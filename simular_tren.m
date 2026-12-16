function res = simular_tren()
%SIMULAR_TREN  Corre la retracción completa y guarda los resultados con unidades.
%   res.tiempo   tabla con todas las variables en cada instante
%   res.angulos  tabla cada 5° de la pata (es la columna "Simscape" para C6)
%   Archivos: resultados/resultados_tiempo.csv, resultados/angulos_cada_5_grados.csv
%             y resultados/resultados_tren.mat

carpeta = fileparts(mfilename('fullpath'));   addpath(carpeta);
salida = fullfile(carpeta,'resultados');   if ~isfolder(salida), mkdir(salida); end
m = 'TrenNariz_Sim';   load_system(fullfile(carpeta,[m '.slx']));

calibrar_fuerza();                       % fuerza del actuador para los parámetros actuales
tren = evalin('base','tren');
o = sim(m);   L = o.simlog.Mecanismo;

%% Señales del modelo
t = o.angulos.Time;   ang = o.angulos.Data;
R = squeeze(o.reacciones_kN.Data)';   F = o.fuerzas_kN.Data;
rev = {'Revoluci_n1','Revoluci_n5','Revoluci_n6','Revoluci_n8','Revoluci_n10'};
ts = L.Revoluci_n1.Rz.q.series.time;   [ts,k] = unique(ts);
w = zeros(numel(ts),5);   a = w;
for i = 1:5
    v = L.(rev{i}).Rz.w.series.values('deg/s');     w(:,i) = v(k);
    v = L.(rev{i}).Rz.b.series.values('deg/s^2');   a(:,i) = v(k);
end
w = interp1(ts, w*tren.M', t);   a = interp1(ts, a*tren.M', t);
z = @(j) mm(L.(j).Pz.p.series,k);
CE = tren.CE0 - (z('Cil_ndrico1') - first(z('Cil_ndrico1')));
FQ = tren.FQ0 - (z('Cil_ndrico2') - first(z('Cil_ndrico2')));
SJ = tren.SJ0 + (z('Cil_ndrico3') - first(z('Cil_ndrico3')));
long = interp1(ts,[CE FQ SJ],t);

%% Tabla en el tiempo
n = {'Pata','Brace_sup_AK','Brace_inf_KL','Jury_sup_BJ','Jury_inf_JK'};
T = array2table([t ang w a long F R],'VariableNames',[{'t_s'}, strcat(n,'_grados'), {'Rodilla_K_grados','Jury_en_J_grados'}, ...
    strcat(n,'_grados_s'), strcat(n,'_grados_s2'), {'Actuador_CE_mm','Downlock_FQ_mm','Resorte_SJ_mm','F_actuador_kN','F_downlock_kN'}, ...
    strcat('R_',{'T','A','K','L','C','E'},'_kN')]);

%% Tabla por ángulo de la pata, después de pasar el punto muerto del jury
pata = T.Pata_grados;   [~,im] = min(pata);
[pu,k2] = unique(pata(im:end));   X = T{im:end,:};   X = X(k2,:);
q = (0:5:90)';   q2 = min(max(q,0),pu(end));
A = array2table(interp1(pu,X,q2,'pchip'),'VariableNames',T.Properties.VariableNames);
A.Pata_grados = q;
A = [T(1,:); A];   A.Pata_grados(1) = 0;
A = addvars(A,["bloqueado";"desbloqueado";repmat("retrayendo",numel(q)-2,1);"retraído"],'Before',1,'NewVariableNames','Estado');

%% Contraste con la hoja 3 de los planos (revisión del modelo; no sustituye a C6)
planos = [528.6 280.8 279.1 165.2 177.8; 628.6 351.7 337.3 70.1 82.9; 726.3 368.4 348.3 19.1 28.7];
campos = {'Actuador_CE_mm','Downlock_FQ_mm','Resorte_SJ_mm','Rodilla_K_grados','Jury_en_J_grados'};
filas = [1, find(A.Pata_grados==45), find(A.Pata_grados==90)];
dif = abs(A{filas,campos} - planos);
fprintf('7. Diferencia máxima con la hoja 3 (0°, 45°, 90°): %.3f mm y %.3f°\n',max(dif(:,1:3),[],'all'),max(dif(:,4:5),[],'all'));
if max(dif,[],'all') > 0.15
    warning('TrenNariz:planos','El modelo ya no coincide con la hoja 3 de los planos. Revisa la geometría.');
end

carga = pata > 2.05;
fprintf('   Pata: %.2f° a %.2f° en %.1f s. Velocidad máxima %.1f °/s, aceleración máxima %.1f °/s²\n', ...
    pata(1),pata(end),t(end),max(T.Pata_grados_s),max(abs(T.Pata_grados_s2)));
fprintf('   Actuador: %.2f kN. Downlock: %.2f kN al desbloquear y %.3f kN residual después\n', ...
    max(T.F_actuador_kN),max(abs(T.F_downlock_kN(~carga))),max(abs(T.F_downlock_kN(carga))));
fprintf('   Reacciones máximas (kN): T %.1f, A %.1f, K %.1f, L %.1f, C %.1f, E %.1f\n',max(R));

res = struct('tiempo',T,'angulos',A,'tren',tren);
save(fullfile(salida,'resultados_tren.mat'),'res');
writetable(T,fullfile(salida,'resultados_tiempo.csv'));
writetable(A,fullfile(salida,'angulos_cada_5_grados.csv'));
end

function y = first(x), y = x(1); end
function y = mm(s,k), y = s.values('mm'); y = y(k); end
