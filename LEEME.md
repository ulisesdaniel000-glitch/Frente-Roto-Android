# Frente Roto (v0.5 en desarrollo)

## Novedades de v0.5
- Se incorpora un menú principal independiente de la partida.
- La pantalla inicial presenta la operación "Sector Central", su objetivo y el acceso directo a la batalla.
- Se agrega una ayuda integrada con los controles táctiles y las órdenes disponibles.
- La escena de combate original se conserva como `main.tscn`; el botón "Iniciar operación" la abre sin alterar la simulación.
- El preset Android actualiza la versión a 0.5 y mantiene exportación ARM64.
- La compilación de CI incluye una prueba headless del menú y admite la rama de desarrollo.

## Estado del proyecto
La versión 0.4 ya contenía una batalla RTS funcional en una única escena de combate. La 0.5 inicia la separación entre presentación y partida. La campaña todavía tiene una operación jugable; no se presenta como una campaña completa hasta implementar misiones adicionales, guardado y progresión.

## Arquitectura actual
- `menu.tscn` / `menu.gd`: pantalla de inicio y acceso a la operación.
- `main.tscn` / `main.gd`: simulación, IA, órdenes, combate y HUD.
- `art.gd`: renderizado 2D del campo de batalla.
- No hay motor de física por unidad: movimiento, coberturas y combate usan consultas matemáticas y `AStarGrid2D`.

## Rendimiento
- Consultas de proximidad por celdas espaciales.
- IA escalonada entre cuadros.
- HUD actualizado cinco veces por segundo.
- Efectos visuales limitados.
- El benchmark de CI mide 90 unidades activas; su presupuesto es promedio menor a 5 ms, p95 menor a 12 ms y p99 menor a 18 ms por tick. Es una prueba de CPU en el runner, no una medición de FPS ni una certificación en un teléfono.

## Próximas etapas
1. Menú, briefing, opciones, pausa/resultados y guardado.
2. Campaña basada en datos con misiones, objetivos, mapas y progresión distintos.
3. Ampliar sistemas tácticos y de apoyo.
4. Audio, escenarios y presentación.
Cada etapa debe mantener pruebas de juego, rendimiento y exportación Android.

## Instalar en Android
1. Instala Godot 4.3 (versión estándar) y abre `project.godot`.
2. En Editor > Manage Export Templates > Download and Install, instala las plantillas.
3. Configura OpenJDK 17 y Android SDK.
4. En Project > Export, usa el perfil Android y Export With Debug.
5. Copia el APK al teléfono y permite instalar desde orígenes desconocidos.

## Controles
- Toca un soldado o tanque azul para seleccionar su escuadrón. Todos, Ninguno o Caja (arrastra un rectángulo).
- Modos: Mover, Atacar, Patrullar, Seguir, Defender y Replegar.
- +Fusil y +MG cuestan 150; +Tanque cuesta 350.
- Arrastra para mover la cámara. Dos dedos para zoom y desplazamiento. El minimapa permite cambiar de sector.
- El 5.º soldado de cada escuadrón de fusileros es antitanque.

## Pruebas
En el flujo de CI:
- `godot --headless --path . -s test.gd`
- `godot --headless --path . -s ui_test.gd`
- `godot --headless --path . -s menu_test.gd`
- `godot --headless --path . -s perf_test.gd`
