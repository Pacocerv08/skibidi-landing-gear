function animar_tren(res)
%ANIMAR_TREN  Exporta la animación 3D y un segundo video con los ángulos en pantalla.
%   resultados/retraccion_3D.mp4           vista 3D de Mechanics Explorer
%   resultados/retraccion_con_angulos.mp4  vista 3D + ángulos y curvas en el tiempo
%   Ejecutar después de simular_tren. Vuelve a simular para abrir Mechanics Explorer.
carpeta = fullfile(fileparts(mfilename('fullpath')),'resultados');
if nargin < 1, load(fullfile(carpeta,'resultados_tren.mat'),'res'); end
m = 'TrenNariz_Sim';   cuadros = 30;
v3d = fullfile(carpeta,'retraccion_3D.mp4');   if isfile(v3d), delete(v3d); end

%% Se simula de nuevo para que el video corresponda siempre a estos resultados
m3 = fullfile(fileparts(mfilename('fullpath')),[m '.slx']);   open_system(m3);
evalin('base','TrenNariz_Datos; parametros_tren;');
tren = evalin('base','tren');
assert(isequal(tren.entrada,res.tren.entrada) && isequal(tren.t,res.tren.t), ...
    'Los parámetros cambiaron desde la última simulación. Ejecuta primero simular_tren.');
sim(m);

%% Video 3D
% smwritevideo termina de escribir cuando MATLAB queda libre, así que un temporizador espera
% a que el archivo se pueda abrir y entonces arma el segundo video.
smwritevideo(m,erase(v3d,'.mp4'),'VideoFormat','mpeg-4','FrameRate',cuadros,'FrameSize',[1200 900]);
delete(timerfindall('Tag','TrenNariz'));
espera = timer('Tag','TrenNariz','ExecutionMode','fixedSpacing','Period',3,'StartDelay',3,'TasksToExecute',200);
espera.TimerFcn = @(h,~) revisar(h,v3d,carpeta,res,cuadros);
start(espera);
fprintf('9. Escribiendo los videos. Tarda un par de minutos; no cierres MATLAB ni Mechanics Explorer.\n');
end

function revisar(h,v3d,carpeta,res,cuadros)
try
    lector = VideoReader(v3d);
    if lector.Duration < 0.95*res.tiempo.t_s(end), return; end
catch
    return                                  % el archivo sigue abierto
end
stop(h);   clear lector
componer(v3d,carpeta,res,cuadros);
end

function componer(v3d,carpeta,res,cuadros)
%% Video con ángulos
T = res.tiempo;   t = T.t_s;
col = [37 125 224; 244 114 48; 0 184 148; 242 166 0; 238 127 172]/255;
n  = {'Pata','Brace_sup_AK','Brace_inf_KL','Jury_sup_BJ','Jury_inf_JK'};
et = {'Pata','Brace superior A–K','Brace inferior K–L','Jury superior B–J','Jury inferior J–K'};
Y = T{:,strcat(n,'_grados')};   inter = [T.Rodilla_K_grados T.Jury_en_J_grados];
f = figure('Visible','off','Color','w','Theme','light','Units','pixels','Position',[20 20 1600 900]);
a3 = axes(f,'Units','normalized','Position',[0 0 0.62 1]);
lector = VideoReader(v3d);   im = image(a3,readFrame(lector));   axis(a3,'image','off');
tit = axes(f,'Position',[0 0.92 0.62 0.08],'Visible','off','XLim',[0 1],'YLim',[0 1]);
text(tit,0.03,0.45,'Tren de nariz: retracción','FontSize',20,'FontWeight','bold','Color',[.1 .1 .1]);
reloj = text(tit,0.97,0.45,'','FontSize',16,'HorizontalAlignment','right','Color',[.35 .35 .35]);
tx = axes(f,'Position',[0.63 0.58 0.35 0.39],'Visible','off','XLim',[0 1],'YLim',[0 8]);   hold(tx,'on');
val = gobjects(1,7);   nom = [et {'Rodilla K (interno)','Jury en J (interno)'}];
for i = 1:7
    if i <= 5, plot(tx,[0 0.05],[8-i 8-i],'-','Color',col(i,:),'LineWidth',5); end
    text(tx,0.08,8-i,nom{i},'FontSize',16,'Color',[.1 .1 .1]);
    val(i) = text(tx,1,8-i,'','FontSize',18,'FontWeight','bold','HorizontalAlignment','right','Color',[.1 .1 .1]);
end
ax = axes(f,'Position',[0.68 0.08 0.30 0.45]);   hold(ax,'on');   grid(ax,'on');   ax.GridAlpha = .12;   ax.FontSize = 12;
for i = 1:5, plot(ax,t,Y(:,i),'-','Color',col(i,:),'LineWidth',2); end
xlim(ax,[0 t(end)]);   ylim(ax,[-190 110]);   yticks(ax,-180:45:90);
xlabel(ax,'Tiempo (s)');   ylabel(ax,'Ángulo (°)');   title(ax,'Ángulo de cada eslabón','FontWeight','normal');
linea = xline(ax,0,'Color',[.3 .3 .3],'LineWidth',1.5);
pts = gobjects(1,5);
for i = 1:5, pts(i) = plot(ax,0,Y(1,i),'o','MarkerSize',9,'MarkerFaceColor',col(i,:),'MarkerEdgeColor','w'); end

v2 = fullfile(carpeta,'retraccion_con_angulos.mp4');
esc = VideoWriter(v2,'MPEG-4');   esc.FrameRate = cuadros;   esc.Quality = 95;   open(esc);
lector = VideoReader(v3d);   N = lector.NumFrames;   pausaFinal = 2*cuadros;   tam = [];
[tu,k] = unique(t);
for j = 1:N
    im.CData = read(lector,j);   tj = min((j-1)/cuadros,t(end));   if j == N, tj = t(end); end
    y = interp1(tu,Y(k,:),tj);   g = interp1(tu,inter(k,:),tj);
    reloj.String = sprintf('t = %.2f s     pata = %.1f°',tj,y(1)+(abs(y(1))<0.05)*(0-y(1)));
    for i = 1:5, val(i).String = sprintf('%.1f°',y(i)+(abs(y(i))<0.05)*(0-y(i)));   set(pts(i),'XData',tj,'YData',y(i)); end
    for i = 1:2, val(5+i).String = sprintf('%.1f°',g(i)); end
    linea.Value = tj;   drawnow;
    c = frame2im(getframe(f));
    if isempty(tam), tam = 2*floor([size(c,1) size(c,2)]/2); end
    c = imresize(c,tam);   writeVideo(esc,c);
end
for j = 1:pausaFinal, writeVideo(esc,c); end
close(esc);   close(f);
fprintf('10. Videos listos:\n    %s\n    %s\n',v3d,v2);
end
