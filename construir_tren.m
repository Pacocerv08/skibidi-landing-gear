function construir_tren()
%CONSTRUIR_TREN  Crea TrenNariz_Sim.slx a partir de la importación de Onshape.
%   1. Importa Assembly1.xml con smimport  -> TrenNariz_Base.slx (no se modifica).
%   2. Verifica que las 21 juntas unan las piezas que indican los planos.
%   3. Copia la base a TrenNariz_Sim.slx y aplica cinco correcciones.
%   4. Agrega entrada, medición de ángulos, fuerzas, reacciones y tablero.
%   Se puede volver a ejecutar; siempre reconstruye TrenNariz_Sim.slx desde la base.

carpeta = fileparts(mfilename('fullpath'));
regreso = cd(carpeta);  limpiar = onCleanup(@() cd(regreso)); %#ok<NASGU>
base = 'TrenNariz_Base';   sim_ = 'TrenNariz_Sim';
close_system(sim_,0);
for a = {'perfil_jury.mat','fuerza_actuador.mat'}   % se recalculan al final
    if isfile(a{1}), delete(a{1}); end
end
load_system('sm_lib'); load_system('nesl_utility'); load_system('simulink');

%% 1. Importación sin reconstrucción manual
if ~isfile([base '.slx'])
    h = smimport('Assembly1.xml','ModelName',base,'DataFileName','TrenNariz_Datos');
    save_system(h, fullfile(carpeta,[base '.slx']));
    fprintf('1. Importado de Onshape: %s.slx y TrenNariz_Datos.m\n', base);
else
    load_system(fullfile(carpeta,[base '.slx']));
    fprintf('1. Se usa la importación existente: %s.slx\n', base);
end

%% 2. Mapeo de juntas contra los mates de la hoja 5
mapa = mapa_juntas();
for i = 1:size(mapa,1)
    piezas = piezas_de([base '/' mapa{i,1}]);
    assert(isequal(sort(piezas), sort(mapa(i,3:4))), 'TrenNariz:mapeo', ...
        '%s une %s y se esperaba %s-%s (%s). Revisa la exportación de Onshape.', ...
        mapa{i,1}, strjoin(piezas,'-'), mapa{i,3}, mapa{i,4}, mapa{i,2});
end
fprintf('2. Mapeo verificado: %d juntas coinciden con los planos\n', size(mapa,1));

%% 3. Correcciones sobre la copia
copyfile([base '.slx'],[sim_ '.slx']);
close_system(base,0);
load_system(fullfile(carpeta,[sim_ '.slx']));
p = @(b) [sim_ '/' b];

% 3a. Gravedad: smimport la deja en -Y, paralela a los pasadores. La vertical del ensamble es Z.
set_param(p('MechanismConfiguration'),'GravityVector','tren.gravedad','Position',[30 655 70 695]);

% 3b. Una cilíndrica por lazo en J, Q y J del resorte. Absorben 2-8 nm de error axial
%     que impedía ensamblar; el movimiento en el plano no cambia.
for j = {'Revoluci_n13','Revoluci_n11','Revoluci_n12'}
    replace_block(sim_,'SearchDepth',1,'Name',j{1},'sm_lib/Joints/Cylindrical Joint','noprompt');
end

% 3c. Posición inicial de los planos: jury bloqueado a 177.8° en lugar del punto muerto.
for j = {'Revoluci_n1','Revoluci_n5','Revoluci_n14','Revoluci_n16','Revoluci_n17','Revoluci_n10'}
    set_param(p(j{1}),'PositionTargetValue','0');
end
set_param(p('Revoluci_n13'),'RzPositionTargetSpecify','on','RzPositionTargetPriority','Low','RzPositionTargetValue','0');
set_param(p('Revoluci_n2'),'PositionTargetSpecify','off');   % su lazo ya queda definido por la cilíndrica
cil = {'Cil_ndrico1','-90','-1.003'; 'Cil_ndrico2','0','114.032'; 'Cil_ndrico3','180','43.149'};
for i = 1:3
    set_param(p(cil{i,1}),'RzPositionTargetSpecify','on','RzPositionTargetPriority','Low','RzPositionTargetValue',cil{i,2}, ...
        'PzPositionTargetSpecify','on','PzPositionTargetPriority','Low','PzPositionTargetValue',cil{i,3},'PzPositionTargetValueUnits','mm');
end

% 3d. Amortiguador en carrera 0 (estaba 165 mm más extendido) y bloqueado, igual que el giro de la rueda.
set_param(p('ControlDeslizante1'),'PositionTargetValue','10','PositionTargetValueUnits','mm', ...
    'PositionTargetPriority','High','JointMode','Locked');
set_param(p('Revoluci_n17'),'JointMode','Locked');

% 3e. P17, separador del pasador J. Assembly1.xml no lo incluye, pero P17.step sí está exportado.
%     Los planos lo fijan a P07 (Fix_Sep, Fastened): se coloca sobre el marco de referencia de P07,
%     porque ambos se modelaron en el mismo Part Studio. Si una nueva exportación ya trae P17, no se agrega.
if getSimulinkBlockHandle(p('P17_1_RIGID')) < 0
    assert(isfile('P17.step'),'TrenNariz:P17','Falta P17.step en la carpeta del proyecto.');
    sep = p('P07_1_RIGID/P17_Separador');
    add_block(p('P07_1_RIGID/Solid'),sep,'Position',[30 80 70 120]);
    set_param(sep,'ExtGeomFileName','P17.step','InertiaType','CalculateFromGeometry','BasedOnType','Density', ...
        'Density','2700','DensityUnits','kg/m^3','GraphicDiffuseColor','[0.60 0.62 0.65]','GraphicOpacity','1');
    add_line(p('P07_1_RIGID'),'P17_Separador/RConn1','ReferenceFrame/RConn1','autorouting','smart');
end

% Resorte over-center dentro de la guía S-J, y fuselaje translúcido para ver el mecanismo
set_param(p('Cil_ndrico3'),'PzSpringStiffness','tren.resorte_k','PzSpringStiffnessUnits','N/mm', ...
    'PzEquilibriumPosition','tren.resorte_PzEq','PzEquilibriumPositionUnits','mm');
set_param(p('P01_1_RIGID/Solid'),'GraphicOpacity','tren.opacidad_P01');
fprintf('3. Correcciones: gravedad, 3 juntas cilíndricas, posición inicial, amortiguador y P17\n');

%% 4. Bloques nuevos
hs = cell2mat(get_param(find_system(sim_,'SearchDepth',1,'Type','block'),'Handle'));
Simulink.BlockDiagram.createSubsystem(hs,'Name','Mecanismo');
instrumentar_mecanismo([sim_ '/Mecanismo']);
nivel_superior(sim_);

%% Configuración: el modelo se puede abrir y simular directamente
inicio = ['evalin(''base'',''TrenNariz_Datos; parametros_tren;'');'];
set_param(sim_,'PreLoadFcn',['addpath(fileparts(which(''' sim_ ''')));' newline inicio],'InitFcn',inicio);
evalin('base','TrenNariz_Datos; parametros_tren;');
set_param(sim_,'Solver','daessc','StartTime','0','StopTime','tren.tf','MaxStep','0.01','RelTol','1e-5', ...
    'SimscapeLogType','all','SimscapeLogName','simlog','SimscapeLogLimitData','off','ReturnWorkspaceOutputs','on');
save_system(sim_);
fprintf('4. Modelo listo: %s.slx\n', sim_);
calibrar_perfil();
calibrar_fuerza();
end

%% ------------------------------------------------------------------------
function mapa = mapa_juntas()
mapa = {'Revoluci_n1','Rev_Trunnion','P01','P02'; 'Revoluci_n2','Rev_E','P02','P10'; 'Revoluci_n3','Rev_C','P01','P09'
    'Revoluci_n4','Rev_F','P01','P11';  'Revoluci_n5','Rev_A','P01','P05';       'Revoluci_n6','Rev_L','P02','P06'
    'Revoluci_n7','Rev_Rodilla','P05','P06'; 'Revoluci_n8','Rev_K_Jury','P08','pinK'; 'Revoluci_n9','Rev_S','P01','P15'
    'Revoluci_n10','Rev_B','P01','P07'; 'Revoluci_n11','Rev_Q','P07','P12';      'Revoluci_n12','Rev_J_Res','P07','P16'
    'Revoluci_n13','Rev_J','P07','P08'; 'Revoluci_n14','Rev_U','P02','P13';      'Revoluci_n15','Rev_M','P13','P14'
    'Revoluci_n16','Rev_D','P03','P14'; 'Revoluci_n17','Rev_W','P03','P04'
    'Cil_ndrico1','Sld_Actuador','P09','P10'; 'Cil_ndrico2','Sld_Downlock','P11','P12'
    'Cil_ndrico3','Sld_Resorte','P15','P16';  'ControlDeslizante1','Sld_Amortiguador','P02','P03'};
end

function n = piezas_de(junta)
c = get_param(junta,'PortConnectivity');  n = cell(1,0);
for k = 1:numel(c)
    for h = c(k).DstBlock, n{end+1} = extractBefore(get_param(h,'Name'),'_'); end %#ok<AGROW>
end
end

%% ------------------------------------------------------------------------
function instrumentar_mecanismo(s)
% Conecta la entrada y los sensores con etiquetas para no cruzar líneas sobre la importación.
b = @(n) [s '/' n];

% Entradas al mecanismo
% 1) Movimiento: posición, velocidad y aceleración impuestas en Revoluci_n10 (B).
% 2) Fuerza aplicada por el actuador principal en Cil_ndrico1.
% El downlock (Cil_ndrico2) calcula la fuerza que falte para cumplir el movimiento.
y0 = 1230;
add_block('simulink/Sources/In1',b('entrada_jury'),'Position',[30 y0+23 60 y0+37]);
add_block('simulink/Signal Routing/Goto',b('Goto_entrada'),'GotoTag','entrada','TagVisibility','global','Position',[100 y0+20 160 y0+40],'ShowName','off');
add_line(s,'entrada_jury/1','Goto_entrada/1');
add_block('simulink/Sources/In1',b('fuerza_actuador'),'Position',[30 y0+83 60 y0+97]);
add_block('simulink/Signal Routing/Goto',b('Goto_fuerza'),'GotoTag','fuerza','TagVisibility','global','Position',[100 y0+80 160 y0+100],'ShowName','off');
add_line(s,'fuerza_actuador/1','Goto_fuerza/1');
entrada_fisica(s,'Entrada_B','entrada','rad',3,[320 606 362 626],'Revoluci_n10',{'MotionActuationMode','InputMotion','TorqueActuationMode','NoTorque'});
entrada_fisica(s,'Entrada_F','fuerza','N',1,[560 322 602 342],'Cil_ndrico1',{'PzTorqueActuationMode','InputTorque'});
set_param(b('Cil_ndrico2'),'PzTorqueActuationMode','ComputedTorque');

% Sensores: {junta, parámetro, etiqueta, unidad}
sens = {'Revoluci_n1','SensePosition','q_T','deg';       'Revoluci_n5','SensePosition','q_A','deg'
        'Revoluci_n6','SensePosition','q_L','deg';       'Revoluci_n8','SensePosition','q_K','deg'
        'Revoluci_n10','SensePosition','q_B','deg'
        'Revoluci_n1','SenseVelocity','w_T','deg/s';     'Revoluci_n1','SenseAcceleration','a_T','deg/s^2'
        'Cil_ndrico1','PzSenseTorqueForce','f_act','N';  'Cil_ndrico2','PzSenseTorqueForce','f_dwl','N'
        'Revoluci_n1','SenseConstraintForce','R_T','N';  'Revoluci_n5','SenseConstraintForce','R_A','N'
        'Revoluci_n7','SenseConstraintForce','R_K','N';  'Revoluci_n6','SenseConstraintForce','R_L','N'
        'Revoluci_n3','SenseConstraintForce','R_C','N';  'Revoluci_n2','SenseConstraintForce','R_E','N'};
grupos = {'giros',1:5; 'pata_vel_acel',6:7; 'fuerzas',8:9; 'reacciones',10:15};
% Alto de las juntas con sensores, para que cada puerto tenga espacio
alto = {'Revoluci_n1',[375 300 415 400]; 'Revoluci_n5',[135 405 175 465]; 'Revoluci_n6',[620 70 660 130]
        'Revoluci_n7',[135 130 175 170]; 'Revoluci_n8',[135 30 175 70];   'Revoluci_n3',[375 445 415 485]};
for i = 1:size(alto,1), set_param(b(alto{i,1}),'Position',alto{i,2}); end
yg = y0;  pend = cell(0,3);
for g = 1:size(grupos,1)
    idx = grupos{g,2};  n = numel(idx);  xg = 330 + 330*(g-1);
    add_block('simulink/Signal Routing/Mux',b(['Mux_' grupos{g,1}]),'Inputs',num2str(n),'Position',[xg+120 yg xg+125 yg+40*n]);
    add_block('simulink/Sinks/Out1',b(grupos{g,1}),'Position',[xg+165 yg+20*n-7 xg+195 yg+20*n+7]);
    add_line(s,['Mux_' grupos{g,1} '/1'],[grupos{g,1} '/1']);
    for i = 1:n
        f = sens(idx(i),:);
        a = get_param(b(f{1}),'PortHandles');  set_param(b(f{1}),f{2},'on');
        d = get_param(b(f{1}),'PortHandles');
        nuevo = setdiff([d.LConn d.RConn],[a.LConn a.RConn]);
        if ~isscalar(nuevo), error('TrenNariz:sensor','No se identificó el puerto %s de %s',f{2},f{1}); end
        pend(end+1,:) = {nuevo,f{3},f{4}}; %#ok<AGROW>
        yc = yg + 40*(i-1) + 12;
        add_block('simulink/Signal Routing/From',b(['From_' f{3}]),'GotoTag',f{3},'Position',[xg+40 yc xg+90 yc+16],'ShowName','off');
        add_line(s,['From_' f{3} '/1'],sprintf('Mux_%s/%d',grupos{g,1},i));
    end
end
% Convertidores junto a cada junta, ya con todos los puertos en su lugar
for i = 1:size(pend,1)
    r = get_param(pend{i,1},'Position');
    add_block('nesl_utility/PS-Simulink Converter',b(['PS_' pend{i,2}]),'Unit',pend{i,3}, ...
        'Position',[r(1)+10 r(2)-6 r(1)+22 r(2)+6],'ShowName','off');
    add_block('simulink/Signal Routing/Goto',b(['Goto_' pend{i,2}]),'GotoTag',pend{i,2}, ...
        'Position',[r(1)+30 r(2)-6 r(1)+64 r(2)+6],'ShowName','off');
    pc = get_param(b(['PS_' pend{i,2}]),'PortHandles');
    add_line(s,pend{i,1},pc.LConn(1));
    add_line(s,['PS_' pend{i,2} '/1'],['Goto_' pend{i,2} '/1']);
end
nota(s,[30 1180],'ENTRADA Y SENSORES (agregados). Todo lo de arriba viene de smimport.');
end

function entrada_fisica(s,nombre,tag,unidad,n,pos,junta,modo)
% Subsistema pequeño: From -> Simulink-PS Converter -> puerto de actuación de la junta
p0 = get_param([s '/' junta],'PortHandles');
set_param([s '/' junta],modo{:});
p1 = get_param([s '/' junta],'PortHandles');
e = [s '/' nombre];
add_block('simulink/Ports & Subsystems/Subsystem',e,'Position',pos,'ShowName','off');
Simulink.SubSystem.deleteContents(e);
add_block('simulink/Signal Routing/From',[e '/From'],'GotoTag',tag,'Position',[30 62 100 78]);
add_block('nesl_utility/Simulink-PS Converter',[e '/Convertir'],'Unit',unidad,'Position',[200 30 240 110]);
add_block('nesl_utility/Connection Port',[e '/PS'],'Side','Right','Position',[290 63 320 77]);
if n == 3
    set_param([e '/Convertir'],'FilteringAndDerivatives','provide','UdotUserProvided','2');
    add_block('simulink/Signal Routing/Demux',[e '/Separar'],'Outputs','3','Position',[140 30 145 110]);
    add_line(e,'From/1','Separar/1');
    for k = 1:3, add_line(e,sprintf('Separar/%d',k),sprintf('Convertir/%d',k)); end
else
    add_line(e,'From/1','Convertir/1');
end
add_line(e,'Convertir/RConn1','PS/RConn1');
q = get_param(e,'PortHandles');
add_line(s,q.RConn(1),setdiff(p1.LConn,p0.LConn),'autorouting','smart');
end

%% ------------------------------------------------------------------------
function nivel_superior(m)
b = @(n) [m '/' n];
set_param(b('Mecanismo'),'Position',[260 120 440 360],'BackgroundColor','lightBlue');

add_block('simulink/Sources/From Workspace',b('Giro_del_jury_en_B'),'VariableName','[tren.t tren.entrada]', ...
    'SampleTime','0','Interpolate','on','OutputAfterFinalValue','Holding final value','Position',[40 162 170 198]);
add_line(m,'Giro_del_jury_en_B/1','Mecanismo/1');
add_block('simulink/Sources/From Workspace',b('Fuerza_del_actuador'),'VariableName','[tren.t tren.F_act]', ...
    'SampleTime','0','Interpolate','on','OutputAfterFinalValue','Holding final value','Position',[40 282 170 318]);
add_line(m,'Fuerza_del_actuador/1','Mecanismo/2');


% Ángulos de los eslabones
a = b('Angulos');  add_block('simulink/Ports & Subsystems/Subsystem',a,'Position',[540 90 690 390]);
Simulink.SubSystem.deleteContents(a);
add_block('simulink/Sources/In1',[a '/giros'],'Position',[30 113 60 127]);
add_block('simulink/Math Operations/Gain',[a '/Signos_de_juntas'],'Gain','tren.M','Multiplication','Matrix(K*u)','Position',[100 95 170 145]);
add_block('simulink/Math Operations/Bias',[a '/Angulo_bloqueado'],'Bias','tren.ang0','Position',[210 100 270 140]);
add_block('simulink/Math Operations/Gain',[a '/Diferencia_entre_eslabones'],'Gain','tren.D','Multiplication','Matrix(K*u)','Position',[320 235 390 285]);
add_block('simulink/Math Operations/Abs',[a '/Valor_absoluto'],'Position',[430 245 460 275]);
add_block('simulink/Math Operations/Gain',[a '/Negativo'],'Gain','-1','Position',[490 245 520 275]);
add_block('simulink/Math Operations/Bias',[a '/Interno_180'],'Bias','180','Position',[550 245 590 275]);
add_block('simulink/Signal Routing/Mux',[a '/Todos'],'Inputs','[5 2]','Position',[640 100 645 270]);
add_block('simulink/Signal Routing/Demux',[a '/Separar'],'Outputs','7','Position',[700 60 705 340]);
L = {'giros/1','Signos_de_juntas/1';'Signos_de_juntas/1','Angulo_bloqueado/1';'Angulo_bloqueado/1','Todos/1'
     'Angulo_bloqueado/1','Diferencia_entre_eslabones/1';'Diferencia_entre_eslabones/1','Valor_absoluto/1'
     'Valor_absoluto/1','Negativo/1';'Negativo/1','Interno_180/1';'Interno_180/1','Todos/2';'Todos/1','Separar/1'};
for i = 1:size(L,1), add_line(a,L{i,1},L{i,2},'autorouting','smart'); end
n = {'Pata','Brace_sup_AK','Brace_inf_KL','Jury_sup_BJ','Jury_inf_JK','Rodilla_K','Jury_en_J'};
for i = 1:7
    y = 80 + 40*(i-1);
    add_block('simulink/Sinks/Out1',[a '/' n{i}],'Position',[860 y+9 890 y+23]);
    h = add_line(a,sprintf('Separar/%d',i),[n{i} '/1']);  set_param(h,'Name',n{i});
end
add_block('simulink/Signal Routing/Bus Creator',[a '/Juntar'],'Inputs','7','Position',[960 60 965 340]);
add_block('simulink/Sinks/Out1',[a '/Todos_los_angulos'],'Position',[1010 193 1040 207]);
for i = 1:7
    h = get_param(getfield(get_param([a '/Separar'],'PortHandles'),'Outport',{i}),'Line'); %#ok<GFLD>
    add_line(a,sprintf('Separar/%d',i),sprintf('Juntar/%d',i),'autorouting','smart'); set_param(h,'Name',n{i});
end
add_line(a,'Juntar/1','Todos_los_angulos/1');
add_block('simulink/Sinks/To Workspace',[a '/Guardar'],'VariableName','angulos','SaveFormat','Timeseries','Position',[700 380 790 410]);
add_line(a,'Todos/1','Guardar/1','autorouting','smart');
add_line(m,'Mecanismo/1','Angulos/1','autorouting','smart');

% Fuerzas en kN: positivas cuando el cilindro empuja para extenderse
a = b('Fuerzas_kN');  add_block('simulink/Ports & Subsystems/Subsystem',a,'Position',[540 420 690 490]);
Simulink.SubSystem.deleteContents(a);
add_block('simulink/Sources/In1',[a '/fuerzas_N'],'Position',[30 63 60 77]);
add_block('simulink/Math Operations/Gain',[a '/A_kN'],'Gain','-1/1000','Position',[100 50 160 90]);
add_block('simulink/Signal Routing/Demux',[a '/Separar'],'Outputs','2','Position',[200 40 205 100]);
add_line(a,'fuerzas_N/1','A_kN/1'); add_line(a,'A_kN/1','Separar/1');
n2 = {'Actuador_principal','Downlock'};
for i = 1:2
    y = 55 + 30*(i-1);
    add_block('simulink/Sinks/Out1',[a '/' n2{i}],'Position',[290 y-7 320 y+7]);
    h = add_line(a,sprintf('Separar/%d',i),[n2{i} '/1']);  set_param(h,'Name',n2{i});
end
add_block('simulink/Sinks/To Workspace',[a '/Guardar'],'VariableName','fuerzas_kN','SaveFormat','Timeseries','Position',[200 130 290 160]);
add_line(a,'A_kN/1','Guardar/1','autorouting','smart');
add_line(m,'Mecanismo/3','Fuerzas_kN/1','autorouting','smart');

% Reacciones en el plano del mecanismo, en kN
a = b('Reacciones_kN');  add_block('simulink/Ports & Subsystems/Subsystem',a,'Position',[540 560 690 620]);
Simulink.SubSystem.deleteContents(a);
add_block('simulink/Sources/In1',[a '/reacciones_N'],'Position',[30 63 60 77]);
add_block('simulink/Math Operations/Reshape',[a '/Por_pasador'],'OutputDimensionality','Customize','OutputDimensions','[3 6]','Position',[100 50 140 90]);
add_block('simulink/User-Defined Functions/MATLAB Function',[a '/Magnitud_en_el_plano'],'Position',[190 45 300 95]);
ch = find(sfroot,'-isa','Stateflow.EMChart','Path',[a '/Magnitud_en_el_plano']);
ch.Script = sprintf(['function R = Magnitud(F)\n%% F: 3x6 [N], columnas T A K L C E. El tercer renglón es la fuerza a lo largo del pasador.\n' ...
    'R = sqrt(F(1,:).^2 + F(2,:).^2)''/1000;   %% kN, magnitud en el plano\nend\n']);
add_block('simulink/Sinks/Out1',[a '/T_A_K_L_C_E'],'Position',[350 63 380 77]);
add_line(a,'reacciones_N/1','Por_pasador/1'); add_line(a,'Por_pasador/1','Magnitud_en_el_plano/1'); add_line(a,'Magnitud_en_el_plano/1','T_A_K_L_C_E/1');
add_block('simulink/Sinks/To Workspace',[a '/Guardar'],'VariableName','reacciones_kN','SaveFormat','Timeseries','Position',[350 120 440 150]);
add_line(a,'Magnitud_en_el_plano/1','Guardar/1','autorouting','smart');
add_line(m,'Mecanismo/4','Reacciones_kN/1','autorouting','smart');

% Tablero
for i = 1:7
    y = 98 + 33.5*(i-1);
    add_block('simulink/Sinks/Display',b([n{i} '_grados']),'Format','short','Position',[800 y-2 890 y+20],'NamePlacement','alternate','ShowName','off');
    add_line(m,sprintf('Angulos/%d',i),[n{i} '_grados/1'],'autorouting','smart');
    nota(m,[900 y],[strrep(n{i},'_',' ') ' (°)']);
end
add_block('simulink/Sinks/Scope',b('Grafica_de_angulos'),'NumInputPorts','1','Position',[800 340 840 380]);
add_line(m,'Angulos/8','Grafica_de_angulos/1','autorouting','smart');
n3 = {'Actuador principal (kN)','Downlock (kN)'};
for i = 1:2
    y = 432 + 34*(i-1);
    add_block('simulink/Sinks/Display',b([n2{i} '_kN']),'Format','short','Position',[800 y-8 890 y+14],'ShowName','off');
    add_line(m,sprintf('Fuerzas_kN/%d',i),[n2{i} '_kN/1'],'autorouting','smart');
    nota(m,[900 y-6],n3{i});
end
add_block('simulink/Sinks/Scope',b('Velocidad_y_aceleracion_pata'),'NumInputPorts','1','Position',[545 690 585 730]);
add_line(m,'Mecanismo/2','Velocidad_y_aceleracion_pata/1','autorouting','smart');
add_block('simulink/Sinks/Scope',b('Grafica_de_reacciones'),'NumInputPorts','1','Position',[800 570 840 610]);
add_line(m,'Reacciones_kN/1','Grafica_de_reacciones/1','autorouting','smart');

nota(m,[40 20],['TREN DE NARIZ - retracción de 0° a 90°. Pulsa Run para ver la animación 3D. ' ...
    'La importación de Onshape está en Mecanismo; las correcciones están en construir_tren.m.']);
end

function nota(s,xy,texto)
t = Simulink.Annotation(s,texto);  t.Position = [xy xy+[10 10]];  t.FontSize = 11;
end
