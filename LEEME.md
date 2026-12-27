# Frente Roto (v0.4)

## Auditoría y hoja de ruta
- Arquitectura actual: una escena `Node2D`; `main.gd` administra simulación, IA, entradas y HUD; `art.gd` dibuja el campo de batalla. No hay motor de física por unidad: movimiento, coberturas y combate usan consultas matemáticas y `AStarGrid2D`.
- La auditoría encontró búsquedas repetidas de enemigos y heridos recorriendo toda la tropa, asignaciones en el conteo de unidades y elementos decorativos dibujados con muchas primitivas en cada redibujado.
- Etapa 1, rendimiento móvil: consultas de proximidad por celdas, conteo sin listas temporales, HUD actualizado 5 veces por segundo, efectos limitados, culling antes de ordenar y sprites originales para vegetación, defensas y edificios. Se conservan movimiento, cadáveres, detalles del terreno, efectos y resolución de texturas.
- El benchmark de CI mide 90 unidades activas; su presupuesto es promedio menor a 5 ms, p95 menor a 12 ms y p99 menor a 18 ms por tick. Es una prueba de CPU en el runner, no una medición de FPS ni una certificación en un teléfono.
- Etapas siguientes: (2) menú, opciones, pausa/resultados y guardado reales; (3) campaña basada en datos con misiones, objetivos, mapas y progresión distintos; (4) ampliar sistemas tácticos y de apoyo; (5) audio, escenarios y presentación. Cada etapa mantiene pruebas de juego, rendimiento y exportación Android.
- Respaldo estable previo a esta evolución: etiqueta Git `v0.3.0-stable`.

## Instalar en Android
1. En una PC, instala Godot 4.3 (versión estándar) y abre `project.godot`. F5 para probar con mouse.
2. Editor > Manage Export Templates > Download and Install.
3. Instala OpenJDK 17 y Android SDK (con Android Studio). En Editor Settings > Export > Android, indica ambas rutas.
4. En Project > Export, usa el perfil Android ya configurado y Export With Debug.
5. Copia el APK al teléfono y permite instalar desde orígenes desconocidos.

## Controles
- Toca un soldado o tanque azul para seleccionar su escuadrón. Todos, Ninguno o Caja (arrastra un rectángulo).
- Modos (resaltado en amarillo): Mover (busca cobertura), Atacar (asalto), Patrullar, Seguir (con tropas seleccionadas, toca un escuadrón no seleccionado).
- Defender, Replegar; +Fusil y +MG cuestan 150, +Tanque 350.
- Arrastra: cámara. Dos dedos: zoom y desplazamiento. Rueda del mouse en PC.
- El 5.º soldado de cada escuadrón de fusileros es antitanque.

## Arte y Android
- La nueva presentación de combate usa terreno, infantería y blindado SVG originales incluidos en `assets/`; no requiere descargas externas.
- Vegetación, caminos, defensas, edificios, humo, destellos, impactos y la interfaz táctica se dibujan con el renderizador 2D de Godot.
- La vegetación, las defensas y los edificios emplean sprites SVG originales importados como texturas para reducir primitivas de dibujo sin bajar su resolución.
- La exportación Android conserva ARM64 y firma APK de depuración. Android 12 y versiones posteriores son compatibles.
- Los botones y el minimapa ajustan sus dimensiones a la resolución disponible.

## Pruebas (PC)
godot --headless --path . -s ui_test.gd
godot --headless --path . -s test.gd
godot --headless --path . -s perf_test.gd
