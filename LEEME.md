# Frente Roto — versión 3D en desarrollo

## Dirección del proyecto
Frente Roto es un RTS táctico para Android con campo de batalla, unidades, edificios, vegetación, caminos y fortificaciones representados en 3D. La antigua escena de combate 2D fue retirada.

## Arquitectura actual
- `menu.tscn` / `menu.gd`: menú principal, campaña, briefing y ajustes locales.
- `main.tscn`: entrada única al combate 3D; instancia `battlefield_3d.tscn`.
- `battlefield_3d.gd`: mundo, cámara, HUD táctico, minimapa y adaptadores visuales de unidades.
- `unit_selection.gd`: selección por toque, recuadro múltiple y ciclo de escuadras.
- `battlefield_assets.gd`: terreno complementario, caminos, vegetación MultiMesh, poblado y fortificaciones.
- `simulation.gd`: IA, movimiento, órdenes y economía. No dibuja ni recibe entrada 2D.
- `combat_system.gd`: disparos, cobertura, daño, explosiones y multiplicadores de blindaje frontal/lateral/trasero.
- `battlefield_layout.gd`: posiciones compartidas entre simulación y escenario.
- El modelo táctico conserva coordenadas lógicas Vector2; la presentación del campo de batalla es exclusivamente 3D. El HUD y el minimapa son interfaces 2D superpuestas, no un modo de combate 2D.

## Estado del desarrollo
- Escenario 3D integrado como escena principal.
- Terreno procedural con normales orientadas hacia arriba.
- Edificios, ruinas, vegetación, caminos, coberturas y fortificaciones 3D.
- Infantería procedural y vehículos 3D conectados a entidades reales.
- Cámara aérea inclinada con paneo táctil y zoom de dos dedos.
- Selección por toque, selección múltiple de escuadras con recuadro y ciclo entre escuadras cercanas.
- Órdenes básicas, pausa y minimapa.
- Recursos externos con manifiesto de licencias y pruebas de importación.
- Guardado, refuerzos avanzados, selección por recuadro, línea de visión completa, daño direccional y pool completo de efectos siguen pendientes.

## Renderizado y Android
- Godot 4.3.
- Compatibility / OpenGL como perfil base de compatibilidad.
- Compresión de texturas ETC2/ASTC habilitada.
- Exportación Android ARM64.
- La validación headless no sustituye la prueba visual, de FPS, memoria y temperatura en el teléfono real.

## Controles actuales
- Toque sobre una unidad aliada: seleccionar su escuadra.
- Toque sobre terreno con escuadras seleccionadas: emitir orden según el modo activo.
- Un dedo arrastrando: desplazar cámara.
- Dos dedos: zoom y desplazamiento.
- Botones HUD: Mover, Avanzar, Pausar, Caja y Ciclar.

## Pruebas
El flujo de CI ejecuta:
- `test.gd`: lógica de simulación, IA, economía y límites.
- `ui_test.gd`: escena 3D principal, cámara, unidades, HUD y entrada.
- `menu_test.gd`: navegación y ajustes.
- `perf_test.gd`: benchmark de simulación con 90 entidades.
- `tests/vertical_slice_3d_test.gd`: terreno, normales, assets, vegetación, coberturas y puente de unidades.
- `tests/asset_import_test.gd`: importación de modelos, texturas y audio.

## Política de ramas
La rama de desarrollo activa es `development/fix-3d-map-coherence`. Las ramas anteriores se conservan como historial y recuperación; no forman parte del juego ejecutable.
