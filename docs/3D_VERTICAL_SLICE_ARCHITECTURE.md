# Frente Roto — arquitectura técnica 3D

Estado: transición a juego 3D integrado.
Rama activa: `development/fix-3d-map-coherence`.
Motor: Godot 4.3.
Plataforma: Android ARM64.
Renderizador base: Compatibility / OpenGL.

## Decisión principal
El campo de batalla jugable es exclusivamente 3D. No existe una escena alternativa de combate 2D. El HUD, los menús y el minimapa pueden usar controles 2D de Godot porque son capas de interfaz, no representación del terreno ni de las unidades.

La simulación táctica se separa de la presentación:
- `simulation.gd` es un Node lógico sin dibujo, cámara, HUD ni lectura de eventos de pantalla.
- La simulación conserva posiciones Vector2(x,z), IA, movimiento, daño, moral, economía, coberturas y órdenes.
- `battlefield_3d.gd` convierte esas entidades a nodos 3D y sincroniza posición, orientación, selección y efectos.
- `battlefield_layout.gd` mantiene las ubicaciones de casas y coberturas alineadas.
- El mundo 3D representa X como X y el segundo eje lógico como Z: Vector2(x,z) -> Vector3(x, altura, z).

Esta separación evita reescribir el comportamiento táctico al cambiar el renderizado y evita que una segunda simulación diverja de las posiciones visuales.

## Flujo de escenas
```text
menu.tscn
  -> menú / campaña / briefing
  -> main.tscn (escena de juego 3D)
       -> battlefield_3d.tscn
            -> terreno y luz
            -> BattlefieldAssets
            -> simulación lógica (simulation.gd)
            -> adaptadores visuales de unidades
            -> Camera3D
            -> HUD y minimapa
```

## Módulos actuales
- `battlefield_3d.gd`: composición del mundo, cámara, input táctil, HUD, minimapa y puente visual.
- `unit_selection.gd`: selección por toque, selección múltiple mediante recuadro y ciclo entre escuadras.
- `battlefield_assets.gd`: caminos, piso forestal, bosques MultiMesh, edificios, coberturas y defensas.
- `simulation.gd`: IA, búsqueda espacial, navegación AStarGrid2D, movimiento y economía.
- `combat_system.gd`: resolución de disparos, cobertura, daño, explosiones y daño direccional de blindados.
- `battlefield_layout.gd`: fuente determinista de posiciones del mapa.
- `menu.gd`: navegación y ajustes persistentes.

## Estado implementado
- Terreno 3D procedural con normales hacia arriba y material doble cara para Compatibility.
- Carreteras, caminos, poblados, ruinas visuales, bosques MultiMesh y defensas.
- Infantería representada con mallas 3D de bajo poligonaje.
- Tanques e IFV mediante modelos GLB LOD2.
- Daño de blindados diferenciado por impacto frontal, lateral y trasero.
- Posiciones visuales sincronizadas con las entidades lógicas.
- Cámara ortográfica aérea inclinada.
- Paneo de un dedo y zoom/paneo con dos dedos.
- Toque para seleccionar escuadra y toque sobre terreno para emitir orden.
- Selección múltiple de escuadras mediante recuadro táctil.
- Ciclo entre escuadras cercanas mediante botón HUD.
- HUD 2D como capa de interfaz y minimapa con marcadores derivados de la simulación.
- Recursos externos documentados en `assets/external/ASSET_MANIFEST.json`.

## Próximas etapas aprobadas
1. Selección individual, múltiple, recuadro y ciclo de unidades.
2. Órdenes con previsualización de ruta y línea de visión comprobada en el mundo.
3. Cobertura sincronizada con obstáculos 3D, munición y daño direccional de blindados.
4. Pool fijo de proyectiles, trazadoras, humo, impactos y explosiones.
5. Refuerzos, puntos de llegada, cupos y tiempos.
6. Sectores A/B, tickets, línea de frente y minimapa táctico completo.
7. Resources de unidades/armas y snapshot de misión con guardado/carga.
8. Perfilado en Android: FPS, memoria, temperatura, draw calls y comparación Compatibility/Mobile.

## Reglas de integración
- No reintroducir una escena de combate 2D.
- Mantener la simulación como autoridad de estado; los nodos 3D son representación.
- Mantener una sola fuente de datos para posiciones, objetivos y coberturas.
- No agregar nodos de efectos sin límites; usar pools reutilizables.
- No fusionar ramas históricas divergentes completas; portar cambios selectivos.
- Mantener pruebas headless y comprobar también el APK en dispositivo real.
- No afirmar rendimiento móvil sin mediciones en el dispositivo objetivo.

## Limitaciones conocidas
- La simulación aún usa coordenadas Vector2 como plano lógico, aunque el mundo renderizado es 3D.
- La selección múltiple y el ciclo son por escuadra; la selección individual de soldados está pendiente.
- El HUD actual es una primera interfaz de combate, no la interfaz táctica completa aprobada.
- Los efectos VFX actuales incluyen una capa de pantalla; se migrarán a efectos 3D/pools al desarrollar el sistema de combate visual.
- Los tests de CI verifican estructura y lógica, no calidad visual ni FPS del teléfono.
