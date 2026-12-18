# Roblox TOP · Hoja de ruta del prototipo 0.13

18 de diciembre de 2026 · Nombre de carpeta provisional. El título comercial queda pendiente.

**Pregunta de la prueba**  
¿Un duelo entre dos personas en una ciudad portuaria da ganas de jugar una segunda ronda? La meta es poder comprobarlo en Studio, sin subir el proyecto ni gastar Robux.

| Paso | Alcance | Criterio para avanzar |
| --- | --- | --- |
| 1. Entorno y proyecto | Instalar Roblox Studio, preparar compilación local y control de versiones. | Abrir un archivo de lugar editable con todos sus scripts, sin precisar plugins. |
| 2. Puerto | Plaza, muelle, almacenes, calles con coberturas y caminos alternativos. | Cruzar el mapa con cámara elevada sin perder de vista al personaje. |
| 3. Duelo | Movimiento por clic o toque, selección manual, ataque básico automático y combate validado por el servidor. | Un obstáculo corta el disparo. Salir del alcance detiene los golpes. |
| 4. Clases | **Corsair** con dos espadas y **Gunslinger** con pistola. Cuatro habilidades por clase. | Cada clase puede iniciar, responder y escapar de un encuentro. |
| 5. Equipo | Armas iniciales y elección de un accesorio. | El equipo tiene un efecto comprobable sobre el personaje. |
| 6. Partida | Rondas de cinco minutos, marcador, desenlace y revancha. Rival de práctica al probar a solas. | Jugar dos rondas seguidas y pasar de práctica a PvP sin reiniciar. |
| 7. Verificación | Compilar, validar scripts y reglas, comprobar el archivo final y documentar pruebas en Studio. | Distinguir pruebas automáticas de las pruebas manuales pendientes. |

## Decisiones de la primera prueba (0.1)

- Preparar un escenario propio, con nombres de clases en inglés. No usar archivos ni elementos gráficos de otro juego.
- Usar reaparición rápida y victorias por eliminaciones para maximizar los encuentros por ronda. Este formato se limita al prototipo de combate.
- Posponer la extracción definitiva, el inventario permanente, los intercambios y la tienda hasta validar el combate. Ninguna compra real en esta versión.
- Probar primero con dos personas. Anotar si el objetivo se distingue, si el perdedor entiende cómo responder y si ambos desean repetir. Después evaluar controles táctiles y equilibrio.

## Estado de la versión 0.1

Se generaron el lugar editable de Roblox y la práctica local. Pasaron las pruebas automáticas de combate, el intercambio entre dos clientes simulados, la inspección del archivo y la práctica en Chrome con ambas clases. Falta entrar a Studio, probar el duelo con dos clientes reales y revisar los controles en un teléfono. [Cómo probarlo](README.md).

## Versión 0.2 · Combate

- Al seleccionar al rival, el personaje se acerca y mantiene el ataque básico. WASD permite controlar la distancia y X cancela la persecución.
- Los ataques alternan espadas o muestran el retroceso de la pistola. Las ocho habilidades tienen gestos o efectos diferenciados. Se muestra el motivo de los rechazos y el orden de hasta dos habilidades en espera.
- Se verificaron ambos combos en Chrome y las animaciones del lugar compilado con servicios simulados. Queda pendiente probar el PvP en Studio y ajustar el balance con dos personas.

## Versión 0.3 · Selección manual y kiteo

- El clic sobre un rival empieza los ataques básicos. Un clic en el terreno los interrumpe y permite retirarse sin cambiar el tiempo de recarga. Se retiraron el movimiento por teclado y la selección del rival más cercano.
- Cada habilidad ofensiva necesita que el jugador haga clic sobre su objetivo. El sigilo y la furia de Corsair se activan en el propio personaje.
- Se verificaron el ciclo de atacar y correr, la cancelación, la pérdida de sigilo, los objetivos múltiples y el control por mouse y tacto simulado. Queda pendiente validar el comportamiento con latencia real en Studio.

## Versión 0.4 · Fuego contra sigilo

- Gunslinger puede apuntar Fire Flask al piso, incluso sin enemigos visibles. El centro tiene un alcance de 26 studs y el fuego revela durante 3 segundos en un radio de 6. Un clic inválido permite volver a apuntar sin gastar la habilidad.
- Rook usa sigilo al acercarse. Se verificaron el lanzamiento a ciegas en la práctica y la sincronización entre dos clientes simulados. [Ver la jugada](docs/Fire-Flask-0.4.mp4).
- El prototipo local está listo para probar un duelo en Studio. Alternar las clases y comprobar si el Gunslinger puede anticipar por dónde viene el Corsair y si este tiene tiempo de esquivar o cambiar de rumbo.

## Versión 0.5 · Muelle, partidas y extracción

- Las 16 habilidades tienen animación previa, barra de casteo y una ventana en la que el rival puede atacar. El efecto se aplica al terminar. Un control durante la preparación puede evitarlo.
- Se agregaron Stormcaller y Tidekeeper. La práctica incluye un duelo local en dos ventanas para probar las cuatro clases.
- Los cinco cofres y el portal aparecen en el mapa. F1 adelanta el portal en la práctica y en Studio. Se pierde la mochila al morir. El accesorio equipado se conserva.
- El muelle permite revisar la última salida y preparar la siguiente. La práctica persiste en el navegador. El código de Roblox usa DataStore y muestra si el guardado se limita a la sesión.
- Se verificaron combate, servidor con clientes simulados, fallos de almacenamiento simulado, reconexión, eventos del lugar compilado, práctica local y duelo entre dos ventanas de Chrome. [Ver demostración](docs/Muelle-0.5.mp4).

## Versión 0.6 · Cinco vidas y ajuste de Corsair

- El quinto derribo de cada personaje lo deja fuera de la ronda. La mochila cae y el equipo del muelle se mantiene. Cuando queda un sobreviviente se abre el portal para que pueda extraer.
- QWER y 1–4 funcionan a la vez. F1 adelanta el portal en pruebas. Los ataques dirigidos tienen 14 píxeles de margen extra por lado al elegir objetivo. La flecha de movimiento, la espada y la mira indican qué hará el clic.
- Corsair conserva vida, sigilo, velocidad base y alcance. Su básico pasó de 14 a 13 de daño y de 0,48 a 0,53 s de intervalo. Flurry dura 3,5 s y otorga un 15 % de velocidad de movimiento. Cross Rush aturde 0,6 s. La bonificación de Gale Cut con Flurry bajó de 9 a 6.
- Con el mismo combo de Flurry, Cross Rush, Gale Cut y básicos desde 4 studs contra un blanco quieto, el daño en 4 s bajó de 183 a 152. El tiempo para hacer 160 de daño pasó de 3,57 a 4,50 s. Es una referencia para medir la apertura y queda pendiente comparar tasas de victoria entre personas.

## Versión 0.7 · Balance de duelos y de partidas de cinco vidas

- Se compararon los seis cruces con ambos lados del mapa, los seis accesorios y tres estilos de juego. Se midieron por separado la primera baja y la eliminación tras cinco muertes.
- Se ajustaron los intervalos entre ataques, el alcance, la movilidad y la recuperación de vida por baja. Los controles y la IA de Rook se mantienen.
- La práctica de Chrome comprueba que Gunslinger puede disparar, cortar el ataque, correr, revelar con R y vencer a Rook sin perder una vida. [Ver el video](docs/Kiteo-0.7.mp4) · [Consultar los resultados](docs/Balance-0.7.md).

## 0.8 a 0.13 · Pruebas locales

| Versión | Entrega |
| --- | --- |
| 0.8 | Remate solar de Tidekeeper y recuperación de vida por baja. Simulador de cinco combatientes. |
| 0.9 | Muelle 3D, inventario por clase y cola que completa cinco plazas con IA. |
| 0.10 | Seis espacios, copias individuales, seis cofres adicionales, raridades y extracción. Mítico reservado. |
| 0.11 | Longbow y cuatro habilidades propias de Gunslinger. |
| 0.12 | Twin Daggers, Storm Staff y Sacred Staff con modelos y atributos propios. |
| 0.13 | Oro de juego, mercado y comercio local con revisión y confirmación en ambas cuentas. |

[Probar el intercambio](README.md) · [Ver el video](docs/Comercio-0.13.mp4) · [Consultar las pruebas de balance](docs/Balance-0.13.md)

La entrega termina en 0.13. Quedan fuera el lanzamiento, las ventas con Robux y el comercio con cuentas persistentes en la nube.
