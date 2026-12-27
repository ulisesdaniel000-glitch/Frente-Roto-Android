# Frente Roto — preparación de recursos

## Alcance autorizado
Terreno y texturas; bosques y vegetación; pueblos y edificios; trincheras y
fortificaciones; tanques y vehículos; explosiones y humo; sonidos militares;
interfaz táctica propia. Infantería permanece pendiente y excluida.

## Descarga ampliada
El pipeline descarga texturas PBR Poly Haven; casas y edificios militares Mint;
fortificaciones; tanques/vehículos tevy; y tres árboles CC0 de Innerscene.
Cada GLB se inspecciona para registrar mallas, nodos, materiales, texturas,
animaciones y triángulos estimados.

Los GLB con KHR_texture_basisu se decodifican a PNG con glTF Transform y
KTX-Software 4.4.2. Los que exigen EXT_meshopt_compression o
KHR_mesh_quantization se convierten con gltfpack v1.3, desactivando cuantización
y preservando nombres de nodos/materiales. Luego se prueba la importación con
Godot 4.3.

Audio militar: el pipeline descarga el mini-pack CC0 de hamsunqiu, verifica su manifiesto y convierte los WAV a OGG; los ambientes y motor de BigSoundBank se comprimen para Android. VFX sigue pendiente de descarga binaria y verificación. Interfaz se
desarrollará de forma original. Infantería no se descarga ni integra.

La validación estructural y de importación no garantiza calidad visual ni FPS,
memoria o temperatura en Android. Eso se evalúa después en una escena de prueba
y en el teléfono.


El pipeline descarga y convierte los modelos en un checkout aislado y hace rebase antes de publicar los binarios para no sobrescribir cambios simultáneos en la rama.


El lote de audio militar se verifica mediante manifiesto CC0 por archivo antes de convertirlo a OGG para Android.
