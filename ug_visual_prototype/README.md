# Underground Gladiators — prototipo visual independiente

Este proyecto Godot es una escena nueva creada para UG. No instancia ni reutiliza escenas, personajes, scripts, modelos, animaciones ni recursos de SLAMQUAKE.

## Qué contiene
- Ring 3D construido por código con geometría original sencilla.
- Dos luchadores construidos con mallas primitivas.
- Movimiento del jugador y aproximación/ataque básico de IA.
- Golpes con respuesta visual, resistencia e impulso.
- Mánager ringside con animación de arenga y efecto de +10 impulso.
- Árbitro como personaje de escena.
- HUD de prueba.

## Controles
- WASD: mover a Vega.
- ESPACIO: golpear.
- Q: arenga del mánager.

## Estado
Prototipo inicial de representación y bucle de combate. No es todavía el motor final ni está conectado al manager HTML, Nemesis, contratos, Universo o persistencia. Los modelos son primitivas temporales deliberadas; el objetivo de esta primera unidad es comprobar cámara, escala, escena, movimiento y lectura del combate antes de añadir complejidad.

## Ejecución
Abrir esta carpeta como proyecto en Godot 4.x y ejecutar `main.tscn`.


La comprobación automática del proyecto se ejecuta con Godot 4.7.2. El flujo de CI también genera un vídeo MP4 de 8 segundos de la escena cuando termina la prueba de humo.
