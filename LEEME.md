# Frente Roto (v0.1)
## Instalar en Android
1. En una PC, instala Godot 4.3 (versión estándar) y abre `project.godot`. F5 para probar con mouse.
2. Editor > Manage Export Templates > Download and Install.
3. Instala OpenJDK 17 y Android SDK (con Android Studio). En Editor Settings > Export > Android, indica ambas rutas.
4. Project > Export > Add > Android. Marca Export With Debug y guarda `FrenteRoto.apk`.
5. Copia el APK al teléfono y permite instalar desde orígenes desconocidos.

## Controles
- Toca un soldado azul para seleccionar o quitar su escuadrón; "Todos" los selecciona.
- Toca el terreno para enviarlos. "Mover" busca cobertura; tócalo para pasar a "Atacar" (asalto directo).
- Arrastra para mover la cámara, pellizca para zoom, toca el minimapa para saltar.
- Gana quien llega a 100 puntos en el círculo amarillo o elimina al enemigo.
