# Auditoría técnica y plan de dirección — Frente Roto

Fecha: 27-12-2026
Rama auditada: `development/v0.5`
Motor: Godot 4.3
Plataforma objetivo: Android ARM64

## 1. Diagnóstico ejecutivo

El repositorio es un prototipo funcional de RTS 2D con simulación propia, renderizado por dibujo y una escena de combate. Ya tiene una base de optimización y una exportación Android automatizada. Todavía no es un videojuego completo: no existe una arquitectura de campaña, guardado, flujo de resultados, pausa integrada ni un sistema de opciones conectado de extremo a extremo.

La prioridad no debe ser sumar mapas o efectos antes de estabilizar el ciclo de juego. Primero se necesita una estructura que permita incorporar contenido sin seguir acumulando lógica en un único script.

## 2. Inventario actual

- `main.gd`: simulación, unidades, IA, combate, órdenes, economía, cámara, entrada táctil y HUD en un único script.
- `art.gd`: renderizado del terreno, objetos, unidades, efectos y minimapa.
- `main.tscn`: escena raíz de combate.
- `menu.gd` / `menu.tscn`: menú, selección de operación, briefing y ajustes locales.
- `assets/`: seis recursos SVG de terreno, infantería, tanque, coberturas y edificios.
- `test.gd`, `ui_test.gd`, `menu_test.gd`, `perf_test.gd`: pruebas headless y benchmark.
- `.github/workflows/android.yml`: importación, pruebas, exportación ARM64 y publicación del APK.

## 3. Hallazgos y riesgos

### P0 — Integridad del ciclo de juego
1. **No existe ciclo completo de misión.** La batalla termina con un valor `winner`, pero no hay pantalla de victoria/derrota, resumen, recompensa ni retorno guiado al menú.
2. **Pausa incompleta.** El botón solo detiene `step()` y cambia su texto. No hay panel modal con reanudar, reiniciar, ajustes y volver al menú.
3. **No hay guardado/carga.** “Continuar” está deshabilitado correctamente, pero todavía no hay un modelo serializable de campaña o estado de partida.
4. **Finalización ambigua.** La condición de victoria se evalúa dentro de un bucle por equipo. Si ambos equipos quedan sin unidades activas en la misma evaluación, el último equipo evaluado puede sobrescribir el resultado. Debe definirse explícitamente empate y prioridad de resolución.
5. **Unidades abatidas cuentan como fuera de combate para la victoria**, aunque la simulación contempla reanimación. Hay que decidir si el equipo pierde cuando no tiene unidades activas o cuando no quedan unidades recuperables.

### P1 — Arquitectura y mantenibilidad
1. `main.gd` concentra demasiadas responsabilidades. Separar por etapas: estado de partida, entidades/unidades, simulación/IA, órdenes, entrada/cámara, HUD y flujo de misión.
2. Los datos de la única misión están codificados directamente en `setup()`. Pasar a definiciones de misión basadas en recursos/datos: mapa, despliegues, objetivos, condiciones y dificultad.
3. El menú presenta sensibilidad de cámara y ayuda inicial como ajustes, pero esas preferencias aún no están conectadas a la cámara ni a un tutorial funcional. No deben mostrarse como opciones terminadas hasta integrarlas.
4. `_continue_game()` vuelve al menú principal; debe eliminarse o conectarse a una carga real cuando exista guardado.
5. El menú y el combate crean gran parte de su UI por código. Conviene crear componentes/escenas reutilizables para botones, paneles, HUD, diálogo y navegación.

### P1 — Diseño de interacción Android
1. La barra de combate usa una cuadrícula fija de siete columnas para catorce botones. En teléfonos estrechos, los rótulos y áreas táctiles pueden quedar comprimidos.
2. El menú necesita probarse en distintas relaciones de aspecto, alturas reducidas y orientación real del dispositivo; el test actual comprueba navegación básica, no composición visual.
3. La cámara debe respetar la sensibilidad configurada y tener límites/gestos consistentes. Deben probarse selección, arrastre, zoom y minimapa con multitáctil.
4. Falta navegación de retorno del sistema Android/Escape entre pantallas y tratamiento coherente de pausa al perder foco.

### P2 — Simulación, balance y rendimiento
1. Ya existen consultas espaciales por celdas, IA escalonada y límite de efectos; son decisiones útiles que deben conservarse.
2. `nearest_wounded()` recorre todos los heridos aliados y `cover_spot()` puede recorrer todas las coberturas y unidades. Medir antes de optimizar más; si aumenta la escala, introducir índices espaciales para heridos/coberturas.
3. El benchmark actual mide el tiempo de `step()` con 90 unidades en el runner de CI. No mide FPS, temperatura, consumo ni memoria en el teléfono objetivo.
4. Faltan telemetría reproducible y escenarios de estrés con máximos de unidades, coberturas, explosiones y duración.
5. El balance de precisión, supresión, moral, recuperación, economía y dificultad de IA está codificado como constantes. Moverlo a configuración de unidades/dificultad y cubrirlo con pruebas.

### P2 — Presentación
1. Los recursos actuales son SVG sencillos y el terreno se dibuja con patrones geométricos. Es una base legible, pero aún no ofrece identidad visual de producto terminado.
2. No hay sistema de audio, música, ambiente, mezcla ni feedback sonoro.
3. No hay icono de aplicación ni una dirección de arte unificada para menú, briefing, HUD y pantallas de resultado.
4. Los efectos deben reforzar legibilidad táctica, no competir con la información.

## 4. Decisiones de dirección técnica

- Mantener Godot 4.3 y renderizador Compatibility mientras se valida Android de gama media.
- Mantener Android ARM64 como objetivo inicial.
- No añadir dependencias ni servicios online para sistemas que pueden funcionar localmente.
- Mantener `main` estable y desarrollar por ramas/PR; no fusionar automáticamente.
- No llamar “funcional” a una opción hasta que afecte al juego y tenga prueba.
- Cada hito debe entregar: cambios de código, pruebas, APK, notas de versión y lista explícita de limitaciones.
- No rehacer el motor de simulación sin evidencia de que la arquitectura actual no pueda sostener el siguiente hito.

## 5. Hoja de ruta por hitos

### Hito A — Vertical slice de una misión completa
- Refactor mínimo del flujo de misión sin reescribir la simulación.
- Pausa modal real: reanudar, reiniciar, ajustes y volver al menú con confirmación.
- Estados de misión: briefing, en curso, victoria, derrota y resultado.
- Resolver empate/fin de misión de forma determinista.
- Pruebas de navegación y de todas las condiciones de fin.

**Criterio de aceptación:** el jugador puede abrir el juego, iniciar Sector Central, pausar, reanudar, terminar por victoria/derrota, ver resultados y regresar al menú sin reiniciar la aplicación.

### Hito B — Persistencia y opciones reales
- Modelo versionado de datos de campaña/partida.
- Guardar/cargar localmente con escritura segura y validación.
- “Continuar” habilitado solo si existe un guardado válido.
- Aplicar sensibilidad a cámara y definir el comportamiento del tutorial.
- Pruebas de guardado, carga, datos dañados y migración.

**Criterio de aceptación:** cerrar y abrir la aplicación conserva una partida válida y los ajustes; una partida corrupta no bloquea el inicio.

### Hito C — Arquitectura de contenido
- Extraer definición de misión, despliegues, objetivos, dificultad y recompensas a recursos de datos.
- Separar responsabilidades de simulación, presentación, entrada y flujo de misión.
- Crear al menos una segunda misión que use el mismo sistema sin duplicar la lógica central.

**Criterio de aceptación:** agregar una misión nueva requiere datos y recursos de escenario, no copiar el código de la simulación.

### Hito D — Calidad de producto
- Dirección de arte consistente y menú con fondo/ilustración propios.
- HUD adaptativo y controles táctiles comprobados en dispositivo.
- Audio, feedback, accesibilidad básica y ajustes completos.
- Perfil de rendimiento en el teléfono objetivo y correcciones basadas en mediciones.

**Criterio de aceptación:** build de Android validado en dispositivo real, sin errores bloqueantes y con controles legibles.

## 6. Estado de validación de esta auditoría

- GitHub Actions de la revisión visual centrada: ejecución #25, finalizada correctamente.
- Pruebas headless configuradas: simulación, UI/recursos, navegación del menú y benchmark.
- La aprobación de CI demuestra que los scripts pasan en el runner y que se exporta el APK; no demuestra por sí sola calidad visual, FPS real ni compatibilidad comprobada en todos los teléfonos.
- La auditoría es estática sobre el código y configuración del repositorio. No se afirma haber realizado una sesión de juego manual en el dispositivo.

## 7. Próxima entrega recomendada

Comenzar por el Hito A. Es el cambio con mayor impacto en la experiencia completa y crea el punto de apoyo correcto para guardado, campaña y contenido adicional. Evitar agregar más pantallas decorativas antes de cerrar este ciclo.
