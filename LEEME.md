# Frente Roto (v0.2)
## Instalar en Android
1. En una PC, instala Godot 4.3 (versión estándar) y abre `project.godot`. F5 para probar con mouse.
2. Editor > Manage Export Templates > Download and Install.
3. Instala OpenJDK 17 y Android SDK (con Android Studio). En Editor Settings > Export > Android, indica ambas rutas.
4. Project > Export > Add > Android. Marca Export With Debug y guarda `FrenteRoto.apk`.
5. Copia el APK al teléfono y permite instalar desde orígenes desconocidos.

## Controles
- Toca un soldado o tanque azul para seleccionar su escuadrón. Todos, Ninguno o Caja (arrastra un rectángulo).
- Modos (resaltado en amarillo): Mover (busca cobertura), Atacar (asalto), Patrullar, Seguir (con tropas seleccionadas, toca un escuadrón no seleccionado).
- Defender, Replegar; +Fusil y +MG cuestan 150, +Tanque 350.
- Arrastra: cámara. Dos dedos: zoom y desplazamiento. Rueda del mouse en PC.
- El 5.º soldado de cada escuadrón de fusileros es antitanque.

## Pruebas (PC)
godot --headless --path . -s ui_test.gd
godot --headless --path . -s test.gd
No probado en un dispositivo Android.
