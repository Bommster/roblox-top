# Roblox TOP · Prototipo 0.4

**Para jugar ya**, abrí [Practica.html](Practica.html) con Chrome o Edge y elegí una clase. La práctica funciona sin conexión ni cuenta y usa el mismo mapa y las mismas reglas de combate que el proyecto de Roblox. El dibujo, la cámara y los controles tienen una implementación propia para el navegador. Solo se juega contra Rook.

**Para editar o probar el PvP**, abrí [Roblox TOP.rbxl](Roblox%20TOP.rbxl) en Roblox Studio tras iniciar sesión. El archivo incluye todos los scripts y modelos. No requiere instalar plugins ni publicar la experiencia.

[Ver cómo Fire Flask revela a Rook · 5 segundos](docs/Fire-Flask-0.4.mp4) · [Ver la selección de objetivos y el kiteo · 9 segundos](docs/Controles-0.3.mp4)

![La línea punteada marca el alcance de Fire Flask y el círculo dorado muestra dónde va a caer el fuego](docs/practica.png)

## Cómo revelar a un rival en sigilo

Elegí **Gunslinger** y esperá a que Rook se acerque. Cuando desaparezca, apretá **F** y hacé clic en el piso a unos pasos de tu personaje, hacia donde lo viste por última vez. Si acertás, aparece **¡Sigilo revelado!**. Hacé clic sobre el rival para empezar a disparar.

- El centro del fuego puede caer hasta a **26 studs** de tu personaje. Si la mira se pone roja, podés corregir el punto sin gastar la habilidad. El personaje no camina para ponerse a tiro.
- El fuego cubre un radio de **6 studs durante 3 segundos**. Rompe el sigilo al caer, si el rival entra después o si intenta ocultarse adentro. La botella pasa por encima de las cajas, pero el fuego no atraviesa obstáculos.
- El impacto inflige 8 puntos de daño y las llamas otros 6 cada medio segundo. No te dañan a vos. Fire Flask tarda 12 segundos en recargarse.

## Primera ronda

1. Probá **Gunslinger** con **Iron Charm** para empezar con 25 puntos extra de vida. **Wind Charm** aumenta la velocidad en 2.
2. **Clic en el piso** para correr. Cortás los básicos, la persecución y las habilidades pendientes. La marca verde indica el destino.
3. **Clic sobre el rival** para acercarte y repetir ataques básicos. La espada marca dónde podés atacar. Las esquinas rojas y la barra de recarga indican el ataque activo. Para kitear, dispará, hacé clic en el piso para alejarte y volvé a hacer clic sobre el rival cuando se recargue el básico.
4. **Habilidad y luego clic en el rival** para los ataques dirigidos. La **F de Gunslinger** se apunta al piso. La **Q y la F de Corsair** se activan al instante. La recarga empieza al lanzar la habilidad. Si ya estabas atacando al rival, los básicos continúan. Las habilidades por sí solas no los activan. El clic derecho o repetir la tecla cancela la mira. **X** detiene todo.
5. Cada baja vale un punto. Reaparecés en 3 segundos con tu equipo. Volvé a marcar al rival si muere o entra en sigilo. Gana quien tenga más bajas después de 5 minutos.

| Clase | Q | E | R | F |
| --- | --- | --- | --- | --- |
| **Corsair** · dos espadas | Mist Veil · sigilo | Cross Rush · doble golpe y aturdimiento | Gale Cut · corte a distancia | Flurry · acelera ataques y movimiento |
| **Gunslinger** · pistola | Chain Shot · frena | Powder Seal · silencia | Deadeye · tiro potente | Fire Flask · fuego en área |

También podés usar **1–4** o los botones en pantalla. En una pantalla táctil, tocá el piso para desplazarte o al rival para atacarlo. Para lanzar Fire Flask, tocá **Fuego** y después el piso.

### Combos para probar

- **Corsair**. Activá **F** y **Q** sin elegir objetivo. Un clic de ataque, incluso desde lejos, rompe el sigilo. Usá **E** y clic para el doble tajo. Con **R** y otro clic lanzás el corte de energía. Durante Flurry inflige 37 puntos en vez de 28.
- **Gunslinger**. Elegí **Q** y hacé clic sobre el rival para frenarlo. Hacé otro clic sobre él para disparar un básico. Al acertar, hacé clic en el piso para alejarte. Usá **R** y clic para disparar a distancia.
- Si el objetivo confirmado está lejos, el personaje busca alcance durante un máximo de 7 segundos. Podés confirmar una segunda habilidad en espera. Si el rival desaparece o hacés clic en el piso, se cancelan las órdenes pendientes.

El [Short de Chaos Argent](https://www.youtube.com/shorts/AAR9rd1-e6U) sirvió para estudiar la visibilidad de los golpes. Los roles tácticos se basan en la [descripción del Crusader](https://www.mmorpg.com/tales-of-pirates/news/a-look-at-the-crusader-2000067126) y las [habilidades de Sharpshooter](https://gamefaqs.gamespot.com/pc/938604-tales-of-pirates/faqs/48310). El código, los movimientos y los efectos de este prototipo son propios.

## Prueba pendiente dentro de Studio

- Iniciá una prueba con **Play**. Elegí la clase y entrá al puerto. Al entrar solo, Rook usa la clase opuesta.
- En el modo **Server & Clients**, iniciá dos clientes y elegí una clase en cada uno. Al entrar el segundo, desaparece Rook y se reinicia el marcador. Verificá que una caja bloquee los disparos y que el sigilo quite el marcador del rival.
- Con Corsair en sigilo, lanzá Fire Flask donde creas que se escondió. Si acertás, ambos jugadores deberían ver el fin del sigilo en el mismo instante. Probá también entrar al fuego en sigilo después del lanzamiento.
- Al finalizar la ronda, usá **Elegir equipo** para cambiar de clase durante los 10 segundos previos a la revancha. Cerrá un cliente y comprobá que el otro vuelva a practicar contra Rook.

La versión 0.4 se concentra en el combate. La extracción, el inventario persistente, los intercambios y las ventas quedan para después del primer duelo entre dos personas. [Hoja de ruta](HOJA-DE-RUTA.md).

## Código y pruebas

Los archivos fuente están en `src/`. Las estadísticas y habilidades están en `Arena.luau`, las reglas en `Simulation.luau`, las poses y estelas en `Motion.luau` y el mapa en `Harbor.build.luau`. El servidor valida los movimientos, el daño y los tiempos de recarga. Los archivos de la práctica están en `preview/`.

En PowerShell desde esta carpeta, `./Compilar.ps1` recompila ambos archivos y ejecuta las pruebas en Luau y Lune. Usá `./Compilar.ps1 -SoloStudio` para generar solo el lugar sin Node.js. La primera compilación descarga herramientas si faltan. **Guardá aparte los cambios hechos directamente en Studio antes de recompilar** porque se reemplaza el archivo local.

Las pruebas automáticas verifican el combate, el servidor con dos clientes simulados y el contenido del lugar compilado. La prueba adicional `node tests/preview.cjs` usa Chrome y Playwright para jugar con las dos clases sin conexión. Con `node tests/combos.cjs` se verifican las ocho habilidades y el orden de ejecución. Estas comprobaciones dejan pendiente probar el motor real y un dispositivo táctil.
