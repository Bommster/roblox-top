# Roblox TOP · Prototipo 0.2

**Para jugar ya**, abrí [Practica.html](Practica.html) con Chrome o Edge y elegí una clase. La práctica funciona sin conexión ni cuenta y usa el mismo mapa y las mismas reglas de combate que el proyecto de Roblox. El dibujo, la cámara y los controles tienen una implementación propia para el navegador. Solo se juega contra Rook.

**Para editar o probar el PvP**, abrí [Roblox TOP.rbxl](Roblox%20TOP.rbxl) en Roblox Studio tras iniciar sesión. El archivo incluye todos los scripts y modelos. No requiere instalar plugins ni publicar la experiencia.

[Ver los dos combos en video · 10 segundos](docs/Combate-0.2.mp4)

![Corsair usa Cross Rush contra Rook en la práctica local](docs/practica.png)

## Primera ronda

1. Probá **Gunslinger** con **Iron Charm** para empezar con 25 puntos extra de vida. **Wind Charm** aumenta la velocidad en 2.
2. Pulsá **T** o hacé clic en el rival para perseguirlo y atacar. En el minimapa vos sos el punto verde. **WASD** te devuelve el control del movimiento y conserva la selección.
3. El ataque básico se activa en cuanto tenés alcance y línea de visión. Cuando el rival se acerque, usá **Q** para frenarlo y **R** para disparar. **X** suelta el objetivo, detiene la persecución y cancela las habilidades pendientes. Un clic en el piso cancela la persecución y las órdenes pendientes, pero conserva la selección.
4. Cada baja vale un punto. Reaparecés en 3 segundos con tu equipo. Volvé a marcar al rival si muere o entra en sigilo. Gana quien tenga más bajas después de 5 minutos.

| Clase | Q | E | R | F |
| --- | --- | --- | --- | --- |
| **Corsair** · dos espadas | Mist Veil · sigilo | Cross Rush · doble golpe y aturdimiento | Gale Cut · corte a distancia | Flurry · acelera ataques y movimiento |
| **Gunslinger** · pistola | Chain Shot · frena | Powder Seal · silencia | Deadeye · tiro potente | Fire Flask · fuego en área |

También podés usar **1–4** o los botones en pantalla. En Roblox hay un control táctil para moverse. La barra verde sobre las habilidades indica cuándo vuelve a estar listo el ataque básico.

### Combos para probar

- **Corsair**. Marcá con **T**, activá **F** y usá **Q** antes de que te disparen. Con **E** preparás un ataque doble que rompe el sigilo al conectar. Usá **R** mientras dura Flurry para infligir 37 puntos en vez de 28.
- **Gunslinger**. Marcá con **T**, usá **Q** para frenar al rival y **E** para silenciarlo. Dispará **R** y tirá **F** al acercarse. Usá WASD para mantener distancia.
- Si estás fuera de alcance, la habilidad queda en espera hasta 7 segundos. Podés preparar otra detrás. La primera se marca con puntos suspensivos y la siguiente con el número 2. En movimiento manual te toca acercarte. Solo se inicia la recarga al lanzar la habilidad.

El [Short de Chaos Argent](https://www.youtube.com/shorts/AAR9rd1-e6U) sirvió para estudiar la visibilidad de los golpes. Los roles tácticos se basan en la [descripción del Crusader](https://www.mmorpg.com/tales-of-pirates/news/a-look-at-the-crusader-2000067126) y las [habilidades de Sharpshooter](https://gamefaqs.gamespot.com/pc/938604-tales-of-pirates/faqs/48310). El código, los movimientos y los efectos de este prototipo son propios.

## Prueba pendiente dentro de Studio

- Iniciá una prueba con **Play**. Elegí la clase y entrá al puerto. Al entrar solo, Rook usa la clase opuesta.
- En el modo **Server & Clients**, iniciá dos clientes y elegí una clase en cada uno. Al entrar el segundo, desaparece Rook y se reinicia el marcador. Verificá que una caja bloquee los disparos y que el sigilo quite el marcador del rival.
- Al finalizar la ronda, usá **Elegir equipo** para cambiar de clase durante los 10 segundos previos a la revancha. Cerrá un cliente y comprobá que el otro vuelva a practicar contra Rook.

La versión 0.2 se concentra en el combate. La extracción, el inventario persistente, los intercambios y las ventas quedan para después del primer duelo entre dos personas. [Hoja de ruta](HOJA-DE-RUTA.md).

## Código y pruebas

Los archivos fuente están en `src/`. Las estadísticas y habilidades están en `Arena.luau`, las reglas en `Simulation.luau`, las poses y estelas en `Motion.luau` y el mapa en `Harbor.build.luau`. El servidor valida los movimientos, el daño y los tiempos de recarga. Los archivos de la práctica están en `preview/`.

En PowerShell desde esta carpeta, `./Compilar.ps1` recompila ambos archivos y ejecuta las pruebas en Luau y Lune. Usá `./Compilar.ps1 -SoloStudio` para generar solo el lugar sin Node.js. La primera compilación descarga herramientas si faltan. **Guardá aparte los cambios hechos directamente en Studio antes de recompilar** porque se reemplaza el archivo local.

Las pruebas automáticas verifican el combate, el servidor con dos clientes simulados y el contenido del lugar compilado. La prueba adicional `node tests/preview.cjs` usa Chrome y Playwright para jugar con las dos clases sin conexión. Con `node tests/combos.cjs` se verifican las ocho habilidades y el orden de ejecución. Estas comprobaciones dejan pendiente probar el motor real y un dispositivo táctil.
