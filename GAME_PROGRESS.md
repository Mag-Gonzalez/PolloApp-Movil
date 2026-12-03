# Progreso del videojuego móvil

## Etapa 1 · Personajes y animaciones

- Pollo integrado con reposo, caminar, correr, salto, caída, aterrizaje, daño, muerte y celebración. La carrera visual empieza tras 0,45 s de avance continuo a la velocidad existente.
- Los chiles comparten el sistema de animación del pollo y alternan entre patrulla y reposo al terminar la partida. El juego todavía carece de una mecánica para derrotarlos.
- Atlas transparente en `assets/game/personajes.png`. Los cuatro PNG originales del pollo y el arte original del chile se conservan. El generador local está en `tools/generate_character_sprites.py`.
- Previsualización conjunta en [personajes-preview.gif](personajes-preview.gif). Con `flutter run`, entra a **Jugar en 8 bits** y prueba caminar, mantener la dirección, saltar, perder las vidas y llegar a la meta.
- Verificación automatizada con 23 pruebas superadas, incluido el recorrido hasta la meta. El análisis estático del código del juego y de la prueba nueva pasó sin observaciones. Queda pendiente la prueba manual en un dispositivo físico.

## Ajustes de orientación y HUD

- El atlas del pollo mira a la izquierda. Canvas refleja el sprite al mirar a la derecha y conserva la última dirección al detenerse.
- El HUD muestra nivel, puntos, salsas, corazones y avance entre la salida y la bandera. Los contadores reaccionan con un destello breve. El botón de pausa y las teclas **P** o **Esc** detienen y reanudan el motor.
- El render del pollo se verificó en ambas direcciones al caminar, correr, saltar, caer y recibir daño. Las pruebas del HUD cubren las estadísticas, el reinicio, la pausa y pantallas de 320 a 1440 px de ancho.

## Etapa 2 · Escenario, objetos y secundarios

- Terreno continuo de miga tostada, plataformas biseladas, hamburguesa por capas y decoración ajustada a las superficies. Las colisiones conservan sus rectángulos.
- Cielo, nubes y tres planos montañosos en parallax. Las nubes y la bandera tienen movimiento ambiental.
- Bloques de salsa con sello y destellos, botellas animadas y ficha giratoria al recoger una salsa. La ficha es un efecto visual de la recompensa existente.
- Chiles redibujados con patrulla y reposo. Las poses de derrota y los ciclos del pepinillo están preparados para una etapa posterior. El atlas conserva los fotogramas del pollo píxel por píxel.
- Revisé [capturas del recorrido](escenario-preview.png), la recogida y el progreso al 100 %. Pasaron las 26 pruebas del proyecto y dos comprobaciones adicionales de render. Queda pendiente la prueba en un dispositivo físico.

## Etapa 3 · Jugabilidad y físicas

- Movimiento con aceleración y frenado, control aéreo y simulación fija a 120 Hz. El salto responde a cuánto tiempo se mantiene pulsado, conserva 100 ms de tolerancia al salir de un borde y acepta pulsaciones hasta 120 ms antes de aterrizar.
- Colisiones por eje, pisotón con rebote, chiles patrulleros y pepinillos saltadores. Perder una vida provoca una reaparición temporalmente protegida. Los enemigos derrotados y recompensas recogidas se conservan durante la partida.
- Recorrido ampliado con cámara suave, ruta elevada secreta, checkpoint, tramo final de plataformas y meta que espera al aterrizaje antes de celebrar.
- Salsa picante y mostaza durante 8 s, salsa legendaria durante 10 s, plataforma de impulso y cuenta atrás en el HUD aprobado.
- Comprobados el recorrido hasta el 100 %, la reaparición antes y después del checkpoint, las recompensas únicas, los tres potenciadores y la altura variable a 30 y 120 FPS. Queda pendiente la prueba en un dispositivo físico.

## Modo infinito · Implementado

- El nivel original funciona como prólogo. La antigua meta da paso a segmentos generados con control libre, ocho plantillas reutilizables, precipicios, rutas elevadas, recompensas y plataformas inestables.
- La dificultad sube con la distancia máxima hasta el nivel 8. Las seis ambientaciones cambian cada 250 m con transiciones de color limitadas al fondo y parallax continuo.
- Los checkpoints generados conservan las recompensas recogidas al reaparecer. Se retiran los segmentos lejanos y cada reinicio cambia la secuencia. El HUD conserva su diseño y muestra distancia, dificultad, récord y progreso ambiental.
- El récord se guarda en las preferencias de Android y iOS. La pantalla de derrota resume distancia, puntos, salsas y récord, e indica si se superó la marca anterior.
- Pasaron 24 pruebas, con una simulación de 1.520 m a través de las seis ambientaciones y un máximo de ocho segmentos activos. También se verificaron las uniones renderizadas, la caída y reaparición en terreno generado, la ausencia de puntos por retroceso y el guardado mediante el canal local simulado.

El código nativo de Android compiló sin conexión. Quedan pendientes la compilación de iOS y la prueba en un dispositivo físico.

Pendiente de aprobación del modo infinito.

## Etapa 4 · Diseño de recorridos

- Cada mundo incorpora un tramo firma: desvío elevado, copas con enemigo y escudo, puente inestable, escalones sobre un precipicio, túnel de maquinaria o atajo lunar. Se mantienen los jefes, puzzles, checkpoints y la dificultad progresiva existentes.
- Las recompensas de los recorridos elevados requieren desviarse y alcanzar bloques; las plataformas, enemigos y huecos cambian según el mundo. El rótulo integrado en el escenario indica la ruta sin tocar el HUD.
- Las pruebas del generador validan los seis recorridos, sus apoyos, saltos y la inserción real de la ruta del primer mundo. Pasaron 37 pruebas del proyecto; quedan 2 fallidas en `level_playthrough_test.dart` al superar el jefe (~931 m), también al desactivar temporalmente la selección de los recorridos nuevos. No se modificó el sistema de jefes.
- `flutter analyze` detecta un aviso de estilo preexistente en el checkpoint del jefe. Queda pendiente revisar esos fallos del recorrido automatizado y probar los nuevos tramos en dispositivo físico.

## Etapa 5 · Identidad mecánica y validación física

- La validación de saltos ahora comparte dimensiones del pollo, velocidad, aceleraciones, gravedad, impulso y paso fijo con el motor. Simula el recorrido completo, techos, cajas y aterrizajes; se corrigieron bloques que obstruían las rutas de la Montaña y el Valle.
- El Valle tiene rutas escalonadas y puentes móviles; el Jardín combina un precipicio obligatorio, raíces con aviso y un enemigo que dispara semillas. Se corrigió que los enemigos estacionarios no dispararan. El Océano conserva el tramo sin suelo y ahora transporta al pollo sobre balsas; la Fábrica y la Fortaleza incorporan plataformas móviles, trampas temporizadas y tiradores. La cámara acompaña las escaladas.
- Tras completar la primera rotación de seis mundos, los segmentos procedurales combinan una trampa ascendente y un tirador de otra ambientación.
- En compilaciones de desarrollo, el menú permite saltar directamente a mundo, fase, plantilla o jefe. El vuelo se archivó sin añadir sprites ni controles en [FUTURE_FEATURES.md](FUTURE_FEATURES.md).
- Pasaron las pruebas focalizadas de geometría, accesibilidad de rutas estáticas, disparo, transporte en balsas, acceso directo y mezcla posterior. En la suite completa pasaron 41 pruebas y falló una simulación automatizada que se detiene en 931 m durante el combate del Rey Hamburguesa; es el fallo de recorrido del jefe ya anotado en la etapa anterior. No se modificaron los jefes.
- `flutter analyze` no encontró errores; quedan avisos de estilo preexistentes. Pendiente: probar en dispositivo y completar mecánicas todavía no implementadas (péndulos, cañones, prensas/mecanismos conectados y arenas de jefe rediseñadas), además de revisar el bloqueo automatizado del jefe.

## Etapa 6 · Valle artesanal

- Se completó la validación geométrica de las recompensas del Valle. El simulador de saltos ahora recorre desde el despegue hasta el aterrizaje; antes no generaba ninguna muestra. Se recolocó la recompensa atrapada dentro de un bloque sólido en el segmento de entrada.
- Pasaron `level_one_test.dart` y `endless_course_test.dart`, incluida la comprobación de túneles, puerta con interruptor, jefe, saltos y continuidad geométrica. En `level_playthrough_test.dart` también pasó la simulación larga del curso infinito.
- Queda un test fallido ajeno al Valle: `el curso mezcla mecánicas tras completar la primera rotación` espera trampas y tiradores al abrir el nivel 7, fase 2, que actualmente selecciona un segmento procedural genérico. `flutter analyze` no encontró errores; reportó cuatro avisos informativos de estilo.
- Pendiente: prueba manual en dispositivo. El recorrido automatizado no equivale a una partida manual.
