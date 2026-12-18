# Roblox TOP · Prototipo 0.1

**Para jugar ya**, abrí [Practica.html](Practica.html) con Chrome o Edge y elegí una clase. La práctica funciona sin conexión ni cuenta y usa el mismo mapa y las mismas reglas de combate que el proyecto de Roblox. El dibujo, la cámara y los controles tienen una implementación propia para el navegador. Solo se juega contra Rook.

**Para editar o probar el PvP**, abrí [Roblox TOP.rbxl](Roblox%20TOP.rbxl) en Roblox Studio tras iniciar sesión. El archivo incluye todos los scripts y modelos. No requiere instalar plugins ni publicar la experiencia.

![Gunslinger dispara a Rook en la plaza durante una práctica local](docs/practica.png)

## Primera ronda

1. Probá **Gunslinger** con **Iron Charm** para empezar con 25 puntos extra de vida. **Wind Charm** aumenta la velocidad en 2.
2. Pulsá **T** o hacé clic en el rival para marcarlo. En el minimapa vos sos el punto verde. **WASD** o un clic en el piso te llevan hacia el objetivo. La selección por sí sola no te mueve.
3. El ataque básico se activa en cuanto tenés alcance y línea de visión. Cuando el rival se acerque, usá **Q** para frenarlo y **R** para disparar. **X** suelta el objetivo.
4. Cada baja vale un punto. Reaparecés en 3 segundos con tu equipo. Volvé a marcar al rival si muere o entra en sigilo. Gana quien tenga más bajas después de 5 minutos.

| Clase | Q | E | R | F |
| --- | --- | --- | --- | --- |
| **Corsair** · dos espadas | Mist Veil · sigilo | Hilt Bash · aturde | Gale Cut · corte a distancia | Flurry · acelera ataques y movimiento |
| **Gunslinger** · pistola | Chain Shot · frena | Powder Seal · silencia | Deadeye · tiro potente | Fire Flask · fuego en área |

También podés usar **1–4** o los botones en pantalla. En Roblox hay un control táctil para moverse.

## Prueba pendiente dentro de Studio

- Iniciá una prueba con **Play**. Elegí la clase y entrá al puerto. Al entrar solo, Rook usa la clase opuesta.
- En el modo **Server & Clients**, iniciá dos clientes y elegí una clase en cada uno. Al entrar el segundo, desaparece Rook y se reinicia el marcador. Verificá que una caja bloquee los disparos y que el sigilo quite el marcador del rival.
- Al finalizar la ronda, usá **Elegir equipo** para cambiar de clase durante los 10 segundos previos a la revancha. Cerrá un cliente y comprobá que el otro vuelva a practicar contra Rook.

La versión 0.1 se concentra en el combate. La extracción, el inventario persistente, los intercambios y las ventas quedan para después del primer duelo entre dos personas. [Hoja de ruta](HOJA-DE-RUTA.md).

## Código y pruebas

Los archivos fuente están en `src/`. Las estadísticas y habilidades están en `Arena.luau`, las reglas en `Simulation.luau` y el mapa en `Harbor.build.luau`. El servidor valida los movimientos, el daño y los tiempos de recarga. Los archivos de la práctica están en `preview/`.

En PowerShell desde esta carpeta, `./Compilar.ps1` recompila ambos archivos y ejecuta las pruebas en Luau y Lune. Usá `./Compilar.ps1 -SoloStudio` para generar solo el lugar sin Node.js. La primera compilación descarga herramientas si faltan. **Guardá aparte los cambios hechos directamente en Studio antes de recompilar** porque se reemplaza el archivo local.

Las pruebas automáticas verifican el combate, el servidor con dos clientes simulados y el contenido del lugar compilado. La prueba adicional `node tests/preview.cjs` usa Chrome y Playwright para jugar con las dos clases sin conexión. Estas comprobaciones dejan pendiente probar el motor real y un dispositivo táctil.
