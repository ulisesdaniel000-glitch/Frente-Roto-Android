# Frente Roto (v0.3)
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
- La exportación Android conserva ARM64 y firma APK de depuración. Android 12 y versiones posteriores son compatibles.
- Los botones y el minimapa ajustan sus dimensiones a la resolución disponible.

## Pruebas (PC)
godot --headless --path . -s ui_test.gd
godot --headless --path . -s test.gd
