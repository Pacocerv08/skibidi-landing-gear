function graficar_tren(res)
%GRAFICAR_TREN  Genera las gráficas del informe en resultados/*.png
carpeta = fullfile(fileparts(mfilename('fullpath')),'resultados');
if nargin < 1, load(fullfile(carpeta,'resultados_tren.mat'),'res'); end
T = res.tiempo;   t = T.t_s;   pata = T.Pata_grados;
% Un color fijo por eslabón en todas las gráficas
col = [37 125 224; 244 114 48; 0 184 148; 242 166 0; 238 127 172]/255;
et  = {'Pata','Brace superior A–K','Brace inferior K–L','Jury superior B–J','Jury inferior J–K'};
n   = {'Pata','Brace_sup_AK','Brace_inf_KL','Jury_sup_BJ','Jury_inf_JK'};
est = {'-','-','--','-','--'};

%% 1. Ángulos contra ángulo de la pata
f = figura([900 760]);   tl = tiledlayout(f,2,1,'TileSpacing','compact','Padding','compact');
ax = eje(tl);
for i = 2:5, plot(ax,pata,T.([n{i} '_grados']),est{i},'Color',col(i,:),'LineWidth',2,'DisplayName',et{i}); end
ylabel(ax,'Ángulo desde +X (°)');   title(ax,'Ángulo de cada eslabón durante la retracción');
legend(ax,'Location','eastoutside','Box','off');   xlim(ax,[0 90]);   xticks(ax,0:15:90);
ax = eje(tl);
plot(ax,pata,T.Rodilla_K_grados,'-','Color',[106 76 226]/255,'LineWidth',2,'DisplayName','Rodilla K');
plot(ax,pata,T.Jury_en_J_grados,'-','Color',[.4 .4 .4],'LineWidth',2,'DisplayName','Jury en J');
ylabel(ax,'Ángulo interno (°)');   xlabel(ax,'Ángulo de la pata (°)');
title(ax,'La rodilla K y el jury se cierran al subir la pata');
legend(ax,'Location','eastoutside','Box','off');   xlim(ax,[0 90]);   xticks(ax,0:15:90);   ylim(ax,[0 190]);
guardar(f,carpeta,'1_angulos_eslabones.png');

%% 2. Pata: posición, velocidad y aceleración
f = figura([900 820]);   tl = tiledlayout(f,3,1,'TileSpacing','compact','Padding','compact');
d = {'Pata_grados','\theta (°)','Posición'; 'Pata_grados_s','\omega (°/s)','Velocidad angular'; 'Pata_grados_s2','\alpha (°/s^2)','Aceleración angular'};
for i = 1:3
    ax = eje(tl);   plot(ax,t,T.(d{i,1}),'-','Color',col(1,:),'LineWidth',2);
    ylabel(ax,d{i,2});   title(ax,[d{i,3} ' de la pata']);   xlim(ax,[0 t(end)]);
end
xlabel(ax,'Tiempo (s)');   guardar(f,carpeta,'2_cinematica_pata.png');

%% 3. Velocidades y aceleraciones de los eslabones
f = figura([900 760]);   tl = tiledlayout(f,2,1,'TileSpacing','compact','Padding','compact');
u = {'_grados_s','Velocidad angular (°/s)','Velocidad angular de los eslabones'; '_grados_s2','Aceleración angular (°/s^2)','Aceleración angular de los eslabones'};
for k = 1:2
    ax = eje(tl);
    for i = 1:5, plot(ax,t,T.([n{i} u{k,1}]),est{i},'Color',col(i,:),'LineWidth',2,'DisplayName',et{i}); end
    ylabel(ax,u{k,2});   title(ax,u{k,3});   legend(ax,'Location','eastoutside','Box','off');   xlim(ax,[0 t(end)]);
end
xlabel(ax,'Tiempo (s)');   guardar(f,carpeta,'3_velocidad_aceleracion_eslabones.png');

%% 4. Fuerzas de actuación
f = figura([900 460]);   tl = tiledlayout(f,1,1,'Padding','compact');   ax = eje(tl);
[~,im] = min(pata);   tr = interp1(pata(im:end)+1e-9*(0:numel(pata)-im)',t(im:end),[0.5 2]);
ym = 1.1*max(T.F_actuador_kN);
patch(ax,tr([1 2 2 1]),[-0.5 -0.5 ym ym],[.5 .5 .5],'FaceAlpha',.15,'EdgeColor','none','HandleVisibility','off');
text(ax,mean(tr),ym*0.95,'relevo','HorizontalAlignment','center','Color',[.4 .4 .4],'FontSize',11);
plot(ax,t,T.F_actuador_kN,'-','Color',col(1,:),'LineWidth',2,'DisplayName','Actuador principal');
plot(ax,t,T.F_downlock_kN,'-','Color',col(2,:),'LineWidth',2,'DisplayName','Downlock');
xlabel(ax,'Tiempo (s)');   ylabel(ax,'Fuerza de empuje (kN)');   xlim(ax,[0 t(end)]);   ylim(ax,[-0.5 ym]);
title(ax,sprintf('El actuador principal llega a %.1f kN; el downlock solo trabaja al desbloquear',max(T.F_actuador_kN)));
legend(ax,'Location','west','Box','off');   guardar(f,carpeta,'4_fuerzas_actuadores.png');

%% 5. Reacciones en los pasadores
f = figura([1000 640]);   tl = tiledlayout(f,2,3,'TileSpacing','compact','Padding','compact');
p = {'T','Trunnion T';'C','Actuador en C';'E','Actuador en E';'A','Brace en A';'K','Rodilla K';'L','Brace en L'};
for i = 1:6
    ax = eje(tl);   y = T.(['R_' p{i,1} '_kN']);   plot(ax,pata,y,'-','Color',col(1,:),'LineWidth',2);
    [ym,j] = max(y);   plot(ax,pata(j),ym,'o','MarkerSize',8,'MarkerFaceColor',col(1,:),'MarkerEdgeColor','w');
    title(ax,sprintf('%s: máx. %.1f kN',p{i,2},ym));   xlim(ax,[-1 91]);   xticks(ax,0:30:90);   ylim(ax,[0 12.5]);
end
xlabel(tl,'Ángulo de la pata (°)');   ylabel(tl,'Reacción en el plano (kN)');
guardar(f,carpeta,'5_reacciones.png');
fprintf('8. Gráficas guardadas en resultados\\\n');
end

function f = figura(tam)
f = figure('Visible','off','Color','w','Units','pixels','Position',[50 50 tam],'Theme','light');
end
function ax = eje(tl)
ax = nexttile(tl);   hold(ax,'on');   grid(ax,'on');   box(ax,'off');
ax.FontSize = 11;   ax.GridAlpha = 0.12;   ax.XColor = [.4 .4 .4];   ax.YColor = [.4 .4 .4];
ax.Title.Color = [.1 .1 .1];   ax.TitleHorizontalAlignment = 'left';
end
function guardar(f,carpeta,nombre)
exportgraphics(f,fullfile(carpeta,nombre),'Resolution',180);   close(f);
end
