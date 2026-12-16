%% TREN DE NARIZ - ejecuta todo el proceso
% Requisitos: MATLAB R2026b, Simulink, Simscape y Simscape Multibody.
% Archivos de entrada: Assembly1.xml y los *.step exportados de Onshape con smexportonshape.
%
%   construir_tren   importa de Onshape, verifica juntas, corrige y agrega sensores
%   simular_tren     corre la retracción 0° -> 90° y guarda tablas
%   graficar_tren    gráficas del informe
%   animar_tren      video 3D y video con ángulos en pantalla
%
% Solo para ver la animación: abre TrenNariz_Sim.slx y pulsa Run.
% Para cambiar tiempo, resorte o transparencia: edita parametros_tren.m y ejecuta simular_tren.
% Si vuelves a exportar de Onshape: borra TrenNariz_Base.slx y TrenNariz_Datos.m y ejecuta este archivo.

cd(fileparts(mfilename('fullpath')));
construir_tren;
open_system('TrenNariz_Sim');
res = simular_tren;
graficar_tren(res);
animar_tren(res);
