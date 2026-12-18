# Balance 0.7 · Duelo y cinco vidas

[Ver la primera baja contra Rook en 11 segundos](Kiteo-0.7.mp4) · [Volver a los controles](../README.md)

**Gunslinger ganó 332 de 600 duelos kiteando (55,3 %) y 185 de 600 sin retroceder (30,8 %).** Al alternar disparos y movimiento pasó del 63,6 % al 32,2 % del tiempo a distancia de espada. Si Corsair empezaba a 6–15 studs, Gunslinger solo ganaba el 32 % incluso kiteando.

En la prueba de Chrome, Gunslinger usó Q y W, disparó entre clics al piso y apuntó R a la ruta de entrada de Rook durante el sigilo. Al llegar al borde giró por el muelle. Terminó la primera baja con **45/160 de vida y las cinco vidas disponibles**. En simulaciones separadas contra la IA de práctica ganó 258/300 kiteando y 223/300 sin retroceder. Rook fue más fácil que el rival con estrategias variadas.

## Comparación por cruce

Cada porcentaje corresponde a la **primera clase** de la fila. Por versión y cruce se probaron 1.200 duelos hasta la primera baja y 600 partidas de cinco vidas. No hubo empates en esta tanda.

| Cruce | Duelo 0.6 | Duelo 0.7 | Cinco vidas 0.6 | Cinco vidas 0.7 |
| --- | ---: | ---: | ---: | ---: |
| Corsair contra Gunslinger | 65,3 % | 53,1 % | 36,5 % | 55,8 % |
| Corsair contra Stormcaller | 78,4 % | 55,1 % | 59,8 % | 46,7 % |
| Corsair contra Tidekeeper | 85,5 % | 46,2 % | 65,2 % | 43,2 % |
| Gunslinger contra Stormcaller | 97,1 % | 47,5 % | 100,0 % | 56,7 % |
| Gunslinger contra Tidekeeper | 17,2 % | 51,3 % | 2,0 % | 49,0 % |
| Stormcaller contra Tidekeeper | 0,8 % | 51,1 % | 0,0 % | 57,0 % |

Con el mismo peso para los tres rivales, Corsair ganó el **48,6 %** de las partidas de cinco vidas, Gunslinger el **49,9 %**, Stormcaller el **51,2 %** y Tidekeeper el **50,3 %**. Quedan ventajas por cruce, sobre todo Stormcaller frente a Tidekeeper y Tidekeeper frente a Corsair.

## Qué cambió

- **Corsair** mantiene 13 de daño por básico. El intervalo subió de 0,53 a 0,60 s y Flurry acelera menos los ataques. Gale Cut llega a 32 studs. El combo de apertura de la prueba contra un blanco quieto bajó de 152 a 126 de daño en 4 s.
- **Gunslinger** conserva sus básicos cada 0,82 s y su alcance de 30. Deadeye recarga en 6,5 s. Si el rival se acerca durante el casteo, conviene aprovechar primero el freno de Q para abrir distancia.
- **Stormcaller** tiene 132 de vida, básicos de 16 cada 0,75 s y alcance de 24,7. Static Bind se prepara en 0,47 s y alcanza 28. Skyfall recarga en 4,1 s. Cyclone conserva el empujón y hace 10 de daño.
- **Tidekeeper** tiene 156 de vida y 18,5 de velocidad. Sus básicos tienen menos alcance y salen cada 0,80 s. Sun Lance recarga en 6 s. Fair Wind da más movilidad y menos velocidad de ataque. Se conservan la cura y el escudo.
- **Recuperación tras una baja**. Corsair recupera hasta 50 puntos de salud, Stormcaller 6 y Tidekeeper 7. Gunslinger mantiene su vida restante. El objetivo es compensar la exposición al entrar a melee y el desgaste entre reapariciones. El límite es la salud máxima y las cinco vidas siguen contando igual. Falta medir este efecto en peleas con más de dos personas.

## Cómo repetir la prueba

Desde la raíz del proyecto en PowerShell, con Luau instalado en `tools`, ejecutá estos comandos.

```powershell
./tools/luau.exe --codegen -O2 tests/league.luau -a 600 30000 duel
./tools/luau.exe --codegen -O2 tests/league.luau -a 300 30000 run
./tools/luau.exe --codegen -O2 tests/league.luau -a 300 30000 kite
```

Los argumentos indican cantidad de escenarios, semilla inicial y modo. Para comparar con 0.6 se usaron los mismos dos archivos de prueba con `Arena.luau` y `Simulation.luau` del commit `2b44743`. La tanda final usa semillas distintas de las de ajuste.

- [Los jugadores simulados](../tests/sparring.luau) usan los comandos del juego a intervalos variables. Alternan presión directa, prioridad de habilidades y prioridad de básicos. Contra sigilo solo apuntan a partir de la última posición vista.
- [La comparación](../tests/league.luau) invierte clases y posiciones por escenario. Ambos jugadores usan el mismo accesorio, rotando entre los seis. Los duelos alternan salidas normales, cobertura y tres distancias iniciales. Terminan a la primera muerte o a los 45 s. Las partidas largas usan las salidas y reapariciones del juego hasta la eliminación, extracción o tiempo límite. Los jugadores priorizan el combate. Si se agota el tiempo, se comparan las muertes.
- En `kite` se repite cada escenario con y sin órdenes de retirada para Gunslinger. Contra Rook se usa la práctica normal, con su Iron Charm y sin intercambiar lados. `melee%` mide tiempo a 6,2 studs o menos mientras ambos viven. `cycles` cuenta básicos después de ordenar una retirada y desplazarse al menos 2 studs desde el disparo anterior.
- `npm.cmd test` incluye [la secuencia de Chrome](../tests/combos.cjs). Automatiza clics y teclas y avanza el reloj de animación. Comprueba la revelación, la baja y las vidas restantes.

Los porcentajes describen estos patrones de juego. Queda por probar puntería humana, latencia de red y peleas con varios rivales en Roblox Studio.
