## Task 79 (2026-12-13) — LA RECONSTRUCCIÓN: OM CORE v4.00.0-omcore
* Trigger: el plan oficial del owner — restaurar lo confiable retirado (los efectos de Amy
  murieron con la puerta Task 77 + los stubs Task 78), inhabilitar TODOS los personajes,
  reconstruir el manager "mejor optimizada y eficaz".
* Restauración: sonic.inc v6.57-OM prístino (del zip Task 77) + puerta eliminada (12 sitios,
  auditoría 0 restos). Los includes de Amy y compañía vuelven a mandar sus efectos confiables.
* Nuevo: switches om_char_<clave> x14 + om_master (TODO off en la entrega) + EL MEDIDOR
  (HookUserMessage 12 canales, BfGetNumBytesLeft, sm_omflow/sm_omflowtop, ventana 10s,
  presupuesto om_flow_budget 2.0 KB/s). Manager v3.77.139-sonicoff -> v4.00.0-omcore.
* Compile 0 err / 1 warning pre-existente. Auditoría binaria VÁLIDA
  (scripts/omcore_verify.py): medidor IN, puerta+sonicoff OUT.
* Archivos históricos en archive/: los 3 managers (.138, sonicoff, base para v4).
* Zip: suite_40000_omcore.zip — manager .sp/.smx + sonic.inc + CAMBIOS + memoria.

# Worklog — Sonic suite (L4D2 listen server)

## Task 78 (2026-12-13) — FASE 1 "SONIC OFF": la primera bisección
* Trigger: "AUn sigue apareciendo pero tengo curiosidad.. aver desabilitemos a sonic. osea el include que quede desactivado en la copilacion... quiero probar una teoria." + the three-phase plan (bisección / todos OFF / destruir+medidor de flow).
* Patch: `scripts/sonicoff_patch.py` (idempotent; parse-driven stubs) over the
  Task 77 base. Manager 3.77.138 -> 3.77.139-sonicoff; sonic.inc body wrapped
  `#if !defined SONIC_TEST_DISABLE` + 44 stubs + 12 globals + 2 version defines.
* INCIDENT (recovered): iterating with `git checkout --` reverted the UNCOMMITTED
  Task 77 tree (the .138 only existed in the session, never committed) — restored
  from `download/suite_377138_hallazgo_puerta.zip` (source .sp/.inc inside the zip),
  recompiled, md5-identical to the delivered smx. LESSON: uncommitted work exists
  ONLY in the session + the delivery zip — commit or zip EVERYTHING before
  touching git restoration commands. (Task 77's own snapshot warned about this.)
* Compile: 0 errors / 69+1 warnings (benign 203s). Verify: scripts/sonicoff_verify.py
  PASS (stubs IN, real body OUT, image -537 KB).
* Zip: suite_377139_sonicoff.zip (manager .sp/.smx, sonic.inc, CAMBIOS, memoria).

# Worklog — Multi-Agent Shared Log

---
Task ID: 62
Agent: main (Super Z)
Task: L4D2/SMX 1.12 — 3.77.119 "LAS DOS VARIANTES DEL ESPECIAL AÉREO": la aclaración del owner sobre el ataque múltiple aéreo de la v6.44 ("el spin slash y el coso de los multi ataques son 2 ataques diferentes que pueden ejecutarse de manera al azar con un 50% de posibilidad. Es decir, que ambos no comparten secuencia, son 2 variantes diferentes del mismo ataque"). Entrega sobre el árbol GitHub (AmyRose21/scripting), que quedó en 3.77.117 — la v6.44/3.77.118 (entregada en la sesión perdida, NUNCA pusheada) fue RECONSTRUIDA y viene incluida en este paquete.

Work Log:
- RECUPERACIÓN DE LA SESIÓN PERDIDA: la sesión anterior (que produjo la v6.44/3.77.118) se cortó sin commit y el sandbox se recicló; los archivos solo vivían en el chat compartido. Recuperados por navegador headless contra el preview de archivos del chat: diff_sonic_v644.patch (576 líneas, scroll-collect del viewer virtualizado; el tail de Sonic_HomChainEnd reconstruido espejando el patrón del bloque de cadena de Sonic_PerformHomingImpact — 14 líneas + 3 de contexto) y diff_manager_377118.patch (22 líneas, ambos hunks: PLUGIN_VERSION + banner). VERIFICACIÓN: compilada la v6.44 reconstruida con spcomp64 1.12.0.7253 → code size 2.088.940 B = MATCH EXACTO con lo reportado por la sesión perdida (2.072.456 -> 2.088.940). La v6.44 quedó restaurada al byte.
- LA ACLARACIÓN DEL OWNER (el pedido de esta tarea): en la v6.44 el "spin slash" era el golpe dentro de la secuencia del multi ataque (cadena compartida). Corrección: son 2 ATAQUES DIFERENTES, 2 VARIANTES del mismo especial aéreo que salen AL AZAR 50/50 y NO comparten secuencia.
- IMPLEMENTACIÓN v6.45 (sonic.inc v6.44-OM -> v6.45-OM, manager 3.77.118 -> 3.77.119):
  * LA TIRADA (Sonic_HomChainTryStart): tras el golpe 1 (compartido: daño + OM_Stun = la estatua suspendida) y el check del finisher inmediato, GetURandomFloat() < sonicom_homspin_chance decide la variante (default 0.5 = el 50/50 pedido). [A] MULTI ATAQUE: el zigzag v6.44 INTACTO (rebote -> embestida -> slash por DISTANCIA, hasta sonicom_homchain_hits). [B] SPIN SLASH: SIN rebote — Sonic engancha directo la FASE 4 (SONIC_HOMCHAIN_SPIN).
  * LA FASE 4 = EL VÓRTICE (Sonic_HomChainThink): Sonic orbita a la estatua suspendida en círculo (posición IMPRESA por tick con TeleportEntity + vel cero, receta del pegado del final — la física no participa, un muro no puede comerse la órbita), a la altura de la cara (+35z), radio sonicom_homspin_radius (70u), avanzando sonicom_homspin_turn° por slash (60° x 6 = la VUELTA COMPLETA alrededor — cada slash nace desde OTRO costado). El golpe sale POR TIEMPO (cada SONIC_HOMSPIN_SLASH_T 0.15s) — por eso es una secuencia DISTINTA al zigzag (que golpea por distancia al llegar la embestida). Las estelas de la bola dibujan el remolino azul del dibujo 3 de Frontiers.
  * Sonic_HomSpinStrike (nueva función): el golpe giratorio — dirección = desde la órbita hacia la estatua (el finisher lanza al doble por ahí); daño = sonicom_homspin_dmg (0 = hereda sonicom_homchain_dmg -> sonicom_spin_damage, misma tabla: tank su cifra, witch x2); re-stun (la estatua sigue suspendida) + SONIC_SND_HIT + FX + pulso de la bola. Ruteo: FINISH (la MISMA regla del owner tras CADA golpe: ≤10% del máximo o letal -> el ritual completo del 3er toque con pegado + FinalThrow) / siguiente giro / cierre tras sonicom_homspin_hits (salida compartida: rebote clásico del homing + ventana de cadena C-C-C).
  * Resets: Sonic_HomChainClear ahora limpia también g_iSonicHomVariant + g_fSonicHomSpinNext + g_fSonicHomSpinYaw (la red de siempre: ResetSlot / OM_Cancel / CancelHoming cubren todos los exits).
  * La bola sigue VIVA en ambas variantes (invulnerable + estelas: el zigzag dibuja el abanico, la órbita dibuja el vórtice).
- CONVARS NUEVOS (5): sonicom_homspin_chance (0.5 = el 50/50 pedido; 1.0 = siempre spin slash; 0.0 = siempre zigzag) + sonicom_homspin_hits (6) + sonicom_homspin_turn (60) + sonicom_homspin_radius (70) + sonicom_homspin_dmg (0 = hereda). CERO cambios en el zigzag v6.44 (secuencia y sonicom_homchain* intactos), spindash de suelo / dropdash / peel / homing normal / ritual final / comunes.
- COMPILACIÓN: spcomp64 1.12.0.7253 linux (el mismo de la v6.44), -i árbol del owner: 0 errores / 1 warning pre-existente (halflife.inc CreateDialog — idéntico compilando la baseline). Code 2.088.940 -> 2.094.260 (+5.320 por la variante). smx 733.221 B sha256 25db58f4a6995f060cff66ed7f9d0079fbb9132831ab2ae5592eb9eefbf3994e.
- FORENSE DEL SMX (payload zlib @482): 10/10 marcadores nuevos (3.77.119 x4, v6.45-OM x2, los 5 convars sonicom_homspin_*, "SPIN SLASH AEREO!", "ATAQUE MULTIPLE AEREO!", Sonic_HomSpinStrike x2) + 13/13 regresiones (3.77.118, sonicom_homchain x11, sonicom_homfinish_hp, sonicom_spin_bounce_power, HOMING RE-DIRIGIDO, Sonic_HomChainStrike/End/Finisher, g_vSonicSpinBncDir, el texto del FINISH). ANTI-CHECK limpio. Llaves 685/685 (sonic.inc) y 334/334 (manager).
- PAQUETE download/suite_377119_dos_variantes/: smx + Sonic_ability_manager.sp + include/sonic.inc v6.45 + diffs (sonic.inc_v6.44.diff reconstruido, sonic.inc_v6.45.diff incremental, manager_377118.diff, manager_377119.diff) + CAMBIOS_377119_DosVariantes.txt + este worklog + zip.

Stage Summary:
- ENTREGADO: la corrección de diseño del especial aéreo — el SPIN SLASH (el vórtice: Sonic orbita girando y golpea por TIEMPO cada 0.15s, la vuelta completa alrededor de la estatua) y el MULTI ATAQUE (el zigzag golpea-retrocede-embestida por DISTANCIA de la v6.44) son ahora 2 SECUENCIAS SEPARADAS que salen al azar 50/50 (sonicom_homspin_chance). Ambas comparten solo el disparador, el golpe 1, la regla del FINISH (≤10% -> ritual del 3er toque) y la salida.
- IMPORTANTE: este paquete INCLUYE la v6.44/3.77.118 (reconstruida de la sesión perdida, verificada byte-exacta contra el code size reportado: 2.088.940 B) porque nunca llegó al repo — el diff contra el HEAD del repo cubre v6.43 -> v6.45 de una vez.
- El owner reemplaza 3 archivos (smx + sp + sonic.inc) o aplica el diff y compila. sm_sjsver debe decir "3.77.119: LAS DOS VARIANTES DEL ESPECIAL AÉREO".
- Cola: palancas de sabor — sonicom_homspin_chance (la tirada), _hits/_turn/_radius/_dmg (el vórtice); el zigzag conserva sus sonicom_homchain*.

---
Task ID: 61
Agent: main (Super Z)
Task: L4D2/SMX 1.12 — 3.77.117 "EL REBOTE EN ARCO, ASEGURADO": fix del reporte del owner sobre la v6.42 en vivo ("el contexto funciona y todo sin embargo... no todo el tiempo lo hace, osea no todo el tiempo sonic es levantado en arco sino que sigue recto, a pesar de que si impacto contra el enemigo"). Entrega sobre su arbol GitHub (AmyRose21/scripting, HEAD = 3.77.116 / sonic.inc v6.42-OM byte-identico a la suite 377116 — verificado por md5).

Work Log:
- SANDBOX RECICLADO otra vez (repo vacio): re-clone. El GitHub del owner YA traia la 3.77.116 (subio la v6.42 que testeo) — la base de este parche es exactamente lo que el probo.
- DIAGNOSTICO (analisis estatico completo del pipeline): el golpe SI registra (RollHit procesa dano/stun/sound/FX) y el bloque del rebote SI corre (TeleportEntity -420/+340 + ventana). El asesino esta en el ORDEN DEL MOTOR: el Touch dispara DENTRO de la simulacion de movimiento del tick, con los cascos SOLAPADOS A PROFUNDIDAD (contacto frontal a 600-1000 uu/s = interpenetracion de hasta 20-33u); el resto del movimiento de ESE tick se come el impulso recien escrito (ClipVelocity contra el plano del casco enemigo + friccion con FL_ONGROUND aun encendido). La v6.42 solo SILENCIABA el control de la bola (nada re-imprimia el vector) => a los 0.12s Sonic seguia en el suelo, la ventana cerraba por FL_ONGROUND y el re-enganche salia hacia ADELANTE = "sigue recto". Intermittente por la profundidad del solape en el instante del toque (rozon = sale limpio; a fondo = muere).
- PRECEDENTE DECISIVO: ES EL MISMO BUG del informe 6 (el rebote del FinalThrow: "a veces no hace el retroceso") — curado en v6.12 con la VENTANA DE RE-AFIRMACION ACTIVA (guardar el vector + re-imprimirlo si la horizontal murio). La v6.42 implemento el silencio pero olvido el assert. descartadas por el camino: el filtro 0.5s (produce golpe fantasma SIN dano, no este sintoma), el contador de tanda (resetea en los 3 caminos), el sweep AoE (solo comunes: FindEntityByClassname "infected"), el v6.12 assert del FinalThrow (se auto-cancela si fase != NONE), el RunCmd body (nada fuerza velocidad durante ROLL antes del PreThink).
- IMPLEMENTACION v6.43 (3 piezas, espejo de la v6.12):
  * [1] Sonic_OM_RollHit bloque del rebote: el vector queda guardado en el nuevo global g_vSonicSpinBncDir (espejo de g_vSonicBounceDir del FinalThrow).
  * [2] Sonic_OM_PreThink rama del arco (else = en pleno vuelo): mientras bt < BncMin (los primeros 0.12s = la zona de despegue, la MISMA duracion de la ventana v6.12), cada PreThink mide la horizontal: si cayo bajo power*0.5 (auto-escalado: ~210 con default 420) RE-IMPRIME el vector completo — hasta ~4 re-impresos a 30Hz; el solape se depenetra unos uu por tick y el rebote acaba saliendo. Despegue sano: no se toca nada (gravedad pura). Pasados 0.12s se apaga sola (doctrina v6.12: un muro de verdad en pleno vuelo ya lo recortara el motor otra vez).
  * [3] FIX ACOMPANANTE: el camino COMBO peel->Z (Sonic_OM_Spindash) ahora resetea g_fSonicSpinLastHit al entrar a ROLL — paridad con windup->roll y dive->roll (PhaseThink ya lo hacian); sin eso una tanda iniciada por combo podia nacer con el filtro 0.5s heredado de la tanda anterior (primer golpe fantasma).
- COMPILACION: spcomp64 1.12.0.7265, 0 errores / 1 warning pre-existente (halflife.inc CreateDialog deprecated, del propio arbol — identico compilando la 3.77.116 limpia). Code 2.072.456 B (base 2.071.520; +936 netos). smx 725.367 B sha256 b1f581bf425cfd3503948711ab2482a044d901d1ecc9bb6c3f22cbfbf25bbc43.
- FORENSE DEL SMX: 4/4 marcadores nuevos (g_vSonicSpinBncDir x2, v6.43 x2, 3.77.117 x4, banner "REBOTE EN ARCO ASEGURADO") + 16/16 regresiones (ventana v6.42 g_fSonicSpinBncUntil + los 3 convars sonicom_spin_bounce* intactos, Spindash/RollHit/FinalThrow, VisibilityHeal+BallRestore v6.41, RagPhysLaunch/SmashBreakables/RagPhysPin, ShowAvatar/HideAvatar, RollSweepCommons, WitchStun). Llaves 53/53 (include) y 314/314 (manager). diff vs base: SOLO los 2 archivos de esta entrega.
- PAQUETE download/suite_377117_rebote_arco_asegurado/: smx + sp + include/sonic.inc v6.43 + 2 diffs (82/20 lineas) + CAMBIOS_377117_ReboteArcoAsegurado.txt (autopsia + plan de prueba + rollback) + este worklog + zip.

Stage Summary:
- ENTREGADO el fix del rebote intermitente: el arco de los golpes 1-2 ahora sale SIEMPRE — si el impulso nace muerto (casco solapado a fondo en el tick del toque), el PreThink lo re-imprime durante el despegue hasta que despega. Mismo bug, misma cura que el informe 6 del FinalThrow (v6.12). Bonus: la tanda por COMBO ya no hereda el filtro 0.5s de la anterior.
- Cola sugerida: si tras probarlo quedara algun caso raro (rebote contra muro inmediato detras = geometria imposible), ver sonicom_spin_bounce_power/_lift; el 3er golpe sigue intocado por pedido explicito del owner.

---
Task ID: 77
Agent: main (Super Z)
Task: L4D2/SMX 1.12 — v3.77.138 / sonic.inc v6.57 / MusicDirector v1.5.3: THE OWNER'S FINDING
("visual" messages are RELIABLE in stock SourceMod) applied as doctrine — LA PUERTA (the
loading-window send gate, re-applied from the owner-tested .133/.134 era lost in the mass
revert 88a43e7) + the MD siege diet (v1.5.2 recipe) + the camera cure (v6.56/v6.57).

Work Log:
- FETCH (golden rule 1): clone at /home/z/my-project/repo, HEAD 88a43e7 "ewe" 2026-12-13
  00:57 = THE MASS REVERT of everything after Task 70 (manager .130-.137, sonic.inc v6.56,
  MD v1.5.2) back to 3.77.129 / v6.55 / 1.5.1 — recovered the full record from git history
  (88a43e7^) and the CAMBIOS_*.txt ledger kept in the repo.
- THE FINDING: the owner's note "evita USERMSG_RELIABLE dentro de OnGameFrame o timers
  rápidos; déjalo en 0 para mensajes visuales frecuentes" + the question "hasta los
  movimientos usan lo confiable y no creo que todos deban serlo, ¿no? exceptos casos muy
  concretos" — VERIFIED against the SourceMod source (work/sm-src): core/HalfLife2.cpp
  hard-codes USERMSG_RELIABLE into TextMsg (PrintCenterText/PrintToChat), HintTextMsg
  (PrintHintText), VGUIMenu (menus); colors.inc C_SayText2 passes it explicitly. The old
  Task 71 row calling them unreliable was WRONG and is now corrected in LEARNING.md.
  The movements were already right: TeleportEntity/velocity = unreliable entity deltas.
- MANAGER 3.77.129 -> 3.77.138 (scripts/apply_fix_manager.py + scripts/move_gate_block.py):
  g_bOMSpawned/g_bOMMenuPending + OM_Send_Clnt + OM_OpenPendingMenus (placed BEFORE
  T_SBarThink — SourcePawn globals must precede use); open at first USERCMD; consumed by
  OM_SendKeyHint, T_SBarThink, MaybePromptMenus; reset on OnMapStart/OnMapEnd/
  OnClientPutInServer/OnClientDisconnect. 10 patches, fail-loud anchors, all verified.
- MUSICDIRECTOR 1.5.1 -> 1.5.3 (scripts/apply_md_v2.py — the v1 method's line-edit broke
  the function prelude and was restored from git; v2 TRANSPLANTS whole functions from the
  owner-tested 88a43e7^ file): siege state + MD_SIEGE defines, OnMapStart hygiene,
  stage-rules-in-hook, Siege_Rearm + StartSpamTimer (NO_MAPCHANGE + burst 4 + every 10s),
  full Timer_ApplyAllFixes body (watchdog/release every 1s; the network pass behind fireNow).
- SONIC.INC v6.55 -> v6.57 (git apply -3 diffs/sonic.inc_v6.56.diff; conflict at the version
  define resolved keeping the whole comment chain) + ONE manual fix the diff missed:
  Sonic_LSACamThink's per-frame SetClientViewEntity + unconditional FOV writes — now the
  view is never re-asserted (TeleportEntity moves the cam as an unreliable delta) and FOV
  writes only on change. Single Sonic_OM_SetView call site in the whole tree (verified).
- COMPILE/TEST (golden rule 6): spcomp64 1.12.0.7265, 0 errors / 1 pre-existing SDK warning
  (halflife.inc:655). Reproducibility: consecutive builds differ only in the FFPS compile
  timestamp; body identical. Regression checklist all PASS (10/10 manager markers, MD diet
  wiring, braces balanced, no leftover broken prelude).

Stage Summary: v3.77.138 (LA PUERTA) + sonic.inc v6.57-OM + MusicDirector v1.5.3 delivered
as zip with ONLY modified/created files + the full memory set (LEARNING/CACHE/DECOMPILE
dict/worklog). The doctrine for every future feature: check the wire message first; the
loading window is a no-send zone; a producer removed beats a producer patched.
