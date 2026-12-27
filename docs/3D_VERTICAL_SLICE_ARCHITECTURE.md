# Frente Roto — arquitectura de la vertical slice 3D/2.5D

Estado: propuesta técnica aprobada para prototipado aislado
Rama: development/vertical-slice-3d
Motor actual: Godot 4.3
Objetivo inicial: Android ARM64 / Compatibility renderer

## Decisión de arquitectura

No se reescribe la simulación de combate como primer paso. Se separan el modelo de simulación y su representación visual.

- Simulación existente: conserva posiciones Vector2, equipos, escuadras, IA, órdenes, daño, moral y economía.
- Adaptador visual: transforma cada entidad lógica a una representación 3D.
- Mundo 3D: terreno, vegetación, caminos, poblados, fortificaciones, iluminación y cámara.
- Presentación táctica: HUD y minimapa en CanvasLayer, independientes de la cámara 3D.
- Entrada: raycast al plano/terreno para convertir toques del mundo 3D a coordenadas Vector2 de simulación.

Conversión inicial:
- Simulación Vector2(x, y) -> mundo 3D Vector3(x, altura, y).
- El plano de combate mantiene la escala lógica de 2400 x 1500 unidades.
- El renderizador 3D no modifica el estado de combate; solo lee el estado y anima sus nodos visuales.
- Las órdenes del jugador se convierten de coordenadas de mundo a Vector2 y llaman al sistema de órdenes existente.

## Por qué 2.5D primero

La referencia exige profundidad, sombras, siluetas 3D y cámara aérea inclinada. Un 2.5D con terreno 3D, cámara ortográfica inclinada, objetos 3D optimizados y HUD 2D ofrece esa lectura sin el coste de un RTS 3D completo con cámara libre y simulación física compleja.

No se debe prometer una calidad final antes de probar materiales y modelos en el teléfono. El renderizador Compatibility sigue siendo la primera opción para ampliar compatibilidad Android.

## Hitos técnicos

### Estado de ejecución — 27/12/2026
- VS-0 completado: rama aislada y documentación.
- VS-1 en implementación: `battlefield_3d.tscn` y `battlefield_3d.gd` crean terreno procedural 3D con variación de altura/color, carreteras, caminos secundarios, bosques instanciados por MultiMesh, asentamiento, trincheras, cráteres, luz direccional y cámara ortográfica inclinada.
- El menú incluye una entrada explícita `RECONOCIMIENTO 3D / PRUEBA VISUAL`; avisa que es un prototipo visual sin combate.
- Se agregó `tests/vertical_slice_3d_test.gd` al workflow de Android.
- Coordenadas del terreno alineadas a la simulación existente: X 0..2400 y Z 0..1500.
- La escena sigue aislada; no reemplaza `main.tscn` ni la batalla 2D.
- Pendiente: resultado del CI de esta revisión y validación visual/FPS en el dispositivo físico.

### VS-0 — Aislamiento y arquitectura
- Rama separada; main permanece intacta.
- Documento de arquitectura y registro de licencias.
- No sustituir todavía la escena jugable existente.

### VS-1 — Terreno y cámara
- Escena 3D independiente.
- Terreno con materiales de superficie reales y variación espacial.
- Parcelas agrícolas diferenciadas, caminos curvos, bosques, población, trincheras y cráteres.
- Cámara ortográfica inclinada, paneo, zoom y límites.
- Minimap derivado del mismo mapa.
- Escala y coordenadas compatibles con la simulación existente.

### VS-2 — Unidades conectadas
- Adaptador de entidades Soldier -> Node3D.
- Infantería agrupada visualmente por escuadra, sin perder selección individual/lógica.
- Vehículos con casco y torreta separados.
- Orientación, movimiento y animación derivados de estados reales.
- Marcadores y barras de salud en espacio de pantalla.

### VS-3 — Combate y feedback
- Trazadoras y fogonazos vinculados a fire().
- Impactos y explosiones vinculados a hurt()/explode().
- Humo persistente limitado y destrucción visual.
- Sin efectos decorativos que no correspondan a eventos reales.

### VS-4 — Integración y validación
- Integrar la escena visual con el ciclo actual.
- Controles táctiles y HUD adaptativo.
- Pruebas headless de coordenadas, cámara, selección y sincronización.
- Build Android y perfil real en el dispositivo objetivo.
- No reemplazar la escena principal hasta que la vertical slice supere los criterios de aceptación.

## Criterios de aceptación de VS-1

1. El mapa no se basa en un patrón repetido ni en una única ilustración plana.
2. Se distinguen claramente campos, caminos, bosques, asentamiento, defensas y cráteres.
3. La cámara ofrece lectura aérea inclinada y zoom útil en pantalla móvil.
4. La navegación del minimapa y la cámara representa la misma geografía.
5. El rendimiento se mide por separado en CI y en dispositivo real.
6. El mapa usa assets con licencia registrada o materiales originales.

## Riesgos y límites conocidos

- La simulación actual usa coordenadas 2D y un AStarGrid2D. El terreno visual 3D debe respetar las rutas lógicas y no fingir obstáculos que la simulación no reconoce.
- La cámara 3D exige rehacer la conversión de toques y selección; no se deben mantener cálculos de pantalla 2D a ciegas.
- Los modelos con licencia CC BY requieren atribución en el juego o en créditos.
- Los assets CC0 son preferibles para texturas de base.
- Los archivos externos grandes deben tener resolución móvil (1K/2K), compresión y mipmaps.
- Un test headless no demuestra calidad artística ni FPS real.

## Política de integración

- No modificar la rama main.
- Mantener la escena de combate 2D como fallback mientras se valida el prototipo.
- No cambiar el punto de entrada del juego hasta que VS-1/VS-2 funcionen y sean aprobados.
- No declarar terminado un hito por el solo hecho de compilar.
