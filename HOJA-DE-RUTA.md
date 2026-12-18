# Roblox TOP · Hoja de ruta del prototipo 0.1

17 de diciembre de 2026 · Nombre de carpeta provisional. El título comercial queda pendiente.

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

## Decisiones para esta prueba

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

## Siguiente prueba de diseño

Una vez validado el duelo, probar una ronda con una salida que abre en el último minuto. El arma inicial queda protegida y el jugador decide si arriesga el botín peleando o lo asegura al salir. Comparar con una segunda variante que conserva el equipo al morir. Medir cuántos vuelven a jugar y si la diferencia de equipo hace que abandonen los nuevos antes de elegir las reglas definitivas.
