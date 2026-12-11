# INFORME — "send reliable stream overflow" en el servidor local (Task 60, 2026-12-11)

## 1. Estado honesto

**La causa exacta del overflow todavía NO está confirmada.** Todavía no hay prueba de qué llena el
canal. Lo que sí quedó verificado en esta entrega:

1. El mensaje `127.0.0.1:27015:send reliable stream overflow` lo imprime el motor cuando se desborda el
   canal fiable **del cliente host** (datos que el cliente envía al servidor). `127.0.0.1:27015` es la
   dirección del servidor vista desde el propio cliente. Un desborde del lado servidor expulsa al jugador
   con otro texto; no es este caso.
2. Las versiones 3.77.122, 3.77.123 y 3.77.124 no podían arreglarlo: recortaron haces de efectos
   (entidades temporales), y el motor **prohíbe** enviar entidades temporales por el canal fiable. Por eso
   siguió saliendo.
3. El suite no escribe en ese canal en volumen: solo envía comandos cortos por tecla de habilidad y 9
   líneas `bind`/`unbind`. Ninguno de los 84 plugins activos usa `QueryClientConVar`, `SetClientInfo` ni
   `SetUserCvar`.

Para no quedarnos en el diagnóstico, el manager nuevo **mide el canal en tu servidor real** y este
informe trae una secuencia corta de pruebas que descarta sospechosos de uno en uno.

## 2. Qué trae el ZIP (solo archivos modificados o creados)

| Archivo | Qué cambia |
|---|---|
| `plugins/Sonic_ability_manager.smx` | **v3.77.125**: vigía de red `om_netwatch` |
| `plugins/l4d_path_to_goal.smx` | El plugin de rutas del repo no compilaba (4 errores). Arreglado y compilado |
| `scripting/Sonic_ability_manager.sp` | Fuente de la v3.77.125 |
| `scripting/include/Sally.inc` (v6.1.1), `Shadow.inc` (v6.0.1-OM), `Sage.inc` (v2.1.1), `Knuckles.inc` | **Optimización pedida:** los sprites que se buscaban en la tabla de modelos en cada uso de habilidad (y por frame en Shadow) ahora se resuelven una vez por mapa. Sin cambio visual ni de juego: misma ruta, mismo índice |
| `scripting/include/l4d_path_to_goal.inc` | Variables y lógica de lote restauradas |
| `LEARNING.md`, `CACHE_suite_code.md`, `CACHE_function_index.txt`, `DECOMPILE_DICT.txt` | Memoria actualizada, en inglés |
| `WORKLOG_PARA_REPO.md` | Historial con la sección Task ID 60 |
| `DECOMPILE_DICT/` | Diccionarios de los dos binarios nuevos |
| `scripts/` | Scripts de esta tarea |

## 3. Instalación

1. Cierra el servidor, o usa `sm plugins unload Sonic_ability_manager` y `sm plugins unload l4d_path_to_goal`.
2. Copia los dos `.smx` a `addons/sourcemod/plugins/` (reemplazan a los actuales).
3. Copia los `.sp`/`.inc` a `addons/sourcemod/scripting/` solo si recompilas por tu cuenta.
4. Arranca y escribe `sm_sjsver`: la respuesta debe empezar por `v3.77.125: VIGÍA DE RED om_netwatch`.

## 4. Lo que necesito de ti (paso decisivo)

1. En la consola: `om_netwatch 2`.
2. Juega hasta un cambio de capítulo (el momento en que sale la ráfaga).
3. Copia las líneas `[NetWatch]` de la consola, o el archivo `addons/sourcemod/logs/L*.log` de ese día, y
   envíamelas.

Cómo se lee cada línea:

* `=== mapa ... cargado`: ajustes del motor de tu servidor (`sv_pure`, `sv_allowupload`, etc.). Si dice
  "(no existe en este motor)", ese ajuste no existe en L4D2 y su prueba se descarta.
* `cmds N/s (pico en un frame P: nombres)`: comandos que tu cliente envió al servidor. Una ráfaga con
  nombres señala directamente al plugin responsable.
* `ajustes N/s`: cambios de ajustes del cliente.
* `C>S`: bytes y paquetes que el servidor recibe de tu cliente.
* `EL SERVIDOR NO RECIBE PAQUETES DE ESTE CLIENTE`: tu cliente dejó de enviar justo cuando sale la ráfaga.
  Es la firma de un canal fiable desbordado por algo interno del motor.

Pruebas de una línea, una a la vez y con un cambio de capítulo después de cada una:

| Prueba | Qué descarta |
|---|---|
| `sv_pausable 0` | Los pulsos de pausa de Tails (con 0 nunca se ejecutan) |
| `sv_allowupload 0` | Archivos que el cliente sube al servidor |
| `sv_pure 0` (solo si aparece en el volcado de ajustes) | Las comprobaciones de archivos puros |

Si el mensaje desaparece con una de ellas, ya tenemos al responsable y el siguiente arreglo va directo
sobre él. Si sigue con las tres, el origen está dentro del motor del cliente y se resuelve con el
registro de `om_netwatch`.

## 5. Sobre los .inc de los personajes

Se optimizaron las llamadas repetidas de `PrecacheModel` en `Sally.inc` (6), `Shadow.inc` (13),
`Sage.inc` (1) y `Knuckles.inc` (1). No se tocó ningún efecto, sonido, modelo ni valor de habilidad. Es
una mejora de rendimiento del servidor; no quita el overflow por sí sola, porque esos sprites no viajan
por el canal fiable.

## 6. Lo que no se pudo hacer aquí

Este entorno no tiene el juego ni tu servidor, así que el overflow no se puede reproducir. Las
conclusiones sobre el motor vienen del código fuente de referencia de Source, no del binario de L4D2.
Con el registro del paso 4 se puede cerrar la causa real.
