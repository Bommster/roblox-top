# Comercio entre dos clientes de Roblox Studio · 0.13

El 18 de diciembre de 2026 probamos dos clientes en un mismo servidor local, con 2.000 de oro de prueba por jugador. La versión jugable conserva 120 de oro inicial. Corsair pasó de 18,5 a 18 de velocidad base y mantiene 30 de vida por baja.

En la primera sesión, cinco pulsaciones rápidas en **+5 oro** dejaban la oferta en 5. Cada pulsación enviaba el mismo monto calculado desde la pantalla anterior. Ahora el servidor aplica los incrementos y descuentos en orden, dentro del intercambio activo. Cada cambio efectivo exige que ambos jugadores vuelvan a revisar y confirmar. En la segunda sesión ambos clientes vieron 25 y el pago fue de 25.

## Saldos de la segunda sesión

| Operación | Jugador 1 | Jugador 2 |
| --- | ---: | ---: |
| Inicio | 2.000 | 2.000 |
| J1 compra Twin Sabers y Twin Daggers. J2 compra Harbor Helm y Twin Daggers | 1.675 | 1.675 |
| J1 entrega las espadas y recibe el casco y 15 de oro | 1.690 | 1.660 |
| Cambian dagas de distinta rareza. J1 entrega 5 de oro y J2 entrega 10 | 1.695 | 1.655 |
| Cancelan una oferta después de una sola confirmación | 1.695 | 1.655 |
| Los dos ofrecen 10 a la vez y restan 15. Las ofertas quedan en cero | 1.695 | 1.655 |
| J1 paga 25 a J2 con cinco clics rápidos | 1.670 | 1.680 |
| Revenden las dagas recibidas por 40 y 90 | 1.710 | 1.770 |
| J1 compra otro Harbor Helm raro con el primero equipado | 1.485 | 1.770 |
| J2 compra el casco libre de J1 por 15 de oro | **1.500** | **1.755** |

Las primeras operaciones usaron los mismos controles del muelle mediante un script en cada cliente. Durante el cambio de dagas, modificar el oro después de una firma anuló las dos revisiones. El servidor registró los identificadores de las piezas en cada etapa y ambos clientes terminaron la secuencia automática con **PASS**.

Las dos últimas operaciones se hicieron con el mouse. Solo apareció la copia libre del casco en la lista de comercio. J1 conservó su casco equipado y los 196 de vida. J2 terminó con sus espadas equipadas y el segundo casco en el inventario. El total de 3.255 de oro coincide con los 4.000 iniciales menos 875 de compras más 130 de reventas.

## Repetir la parte automática

Desde la carpeta del proyecto, con el archivo de prueba cerrado, ejecutá en PowerShell

```powershell
./Compilar.ps1 -SoloStudio
./tools/lune.exe run tests/studio-market.build.luau
```

Abrí `build/Comercio-local.rbxl` en Studio, elegí **Servidor y clientes**, indicá **2** y arrancá la prueba. En ambos clientes aparece una franja con el progreso. El último mensaje automático indica 1.710 y 1.770 de oro respectivamente. La franja conserva esos valores al seguir jugando a mano.

El archivo de prueba desactiva el guardado y solo ejecuta el ensayo dentro de Studio. El comercio persistente entre cuentas en la nube sigue desactivado. El lugar normal se comprueba por separado para excluir los scripts de prueba y verificar el saldo inicial.
