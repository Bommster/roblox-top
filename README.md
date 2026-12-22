# Roblox TOP · Prototipo 0.13

**Autor:** Bommster

**Licencia:** [MIT](LICENSE)

**[Probar en el navegador](Practica.html)** · **[Abrir el proyecto en Studio](Roblox%20TOP.rbxl)** · [Ver el comercio en 24 segundos](docs/Comercio-0.13.mp4) · [Balance](docs/Balance-0.13.md)

![Gunslinger en el muelle con Longbow y las cuatro habilidades de arco](docs/Muelle-0.13.png)

## Hacé una compra y un intercambio

1. Abrí **Practica.html** en Chrome o Edge. Cada perfil nuevo tiene 120 de oro. En **Mercado** elegí una pieza de 100 y confirmá la compra. Dejala sin equipar.
2. En **Comercio** pulsá **Invitar al jugador 2**. La segunda ventana tiene otro inventario. Aceptá ahí.
3. En la primera ventana elegí la pieza. En la segunda agregá oro con **+5 oro**. Cada parte ofrece como máximo una pieza y una cantidad de oro.
4. Marcá **Listo** en ambas ventanas, revisá lo que entrega y recibe cada uno y confirmá en las dos. Un cambio a la oferta reinicia las dos revisiones. Si se cancela o vence el plazo, cada uno se queda con lo suyo.
5. El receptor puede equipar la pieza desde **Inventario** con la clase compatible. Para vender, usá **Mercado → Vender mis piezas**. El mercado paga el 40 % del precio de referencia. Las piezas iniciales y las que están equipadas en alguna clase quedan protegidas.

La práctica usa dos perfiles del mismo navegador. En Roblox Studio podés comerciar con dos clientes del mismo servidor local en el muelle, fuera de la cola. Usá **Server & Clients** con dos clientes. Los intercambios en Studio duran la sesión del servidor de prueba. El comercio con perfiles persistentes de Roblox queda desactivado hasta poder garantizar que ambas cuentas se guarden juntas al fallar una escritura. El oro es ficticio. No hay Robux, compras reales ni publicación.

## Jugá con cinco personajes en Studio

Abrí el lugar local y apretá F5. **Buscar partida** espera hasta 15 segundos con el muelle disponible, completa hasta cinco lugares con IA y bloquea el equipo al empezar la cuenta regresiva. Si hay otra ronda, espera a que termine. **Práctica / 1v1** mantiene el modo contra Rook. El navegador permite jugar en solitario o en dos ventanas.

Cada clase recuerda arma, casco, pechera, guantes, botas y accesorio. Tocá un espacio para filtrar y elegí una pieza para comparar antes de equipar. Todas las clases tienen sus dos armas comunes disponibles desde el inicio. Las cuatro piezas de armadura se pueden compartir. El inventario admite 80 copias además del equipo inicial.

## Probá una extracción en segundos

1. Abrí **Practica.html** con Chrome o Edge. Elegí clase, equipá un accesorio y entrá a **Práctica contra Rook · IA**.
2. Esperá la cuenta regresiva. Apretá **F1** o tocá **Abrir portal**. En la salida inicial, el primer cofre queda de camino al portal. Tocá **Ir al portal** para ir hacia él. Los cofres se recogen por proximidad.
3. Quedate quieto dentro del círculo durante **1,5 s**. Moverte, atacar o recibir daño reinicia la extracción. También podés abrir el portal después de recoger un cofre.
4. Volvé al muelle y elegí el accesorio que trajiste. Las estadísticas cambian al equiparlo. Podés preparar la siguiente partida mientras termina la anterior.

Cada jugador, incluido Rook, arranca con **cinco vidas**. Las primeras cuatro caídas cuestan una vida y el botín de la mochila. La quinta te deja fuera de esa partida y te devuelve al muelle. Tenés que empezar otra para recuperar las cinco vidas.

El portal aparece cuando resta un minuto de los cinco. Si queda un solo sobreviviente por eliminación, se abre antes y el sobreviviente puede salir con su botín. El atajo para adelantarlo se limita al navegador y Studio. Hay cinco cofres de accesorios y seis de armas o armadura por ronda. Entre los de accesorios, los dorados dan un accesorio común, los azules uno raro y el violeta del centro uno épico. Al morir dejás el botín en el piso y otro jugador puede recuperarlo. Mientras queden vidas, reaparecés a los 3 s. El equipo del muelle queda protegido. Cada copia extraída tiene su propio identificador. Al salir con éxito recibís 20 de oro, más 8 por objeto y 5 por baja hasta 10 bajas. El excedente de un inventario lleno se vende automáticamente.

En los cofres de equipo, las probabilidades son común 40 %, poco común 30 %, raro 18 %, épico 9 % y legendario 3 %. Mítico queda reservado. Cada nivel por encima de común suma 3 % de daño en armas, 3 de vida en cascos, 1 % de defensa en pecheras, 1 % de velocidad de ataque en guantes o 0,2 de velocidad en botas. Si se termina el tiempo perdés el botín que no extrajiste.

## Duelo local y controles

- **Práctica contra Rook** te enfrenta a la IA. **1v1 en dos ventanas** abre un segundo jugador en el mismo navegador y equipo. Elegí clase en cada ventana y pulsá **Listo para el duelo** en la segunda. Mantené ambas ventanas visibles. Comparten teclado y mouse, y tienen inventarios separados.
- **Clic en el rival** para acercarte y repetir básicos. **Clic en el piso** para cortar la persecución y correr. Para kitear, hacé clic en el rival, esperá el disparo y hacé clic en el piso. Repetí al recargarse el básico. [Ejemplo de kiteo con Gunslinger](docs/Kiteo-0.7.mp4).
- **Q, W, E, R** o **1–4** para preparar una habilidad. El cursor cambia de flecha a espada para los básicos y a una X al apuntar. En ataques dirigidos confirmá con clic sobre el rival. Esos clics admiten 14 píxeles extra por lado. El alcance de los ataques se conserva. Las habilidades personales empiezan con la tecla. Usá clic derecho o repetí la tecla para cancelar la mira. **X** detiene la acción y cancela el casteo. En una pantalla táctil usá los botones.
- **Durante el casteo** podés recibir daño. La barra y el anillo anticipan el impacto. El movimiento queda en espera hasta terminar. Un aturdimiento, un silencio o un empujón de Cyclone interrumpen la habilidad. Si el objetivo se oculta, se aleja demasiado o usa cobertura, el ataque puede fallar. La recarga empieza al completar la habilidad.

| Clase | Q / 1 | W / 2 | E / 3 | R / 4 |
| --- | --- | --- | --- | --- |
| Corsair | Mist Veil · 0,33 s | Cross Rush · 0,40 s | Gale Cut · 0,53 s | Flurry · 0,30 s |
| Gunslinger · arco | Twin Arrow · 0,40 s | Frost Arrow · 0,37 s | Venom Shot · 0,54 s | Arrow Rain · 0,74 s |
| Gunslinger · pistola | Chain Shot · 0,37 s | Powder Seal · 0,43 s | Deadeye · 0,77 s | Fire Flask · 0,47 s |
| Stormcaller | Frost Wake · 0,40 s | Static Bind · 0,47 s | Skyfall · 0,80 s | Cyclone · 0,47 s |
| Tidekeeper | Mending Tide · 0,60 s | Reef Ward · 0,37 s | Sun Lance · 0,53 s | Fair Wind · 0,33 s |

- **Corsair** combina la furia de R con E, que llega a 32 studs. Q oculta al terminar el casteo. Un clic de ataque rompe el sigilo. W aturde con dos tajos durante 0,6 s.
- **Gunslinger con Longbow** cambia las cuatro habilidades. Q dispara dos flechas, W frena, E causa cuatro pulsos de veneno y R revela y daña en un radio de 7 durante 2,5 s. Se apunta al suelo a un máximo de 32 studs.
- **Gunslinger con Flintlock** frena con Q, interrumpe con W y dispara a distancia con E. Para kitear, aprovechá los 0,79 s entre disparos para moverte. Si Corsair se acerca, guardá E hasta tener espacio para el casteo. Apuntá **R al piso** cerca de donde viste desaparecer a Rook. El fuego revela en un radio de 6 studs durante 3 s. El centro admite hasta 26 studs. La botella supera la cobertura y las llamas quedan bloqueadas por obstáculos.
- **Stormcaller** combina Q y E para sumar 8 de daño contra un enemigo frenado. W aturde. R empuja a los rivales visibles cercanos.
- **Tidekeeper** con Sun Staff recupera 32 de vida con Q y absorbe hasta 25 de daño con W. **Shift + Q o Shift + W y clic** permite ayudar a otro jugador. En este duelo sin equipos eso también puede beneficiar a tu rival. E frena y hace 44 de daño base en lugar de 24 si el enemigo tiene hasta 35 % de vida al impactar. El sol marca el umbral. R limpia el freno y acelera.

## Balance de las cuatro clases

En el muelle podés ver cuánta vida recupera tu clase al conseguir una baja. El límite es la vida máxima del personaje con el accesorio equipado. La recuperación no devuelve vidas gastadas.

Corsair recupera 30 por baja, Tidekeeper 20 y Gunslinger y Stormcaller 18. En rondas de tres o más, Stormcaller gana además un escudo de 18 durante 7 s por baja. Las dagas pegan más rápido con menos alcance. Storm Staff refuerza Skyfall y Sacred Staff mejora las curas y el escudo.

[Resultados y límites de la versión 0.13](docs/Balance-0.13.md).

[Pruebas de la versión 0.7](docs/Balance-0.7.md) incluye los seis cruces a una y cinco vidas, el efecto de retroceder entre disparos y los comandos para repetir las simulaciones. [Ver una extracción y un duelo en la versión anterior](docs/Muelle-0.6.mp4).

## Guardado y pruebas

La práctica guarda el inventario y la selección de la última partida en el almacenamiento local del navegador. Usá la misma ruta y perfil. El proyecto de Roblox tiene su propio inventario por cuenta, independiente de la práctica. El servidor comprueba la propiedad de cada pieza y guarda por DataStore cuando está disponible. Si el muelle indica **Solo esta sesión**, los cambios duran hasta que termine el servidor local.

[Prueba de comercio con dos clientes de Studio](docs/Prueba-comercio-0.13.md). Incluye las compras, los saldos, la corrección de los clics rápidos y el ensayo repetible. Después del ajuste, Corsair tiene 18 de velocidad base.

Para las pruebas de combate pendientes con dos clientes, abrí el lugar en Roblox Studio y usá **Server & Clients**. Probá una interrupción, una extracción en cada cliente, una revancha y una reconexión. Para validar persistencia en la nube hace falta una experiencia de prueba publicada con acceso a la API. Se usan claves separadas de prueba y producción. [Guía oficial de DataStore](https://create.roblox.com/docs/cloud-services/data-stores) · [Pruebas en Studio](https://create.roblox.com/docs/studio/testing-modes).

Desde PowerShell, `./Compilar.ps1` reconstruye el lugar y la práctica, ejecuta las pruebas Luau y Lune e inspecciona el archivo final. `./Compilar.ps1 -SoloStudio` omite la práctica. Guardá aparte las ediciones de Studio antes de recompilar. `npm.cmd test` comprueba ambas ventanas, controles, combos, extracción e inventario en Chrome. `node tests/demo.cjs` genera los fotogramas de la demostración en build/reel06. Con `./tools/luau.exe tests/balance.luau` podés medir el daño de apertura y comparar el tiempo hasta la primera baja contra un objetivo inmóvil.

Los tiempos son parámetros propios de este prototipo. Como referencia de diseño se consultaron las [variantes de animación](https://www.luisarlzproductions.com/tweaks/tweaks-main.html), las [habilidades por clase](https://talesofpirates.fandom.com/wiki/Class_Skill) y la [descripción del Crusader](https://www.mmorpg.com/tales-of-pirates/news/a-look-at-the-crusader-2000067126). [Hoja de ruta](HOJA-DE-RUTA.md).
