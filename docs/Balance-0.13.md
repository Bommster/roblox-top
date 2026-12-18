# Pruebas de la versión 0.13

Estas mediciones se hicieron antes de [bajar la velocidad base de Corsair de 18,5 a 18](Prueba-comercio-0.13.md).

## Todos contra todos

En 600 partidas con cinco vidas se alternaron dos prioridades de ataque, distancia y objetivos heridos. Cada partida incluye las cuatro clases con el arma inicial y una clase repetida. Se rotaron posiciones y accesorios. Cada clase tuvo 750 participaciones. El ensayo prioriza combate hasta el último superviviente y no simula decisiones humanas de extracción.

| Clase | Vida por baja | Bajas | Muertes | Último en pie |
| --- | ---: | ---: | ---: | ---: |
| Corsair | 30 | 3.720 | 3.618 | 131/750 · 17,5 % |
| Gunslinger | 18 | 3.222 | 3.617 | 122/750 · 16,3 % |
| Stormcaller | 18 | 3.800 | 3.580 | 158/750 · 21,1 % |
| Tidekeeper | 20 | 3.600 | 3.527 | 189/750 · 25,2 % |

La referencia con cinco lugares es 20 %. La E de Tidekeeper hace 44 de daño base si el rival tiene 35 % de salud o menos al impactar. Para Stormcaller se midió un escudo de 18 por 7 s al conseguir una baja en rondas de grupo. En la tanda de ajuste subió de 76 a 131 supervivencias en 750 participaciones. La tabla usa semillas distintas de las de ajuste.

## 16.800 duelos a primera baja

Cada arma común se probó contra las otras siete con 300 escenarios por cruce y los lados intercambiados. Cada fila reúne 4.200 participaciones. Los empates dan medio punto.

| Arma | Resultado |
| --- | ---: |
| Twin Sabers | 53,2 % |
| Sun Staff | 53,1 % |
| Storm Staff | 50,6 % |
| Twin Daggers | 49,7 % |
| Sacred Staff | 49,4 % |
| Flintlock | 49,2 % |
| Storm Trident | 47,9 % |
| Longbow | 46,9 % |

Hay cruces desparejos. Flintlock logró 29 % contra Storm Staff y Longbow 33 % contra Twin Sabers. Con cinco vidas en duelos completos y armas iniciales, Corsair ganó 173 de 720 partidas (24 %), con un rival diferente cada 240 partidas. Es un punto pendiente de balance. No extrapolar las victorias a primera baja a la supervivencia de una ronda completa.

## Repetir desde la raíz del proyecto

```powershell
./tools/luau.exe --codegen -O2 tests/ffa.luau -a 1001
./tools/luau.exe --codegen -O2 tests/weapons.luau -a 300 176000 all
./tools/luau.exe --codegen -O2 tests/league.luau -a 120 110000 run
```

Los jugadores simulados usan los comandos de combate. El comportamiento de la IA de relleno de Studio es más simple. Las pruebas no miden latencia de Internet, diferencias de rareza ni precisión humana.
