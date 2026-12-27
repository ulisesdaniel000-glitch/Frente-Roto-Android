# Frente Roto (v0.6 en desarrollo)

## Novedades de v0.6
- Menú principal reorganizado como centro de mando.
- Flujo de nueva partida, selección de campaña y briefing de misión.
- Primera operación disponible: Sector Central. Las siguientes aparecen bloqueadas hasta su implementación.
- Pantalla de ajustes con volumen general, sensibilidad de cámara (preferencia guardada) y ayuda inicial.
- Los ajustes se guardan localmente en el dispositivo mediante ConfigFile.
- La opción Continuar aparece deshabilitada hasta que exista un sistema real de guardado; no simula una partida guardada.
- Se mantiene la escena de combate existente y el proyecto sigue compilando para Android ARM64.

## Estado honesto del desarrollo
La versión 0.6 mejora la estructura de navegación, pero todavía no es una campaña completa. La operación Sector Central sigue siendo el único mapa jugable. El guardado real, las misiones adicionales, los resultados y el menú de pausa completo están pendientes.

## Arquitectura actual
- `menu.tscn` / `menu.gd`: menú, navegación, briefing y ajustes persistentes.
- `main.tscn` / `main.gd`: simulación, IA, órdenes, combate y HUD.
- `art.gd`: renderizado 2D del campo de batalla.
- `menu_test.gd`: prueba del flujo de navegación y ajustes.
- No hay motor de física por unidad: movimiento, coberturas y combate usan consultas matemáticas y `AStarGrid2D`.

## Próximas etapas
1. Menú de pausa dentro de la batalla, reanudar, reiniciar y volver al menú.
2. Guardado/carga real de estado de campaña y resultados de misión.
3. Campaña basada en datos con mapas, objetivos y progresión distintos.
4. Ajustes conectados a controles reales, audio y presentación.
5. Mejoras tácticas, escenarios, animaciones y efectos.
Cada etapa debe mantener pruebas de juego, rendimiento y exportación Android.

## Rendimiento
- Consultas de proximidad por celdas espaciales.
- IA escalonada entre cuadros.
- HUD actualizado cinco veces por segundo.
- Efectos visuales limitados.
- El benchmark de CI no equivale a una medición de FPS en un teléfono.

## Controles
- Toca un soldado o tanque azul para seleccionar su escuadrón.
- Modos: Mover, Atacar, Patrullar, Seguir, Defender y Replegar.
- +Fusil y +MG cuestan 150; +Tanque cuesta 350.
- Arrastra para mover la cámara. Dos dedos para zoom y desplazamiento.
- El minimapa permite cambiar de sector.
- El 5.º soldado de cada escuadrón de fusileros es antitanque.

## Pruebas
El flujo de CI ejecuta `test.gd`, `ui_test.gd`, `menu_test.gd` y `perf_test.gd`, y exporta un APK Android ARM64.
