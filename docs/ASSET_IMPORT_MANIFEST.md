# Frente Roto — preparación de recursos

## Alcance
Aprobadas: terreno y texturas; bosques y vegetación; pueblos y edificios;
trincheras y fortificaciones; tanques y vehículos; explosiones y humo;
sonidos militares; interfaz táctica propia.

Infantería permanece pendiente y excluida.

## Primera descarga
El workflow de preparación descarga y valida un primer lote CC0: texturas PBR
Poly Haven; dos edificios rurales GLB de Mint; y modelos LOD2 de fortificación
y vehículo de tevy.

La rutina valida estructura GLB, firmas de imágenes, tamaños y SHA-256. Los
resultados quedan registrados en assets/external/ASSET_MANIFEST.json.

## Exclusiones deliberadas
- Pine Tree 01 de Poly Haven: 17 millones de triángulos y 1,31 GB; no se incluye
  sin una optimización específica.
- Paquetes de 3DAssets.dev: aunque CC0, algunos son estáticos, sin texturas y
  declarados como generados con IA; no se aceptan automáticamente como arte final.
- VFX y audio: fichas y licencias localizadas, pero la descarga binaria exacta
  aún debe verificarse.
- No se descarga ni integra infantería.

## Estado
La descarga/validación estructural no certifica calidad visual, importación en
Godot 4.3 ni FPS, memoria o temperatura Android. Eso requiere pruebas posteriores.
Todo el trabajo queda en development/vertical-slice-3d; main no se modifica.


## Prueba automatizada añadida

El workflow Android ejecuta tests/asset_import_test.gd tras la importación del proyecto: carga los cuatro GLB y las cuatro texturas descargadas con Godot 4.3 headless.
