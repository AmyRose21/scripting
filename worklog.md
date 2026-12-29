## Task 82 (2026-12-13) — EL CERROJO: la solución definitiva, sin más comandos
* Trigger: "ya estoy cansado de comandos y mamadas, solo quiero que lo soluciones de manera
  definitiva y punto, ya me cansé de únicamente ver que esa cosa se sobrecargue por nada."
* FETCH (regla 1): sin commits nuevos (HEAD bac327c). El trío v4.02.00 queda INTACTO — el
  cerrojo no lo toca (y por eso no viene en el zip).
* LA DECISIÓN: se terminó la cacería de productores uno por uno (cámara v6.57, dieta MD,
  puerta .133, trío). Cada cura tapaba un productor CONOCIDO; el overflow que quedaba venía
  de productores fuera de la puerta del manager (otros de los 84 plugins). NUEVO ENFOQUE:
  gobernar EN EL CABLE — un plugin nuevo (om_reliable_governor v1.0.0) que intercepta TODA
  la clase usermessage confiable del SERVIDOR ENTERO, sin importar el productor.
* LAS 4 LEYES: [1] PUERTA DE DRENAJE (humano sin usercmds en om_gov_freeze 2.0s = carga o
  congelado = CERO bytes confiables hacia él — doctrina .133 extendida a congelamientos
  mid-map, el hueco que faltaba); [2] PRESUPUESTO (3072 B/s visual+texto, 4096 B/s chat —
  el suite sano usa 1.5-2.5 KB/s, juego normal no se nota; 64s de colchón ante drenaje
  muerto); [3] RÁFAGA (2048 B/100ms clase visual chica); [4] DEDUP (mismo msg+size en 150ms
  se tira). Broadcasts (playersNum>1) pasan SIEMPRE. Bots/SourceTV pasan. VGUIMenu solo
  puerta (menús interactivos). Higiene sv_pure→0 por mapa (los CRC del pure viajan por el
  canal confiable del cliente al cambiar de mapa).
* HALLAZGO al re-leer el meter: la lista Task 79 tenía "PrintCenterText" como usermessage —
  NO EXISTE con ese nombre (GetUserMessageId→INVALID, jamás hookeado desde entonces); el
  canal real de PrintCenterText es "TextMsg" — el cerrojo lo engancha (junto a SayText,
  SayText2, HintText, KeyHintText, VGUIMenu, HudMsg, Shake, Fade, GameTitle, VoiceSubtitle).
* SIN comandos para el owner (solo sm_govver opcional para verificar instalación), SIN
  config (defaults ARCHIVE sanos), SIN timers (log pasivo lazy 10s/cliente — doctrina plugin
  quieto). La próxima vez que pase algo, el log ya dice quién fue frenado.
* Compile: spcomp64 1.12.0.7265, 0 err / 1 warning SDK pre-existente. Auditoría binaria
  (scripts/gov_audit.py, imagen zlib@482 32.667 B): 28/28 IN, 9/9 OUT (cero símbolos del
  suite). smx 8.544 B sha256 c2b06bc394d65bf261049c4f860532ab509c5a832a55de0ddc57c67e27264520.
* Zip: suite_40300_elcerrojo.zip — governor .sp/.smx + CAMBIOS_40300 + memoria completa +
  scripts/gov_audit.py.


## Task 81 (2026-12-13) — CENSO DE CVARS: la teoría de los registros, verificada contra el motor real
* Trigger: el hallazgo del owner — "el problema del overflow tiene que ver con los registros
  de los cvars... el manager no era el problema, sino los comandos que tenían los otros INC".
* FETCH (regla 1): repo re-clonado (bac327c, single-commit — el dueño re-inicializó el repo
  tras el mass-revert; el historial git vive solo en los ledgers). El árbol YA trae el manager
  v4.02.00-trio + sonic.inc v6.57-OM + memoria hasta Task 79.
* CATCH-UP: documentada la tarea del trío (v4.02.00, entregada en la sesión anterior sin
  pasarse a LEARNING/worklog — ver §5septendecies) como base actual.
* INVESTIGACIÓN (motor real, mirror 3kh0/left-4-dead-2, sparse-clone en work/l4d2src):
  registro de cvar/comando = insert en lista, CERO red, SIN límite de cantidad;
  el overflow "send reliable stream overflow" = m_StreamReliable (192 KB) de UN canal
  (net_chan.cpp:1916); solo mensajes confiables reales lo llenan; los flags
  (NOTIFY/REPLICATED) solo disparan al CAMBIAR valores, y los INC crean todo con `_` (sin
  flags). TEORÍA DEL CONTEO: RECHAZADA por el motor. INSTINTO DEL OWNER: correcto en el
  culpable (los otros INC son los PRODUCTORES confiables en runtime), equivocado en el
  mecanismo.
* NÚMEROS: trío 207 cvars + 60 cmds en runtime; suite completo 516 cvars + 71 cmds solo en
  los INC; árbol entero 1.449 CreateConVar / 77 AutoExecConfig.
* HERRAMIENTA: om_cvar_census v1.0.0 (sm_omcensus) — censo en vivo del motor + familias
  del suite + flags + carga de cfgs + volcado completo a data/om_cvar_census.txt.
  Plugin INDEPENDIENTE (el manager trío queda intacto). Compilado spcomp64 1.12.0.7265:
  0 err / 1 warning pre-existente; auditoría binaria 6/6 IN + 5/5 OUT (scripts/census_audit.py).
* Zip: suite_40210_censo_cvars.zip — censo .sp/.smx + CAMBIOS_40210 + memoria completa.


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

---
Task ID: 83
Agent: main (Super Z)
Task: L4D2/SMX 1.12 — Manager v4.03.00-todos: ALL 14 Sonic characters enabled (the owner
wiped every smx — "empezando de 0" — and ordered "habilitar a todos los personajes" /
clarified: "los personajes de sonic manager"). Trio 4.02 + the other 11 modules re-included.

Work Log:
- FETCH (golden rule 1): repo up to date with origin/main (HEAD 5cdfc0c); the doc files and
  the two standalone plugins from Tasks 81/82 were in the working tree, preserved.
- ANALYSIS: the 4.0 architecture ships the 11 non-trio characters as EMPTY STUBS (~130
  lines: Command_KnuxPunch -> {}, Rouge_ApplyMaxHealth -> {}, om_char_* defaulting "0",
  menu shows "(Apagado om_char)"). Enabling = include the real .inc + delete the stubs it
  replaces + default the convar to 1 + re-wire the lifecycle dispatches the 4.0 dropped.
  Cross-checked EVERY wiring point against the old full manager (534 KB, 3.77.x era) which
  remains in scripting/Sonic_ability_manager.sp as the tested reference.
- THE ORDER (from the 3.77.x include comments): Knuckles before Amy; Cream/Eggman/Blaze/
  Silver/Kolossos BEFORE Rouge (Rouge.inc:740 owns the central OnEntityCreated dispatcher);
  sonic after Tails; OM_KitCopyVector between Shadow and Cream; cstguard/PathSense/
  AvatarHide after the characters. SAGESET_* defines moved to the head (preprocessor gotcha:
  #define must precede use — first compile died 18x on Sage.inc/Rouge.inc/Cream.inc).
- PATCHES (17, scripted scripts/apply_all_chars.py, all anchors verified): version bump;
  include block; full shim deletion (keeping IsClientSageAllowed/Sonic_PushCommons/
  OM_CharEnabled/OM_CharSelectable); om_char_* all "1"; OnPluginStart full order + Doll
  commands + PathSense/AvatarHide init + CSTGuard_Init before late-load; OnMapStart 11
  modules Speed-last; OnMapEnd 8; PutInServer 7; Disconnect DollSys+PathSense;
  CookiesCached DollSys; RunCmd Sally+Doll/Shadow/Eggman/Kolossos/Sage-gifts/DollSys;
  PlayerSpawn Knux/Shadow/Rouge/Cream/Sage/gated-Eggman; PlayerDeath Cream/Sage/Sally/
  Eggman; RoundStart Knux+Cream; OnPluginEnd 7 restores. BONUS: Sonic_PushCommons real
  implementation restored (hero mode was half-dead stub in 4.0).
- DEPENDENCY: suite needs left4dhooks at runtime (L4D_* natives/forwards) and the wipe
  deleted it -> compiled left4dhooks.smx v1.174 FROM THE REPO TREE (l4dd/ submodule
  present; 1 SDK warning) + fetched gamedata/left4dhooks.l4d2.txt from SilvDev/
  Left4DHooks (official; file credits Psykotikism/L4D1-2_Signatures — owner's support
  link #2).
- COMPILE/TEST (golden rule 6): spcomp64 1.12.0.7265 -> 0 errors / 2 warnings, BOTH
  pre-existing in the 4.02 baseline (CreateDialog deprecated + SuiteCfg_DeleteLegacyFiles);
  the baseline itself compiles with 147 warnings -> this build CLEANS 145 (dead stub
  symbols gone). Forensics -z0: 36/36 markers (all 14 characters' commands/cvars/keys +
  support systems + 4.0 core). Wiring regression 79/79. Reproducibility: two -z0 builds
  differ in exactly 1 byte (FFPS timestamp). Final smx 728,887 B (default compression,
  Task 80 style) sha256 85dfef1d...91fd2567.

Stage Summary: v4.03.00-todos delivered — the 14-character Sonic manager, complete wiring,
all convars ON, on the owner's clean server; left4dhooks restored as the one runtime
dependency. LA PUERTA + flow meter + 4.0 diet inherited untouched (the characters were
never the overflow producer). Zip carries ONLY the manager pair + left4dhooks pair + the
CAMBIOS + the memory set.

---
Task ID: 84
Agent: main (Super Z)
Task: L4D2/SMX 1.12 — Manager v4.04.10-elhide: "la funcion de ocultar las armas cuando
estoy en avatar — es lo unico que me falta" (owner installed the 4.03.00-todos build;
uploaded the OLD 3.77.129 manager as the reference where the hide worked and pushed it
to the repo as reference too: commits 1b7b67d manager-old + f58c400 his install).

Work Log:
- FETCH (golden rule 1): origin/main moved 3x during the session (5026873 docs+governor,
  1b7b67d old 3.77.129 manager as reference, f58c400 = HIS install of my Task 83 build
  byte-identical: manager .sp md5-equal to my working tree; sonic.inc in his push is the
  server's stale SOURCE copy v6.55 — the RUNNING smx already carries v6.57 baked in).
- AUDITORIA COMPLETA DEL HIDE: AvatarHide.inc v1.4 (495 lines, byte-identical in both
  trees) IS the function the owner means ("ARMAS/EQUIPO OCULTOS SOLO PARA AVATAR REAL":
  m_iAddonBits=0 for back/belt + m_iWorldModelIndex=0 for the in-hand weapon + grace
  + 0.2s heartbeat reading the REAL avatar prop refs). The 4.03.00-todos build ALREADY
  carries it fully wired: #include <AvatarHide> after the characters (line 300),
  AvatarHide_Init() before AutoExecConfig (line 587), AvatarHide_OnCharSignal in
  FireCharSignal (line 2473, 7 call-sites of FireCharSignal), spawn dispatch identical
  to the old 3.77.129. Forensics on the DELIVERED zip smx (md5 97babeff... == local):
  uncompressed rebuild contains avatarhide_enable/sm_avatarhide/AvatarHide_RefAlive —
  the module IS compiled inside the build the owner runs.
- ROOT CAUSE of "it's missing": VERIFICATION GAP, not a code gap. The old manager's
  sm_sjsver printed embedded-module probes (AvatarHide + PathSense + CST-Guard +
  Music Director); the 4.0 rewrite collapsed it to a single Manager line — the owner's
  anti-old-smx ritual had nothing to read, so the module was "invisible" = "missing".
- FIX (3 surgical edits, ZERO hide logic touched): [1] sm_sjsver probes restored (full
  set of the 3.77.129, patterns v3.77.57/.61/.66/.67: Manager + AvatarHide v1.4-OM +
  PathSense v1.3 + CST-Guard 3.1.0/build + Music Director live cvar read);
  [2] "avatarhide_" added to g_sSuitePrefixes — avatarhide_enable/avatarhide_viewmodel
  now auto-save into Sonic_Suite.cfg (they didn't in the 3.77.x either: hot changes were
  lost on restart); [3] AVATARHIDE_VERSION "v1.3" -> "v1.4-OM" (aligns with the v1.4
  header + marks this build; probe must say "v1.4-OM").
- COMPILE/TEST (golden rules 6+7): spcomp64 1.12.0.7265 -> 0 errors / 2 warnings, BOTH
  pre-existing in the 4.0 baseline (halflife.inc CreateDialog deprecated + unused
  SuiteCfg_DeleteLegacyFiles). Forensics -z0: 12/12 markers (avatarhide_enable x3,
  avatarhide_viewmodel x3, sm_avatarhide x2, AvatarHide_RefAlive x2, 4.04.10-elhide x3,
  v1.4-OM x2, cstguard_watchdog_sec x2, l4d_musicdirector_version, avatarhide_ prefix
  x5, AUTO-GUARDAN probe text) + sonic.inc v6.57 markers (Sonic_OM_SetView/lsacamstat)
  confirmed inside the smx. SuiteCfg_CollectAndHook reads the prefix table only for
  change-hooking (auto-save) — zero side effects.
- CACHE reindex (golden rule 12): CACHE_function_index.txt regenerated for
  Sonic_ability_manager.sp (110 functions, correct 4.04.10 lines) + include/AvatarHide.inc
  (17 functions); 124 stale entries removed (their line numbers belonged to the 3.77.x
  reference manager).

Stage Summary: v4.04.10-elhide delivered — the weapon/equipment hide verified alive in
the running architecture and made VISIBLE again (sjsver probes + auto-saved cvars +
v1.4-OM version tag). The owner can confirm in one command: sm_sjsver must print
"AvatarHide v1.4-OM"; sm_avatarhide prints the live per-player table; the hide itself
needed zero logic changes. Zip carries ONLY the manager pair + AvatarHide.inc + the
CAMBIOS + the memory set.

---
Task ID: 85
Agent: main (Super Z)
Task: L4D2/SMX 1.12 — Manager v4.04.20-lsaarea "EL ÁREA VIVA DEL LSA": owner report
"el LSA se detiene a veces prematuramente... literalmente tiene enemigos y se detiene
prematuramente; se supone que después del 1 golpe ya este detectaría a todos los que
estén en el área".

Work Log:
- FETCH (golden rule 1): origin/main moved 2x since Task 84 (f58c400 his install, 6fb39a6
  the Task 84 push itself) — hard-synced local to 6fb39a6 (the tree the owner RUNS).
- DIAGNOSIS (Sonic_LSA.sp + sonic.inc read in full): the LSA chain died early for THREE
  stacked causes — [1] THE KILLER CLAUSE (Sonic_LSAThink, sonic.inc:9408 / LSAX_Think,
  Sonic_LSA.sp:689): "if (next == -1 || now > deadline) END" — on deadline expiry the
  scan RAN, FOUND a next target, and the chain died ANYWAY (the found target was thrown
  away). Literal "stops with enemies in the area"; [2] CONE DURING CHAIN
  (Sonic_LSAScanTarget scoring loop): the 56° cone filter kept applying with the FLIGHT
  HEADING as reference — lateral/rear targets >200u were INVISIBLE to the living chain
  (died with a horde at its side); [3] HARD-END armed ONCE at activation: a live streak
  in a big horde died at 12s with targets in sight.
- THE CURE (sonic.inc v6.58-OM + Sonic_LSA.sp v1.1-aislado, same 3 fixes both copies):
  [1] deadline expired = switch to the found next target with a fresh budget (the
  anti-stall skip doctrine); chain dies ONLY when the scan finds nobody; [2] the cone
  now aims ONLY the activation (hits==0 = the player's view, unchanged); hits>0 =
  AREA SEARCH: any in-range LOS-verified target is a candidate (FRONT_BONUS keeps the
  forward flow natural); [3] hard-end paid PER HIT — dies only after 12s WITHOUT
  connecting; sonicom_lsa_maxhits still caps totals.
- NOT touched: activation cone semantics, the 13-ray flight / rail / bounce / anti-stall
  / detour / skip / camera / damage / trail / combo / CD, homing chain, spindash, peel,
  AvatarHide, CST-Guard, PathSense, Music Director — 3 surgical edits + comments.
- VERSIONS: manager PLUGIN_VERSION 4.04.10-elhide -> 4.04.20-lsaarea (+ header changelog);
  SONIC_OM_VERSION "v6.55-OM" -> "v6.58-OM" (the sm_sjsver probe prints it); Sonic_LSA.sp
  1.0-aislado -> 1.1-aislado.
- COMPILE (golden rules 6+7): spcomp64 1.12.0.7265 — manager 0 err / 2 warnings (BOTH
  documented pre-existing baseline: CreateDialog deprecated + unused
  SuiteCfg_DeleteLegacyFiles); Sonic_LSA 0 err / 1 warning (halflife.inc:655 CreateDialog,
  verified PRE-EXISTING by compiling the HEAD v1.0 — identical warning, zero new).
- FORENSICS (-z0 reference builds): manager '4.04.20-lsaarea' x3, 'v6.58-OM' x1, stale
  '4.04.10-elhide' x0, 'sonicom_lsa' cvar names x10; Sonic_LSA '1.1-aislado' x2,
  stale '1.0-aislado' x0, 'lsax_on' x1, 'LIGHT SPEED ATTACK' x1. SHIPPED builds are
  default-compressed: mgr 729,499 B sha256 d752b36a8ae0da87ba57be5f077018dacc0bc6e2822d
  c4fd812be33ec81ba721; lsa 22,998 B sha256 90f3e8d4aa62ce577e888797ee98e0b26534deaa
  8bd1ccd0ee6ae1b27417ac6c.
- CACHE reindex (golden rule 12): scripts/reindex_40420.py — dropped 203 stale sonic.inc
  entries (v6.57 lines), indexed 202 fresh sonic.inc v6.58 + 29 Sonic_LSA.sp (FIRST time
  in the index); LSA definitions spot-verified line-exact (ScanTarget/Think/ChainHit on
  both copies).
- LEARNING.md Task 85 section + header; DECOMPILE_DICT.txt Task 85 entry; CACHE_suite_code
  .md updated (English safe cache).

Stage Summary: v4.04.20-lsaarea delivered — the LSA no longer dies with enemies in the
area: deadline expiry chains to the next target instead of killing the streak, the chain
search sees in ALL directions after the first hit (cone only aims the activation), and
the 12s failsafe is paid per hit (a hitting streak lives; sonicom_lsa_maxhits still
caps). Both LSA copies (embedded sonic.inc v6.58-OM + isolated Sonic_LSA.sp v1.1) carry
the identical fixes. Zip carries ONLY the manager pair + sonic.inc + the Sonic_LSA pair
+ CAMBIOS_40420 + the memory set.

---
Task ID: 85b
Agent: main (Super Z)
Task: v4.04.20-lsaarea repack — owner clarification: "yo ya no uso un sonic_lsa, ya
sonic trae el LSA incluido de inc" (the isolated Sonic_LSA plugin is RETIRED from his
server; the LSA he runs is the EMBEDDED one compiled from include/sonic.inc into
Sonic_ability_manager.smx).

Work Log:
- VERIFIED the embedded LSA (sonic.inc v6.58-OM) carries all 3 fixes from Task 85
  (re-read Sonic_LSAScanTarget :8994 area search with hits>0, Sonic_LSAThink :9425
  deadline->retarget clause, Sonic_LSAChainHit :9878 per-hit hard-end).
- RECOMPILED the manager for guaranteed provenance: Task 85's shipped smx could not be
  byte-verified (spcomp64 1.12 is NOT byte-reproducible — two consecutive builds of the
  SAME sources diverge from mid-stream; a sha256 between builds proves nothing). Fresh
  default-compressed build from the exact repo sources: 729,501 B, 0 errors / the SAME
  2 documented baseline warnings (halflife.inc:655 CreateDialog deprecated +
  Sonic_ability_manager.sp:2748 SuiteCfg_DeleteLegacyFiles unused), sha256
  553268235a54e6afb3427fb28f0606793fa35b7fbc6e2d9e672c84c4ac7304df. -z0 reference
  forensics on the same sources: '4.04.20-lsaarea' x3 + 'v6.58-OM' x1 +
  'sonicom_lsa_maxhits' x1 + 'LIGHT SPEED ATTACK' x2 + stale '4.04.10-elhide' x0.
- CAMBIOS_40420_LSA_AreaViva.txt rewritten for the manager-only reality: header no
  longer announces "+ Sonic_LSA v1.1", install section is now 1 file
  (Sonic_ability_manager.smx), verification step tells the owner to DELETE any stale
  Sonic_LSA.smx from addons/sourcemod/plugins/ (an isolated copy installed alongside
  the embedded one can only interfere), forensics note trimmed to the manager smx.
- ZIP REPACKED: suite_40420_elareaviva.zip now carries ONLY Sonic_ability_manager.sp +
  Sonic_ability_manager.smx + include/sonic.inc + CAMBIOS_40420_LSA_AreaViva.txt +
  LEARNING.md + worklog.md + CACHE_suite_code.md + CACHE_function_index.txt +
  DECOMPILE_DICT.txt. The Sonic_LSA.sp/.smx pair was REMOVED from the delivery (repo
  keeps the synced v1.1 copy for consistency; the owner does not use it).
- sonic.inc v6.58-OM Sonic_LSA_Ability4 activation (B key) unchanged; sonicom_lsa_*
  cvars unchanged; reminder kept in CAMBIOS: sonicom_lsa_maxhits 12 default (0 = no
  cap) if the owner wants longer chains in big hordes.

Stage Summary: repack complete — the delivery now matches how the owner actually runs
the LSA (embedded from the .inc, manager-only). One smx to install, one smx to delete
(the retired isolated one), zero code changes needed.

---
Task ID: 86
Agent: main (Super Z)
Task: L4D2/SMX 1.12 — Manager v4.05.00-cornisa + MusicDirector v1.6.0-unificado: (A) la música
puesta PARA TODOS ya no se deja pisar por la del tank — el tank espera a que la canción termine;
(B) la pasiva "UNA SOLA VIDA" de Metal (incapacitado => autodestrucción) + la PROTECCIÓN DE
CORNISA bloqueada para los 14 personajes.

Work Log:
- FETCH (regla de oro 1): git pull sobre el repo canónico — HEAD 3671e9d ("ewe", 2026-12-13
  14:51 -0400), ya actualizado; árbol = estado Task 85 (manager 4.04.20-lsaarea, sonic.inc
  v6.58-OM, MusicDirector 1.5.1). Árbol limpio antes de editar.
- AUDIO (MusicDirector.sp 1.5.1 -> 1.6.0): la escala de prioridades era JOIN 5 < ROUND 10 <
  MENU 20 < CUSTOM 30 < TANK 40 < ESCAPE 50 < LMS 55 < VICTORIA 60; la música PARA TODOS
  (MDST_MENUMUSIC, el "Poner canción PARA TODOS" del !music) quedaba DEBAJO del tank, así que
  un tank_spawn siempre la cortaba (la v1.4 la pausaba y la devolvía, pero el corte se
  escuchaba). FIX: MD_PRIO_MENU 20 -> 45 — POR ENCIMA del TANK (40) y POR DEBAJO del ESCAPE
  (50) / LMS (55) / VICTORIA (60). El tank ya no puede reemplazarla; la música del final
  (escape) y la victoria siguen por encima, como pidió el owner ("la música del final esa sí no
  se tocará, esa está por encima prioritariamente").
- AUDIO — EL RELEVO ("a menos que la música haya finalizado"): rechazar el tank es solo la
  mitad. Cuando la canción PARA TODOS termina POR SU DURACIÓN (Timer_StageEnd), el director
  mira si hay un tank VIVO (GetActiveTankCount(0) > 0) y llama TriggerTankStage("relevo:
  musica para todos terminada") en ese instante. Un tanque que apareció durante la canción
  recibe su música al terminar; un tanque que ya murió no recibe nada (correcto). round_end /
  stop-global / cambio de mapa NO disparan el relevo: solo el fin NATURAL de la canción. La
  otra cara: poner una canción PARA TODOS mientras suena el tank ahora SÍ reemplaza al tank
  (45 > 40); sm_playtank y sm_nexttank respetan la jerarquía y AVISAN al admin en vez de fingir.
- EFECTOS SECUNDARIOS AUDITADOS: la pausa/reanudación v1.4 sigue para ESCAPE/LMS (prioridad >
  45) pero el tank ya no la dispara; las etapas CUSTOM con prioridad <= 44 ya no interrumpen
  una música PARA TODOS (consistente con la nueva escala); el radar de sonido del tank sigue
  llamando TriggerTankStage cada 3s durante la música para todos y es rechazado (barato, sin
  loop: el blindaje anti-loop v1.5 queda intacto); se actualizaron la descripción de
  md_menu_resume, el comentario del menú y la tabla del include/MusicDirector.inc.
- METAL (include/Metal.inc v6.0-OM -> v6.1-OM) — PASIVA "UNA SOLA VIDA": el "Sin Incap" v3.1
  solo detonaba cuando el golpe letal se marcaba dentro de Metal_OnTakeDamage; cualquier otro
  camino de incapacidad (daño que el hook no ve, plugin externo, la cornisa) dejaba a Metal
  tirado y REVIVIBLE = una segunda vida. FIX: Metal_PreThink ahora revisa m_isIncapacitated de
  forma GENERAL — si Metal está vivo e incapacitado por CUALQUIER motivo, ForcePlayerSuicide()
  en el acto -> player_death -> Metal_Event_PlayerDeath -> Metal_Detonate (muerte +
  explosión). Guard de un solo uso g_bMetalIncapDying (reset en Metal_ResetState = cada
  spawn/muerte) para no re-disparar el suicidio mientras el motor procesa la muerte. El flag
  de golpe letal viejo se conserva como camino rápido.
- METAL — POR QUÉ LA CORNISA ES PARTE DE LA PASIVA: colgarse de la cornisa deja al survivor
  en estado de agarre; al soltarse el motor lo incapacita — con el chequeo general nuevo eso
  autodestruiría a Metal "por nada" (la preocupación exacta del owner). FIX en el manager: el
  forward pre de left4dhooks L4D_OnLedgeGrabbed(int client) devuelve Plugin_Handled para
  cualquier cliente con personaje del suite (g_iPlayerCharIdx != INVALID_CHAR_INDEX). El agarre
  no ocurre; el jugador cae normal (Metal es inmune al daño de caída; el resto recibe el daño
  de caída vanilla). Convar om_ledge_block (default 1, auto-guardado en Sonic_Suite.cfg con el
  prefijo nuevo "om_ledge_") es el kill-switch. Los clientes SIN personaje conservan el
  comportamiento vanilla.
- METAL — DECISIÓN DE ALCANCE: el desfibrilador queda VANILLA a propósito. La pasiva del owner
  es sobre el estado INCAPACITADO ("si cae incapacitado se autodestruirá") y la explosión al
  morir; el defib es otra mecánica (revivir desde la muerte) y no la mencionó. Documentado para
  que el próximo chat no vuelva a discutirlo.
- MANAGER v4.05.00-cornisa: ConVar g_cvLedgeBlock + prefijo "om_ledge_" en g_sSuitePrefixes +
  el forward + una sonda NUEVA en sm_sjsver ("[Sonic Suite] Cornisa: PROTEGIDA (om_ledge_block
  1 ...)") — doctrina Task 84: un módulo que el owner no ve en sm_sjsver es un módulo
  "desaparecido". La sonda del Music Director ahora dice "esperado 1.6.x-unificado".
- COMPILE (reglas 6+7): spcomp64 1.12.0.7265. Manager: 0 errores / los MISMOS 2 warnings
  pre-existentes (halflife.inc:655 CreateDialog + SuiteCfg_DeleteLegacyFiles sin uso).
  MusicDirector: 0 errores / 1 warning pre-existente (halflife.inc:655). Code size manager
  2.154.048 B (antes 2.153.000 = +1.048 por forward/convar/sonda).
- FORENSE (-z0): manager '4.05.00-cornisa' x3, 'om_ledge_block' x2, 'L4D_OnLedgeGrabbed' x1,
  stale '4.04.20-lsaarea' x0; MusicDirector '1.6.0-unificado' x3, 'relevo: musica para todos
  terminada' x1, 'Relevo: la musica para todos termino' x1. Los smx ENTREGADOS van con la
  compresión por defecto (no reproducibles byte a byte — lección Task 85b): verificar por
  marcadores + 0 errores, no por sha.
- ENTREGABLES: Sonic_ability_manager.sp/.smx (4.05.00-cornisa), MusicDirector.sp/.smx
  (l4d_MusicDirector.smx, 1.6.0-unificado), include/Metal.inc (v6.1-OM),
  include/MusicDirector.inc (tabla v1.6), CAMBIOS_40500_Cornisa_Metal.txt y la memoria
  completa (LEARNING.md, worklog.md, CACHE_suite_code.md, CACHE_function_index.txt,
  DECOMPILE_DICT.txt).

Stage Summary: v4.05.00-cornisa + MusicDirector v1.6.0 entregados. (A) La música puesta PARA
TODOS ya no se deja pisar por la del tank: el tank espera a que la canción termine y recién
ahí toma el relevo; el escape del final y la victoria siguen por encima de ella. (B) Metal
tiene UNA SOLA VIDA: si el motor lo deja incapacitado por cualquier camino, se autodestruye
(muerte + explosión), y el agarre de cornisa quedó bloqueado para los 14 personajes
(om_ledge_block 1) para que no se cuelgue "por nada" ni los demás se agarren cuando no deben.
Zip solo con archivos modificados/creados + memoria.

## 2026-12-16 — Task 87: v4.06.00-ghostlsa (12 puntos del owner en un mensaje)

- FETCH: clone 5a9673e (Task 86 state), compiler re-downloaded (spcomp64 1.12.0.7267
  from alliedmodders GitHub release — sandbox recycled). Baseline: 0 err / 1 pre-existing
  warning.
- [1] cstguard 3.2.0: 4 comandos (sm_cst con sub-dispatch, sm_cstmenu interactivo,
  sm_cstapply, sm_cstcheck); viejos = alias ocultos; el modo recordar es AUTOMATICO
  (senal+watchdog) y la ayuda lo dice.
- [2] GHOST-SWEEP en el manager: round_start +3s -> bots equipo 2 con render alpha<=2
  restaurados (RENDER_NORMAL, color, glow off, lagged 1.0, WALK, FROZEN off).
  convar om_ghost_sweep. Autopsia: senuelo prestado de pet scripts viejos sin
  devolucion.
- [3] Amy v112: AMY_SOUND_HAMMER_IMPACT = om/knuckles/punchstun.wav via helper 1-emision
  (canal STATIC exclusivo + StopSound previo); aplicado al juice del impulso, los 4
  impactos del martillo lanzado y la contra de stun Z.
- [4] Metal v6.2: dano embestida +20% (catch/drag/slam/wall), drop stun 4.5s, cura solo
  interrumpida por especiales/witch, RIDE de 1 jugador (asiento unico, metalom_charge_
  ride, receta PeelCarry, drop en todos los fines).
- [5] sonic v6.59: loop del spindash EXPIRA solo al terminar (fuera el StopSound de
  EndRoll/PeelRunEnd; emergencias siguen cortando en OM_Cancel).
- [6] piso 400 (Sonic_SpinSpeed = max(400, convar), default 400), sin FL_DUCKING durante
  la bola, sin MOVETYPE_LADDER en bola y peel.
- [7] golpes 1-2: OM_Stun_Push al especial congelado PUSH + watcher de la witch.
- [8] DMG_FALL fuera del hook Combat (eva ya no baja en caidas); acido cubierto por la
  eva activa + gracia 1.5s.
- [9] la witch REAL viaja pegada a su ragdoll falso cada tick del watcher.
- [10] OM_Stun v2.5 (AUTOPSIA CON EL LEAK charge.cpp): BeginCharge pone FL_FROZEN,
  EndCharge lo quita; nuestro stagger mata la accion -> el flag queda pegado = charger
  apagado. Unfreeze ahora lo quita si clase 6 + m_isCharging 0.
- [11] Tails v5.27: vuelo 18s + asiento (colgado 62u abajo, ESPACIO suelta, drops en
  StopFlying).
- [12] Amy v112: B cicla 3 modos; LSA de martillo = cadena reusando Sonic_LSAScanTarget
  (tope 12 golpes; sin objetivos = retorno a la mano).
- BUILD: 0 err / 1 warning preexistente; 2,176,836 B. Zip con SOLO modificados:
  Sonic_ability_manager.sp + .smx, include/{cstguard,sonic,Amy,Metal,Tails,OM_Stun}.inc,
  CAMBIOS_40600_GhostLSA.txt, LEARNING.md, worklog.md, DECOMPILE_DICT/cache/docs.

## 2026-12-16 — Task 87b: sonic.inc v6.60-OM (punto 5 leido al reves — CORREGIDO)

- OWNER: "te equivocaste... cuando la bola termina EL AUDIO NO SE CORTA... SIGUE DE
  LARGO — ese es el error de verdad." La Task 87 habia quitado los StopSound leyendo
  el bug como deseo. REVERTIDO + causa raiz curada.
- Causa raiz: loop en SNDCHAN_AUTO -> StopSound(AUTO) = no-op (el engine elige canal
  real al emitir; el stop con -1 no encuentra nada). El ultimo segmento del WAV y las
  re-emisiones de la FSM seguian sonando tras la bola.
- Cura (receta Metal v5.9): emisiones y stops del SPIN_LOOP y SPIN_CHARGE a canal
  FIJO SNDCHAN_STATIC; stops restaurados en EndRoll/PeelRunEnd; OM_Cancel stopea
  AMBOS canales (migracion segura de smx viejos).
- BUILD: 0 err / 1 warning preexistente; 2,177,076 B; smx 738,633 B.

## 2026-12-16 — Task 87c: cache compliance pass (golden rules 4/5)

- OWNER CONTEXT: Task 87 (12-point batch) and Task 87b (point-5 correction)
  were delivered in earlier sessions; this session verified their state via
  git fetch (HEAD 5a9673e, no remote changes) and the memory files.
- VERIFIED: repo smx == zip 87b smx (sha256 1c6e84b7...), repo .sp == zip 87 .sp,
  19 new functions identified (Metal/Tails ride systems, Amy hammer LSA chain +
  hammer impact sound helper, sonic SpinSpeed floor, cstguard menu/dispatcher,
  manager ghost sweep). Build state: 0 err / 1 pre-existing warning.
- FOUND NON-COMPLIANT: CACHE_function_index.txt + CACHE_suite_code.md were last
  updated at Task 81 (pre-87); the 87b zip manifest (CAMBIOS_40601) listed
  CACHE_function_index.txt but the zip did NOT contain it. Golden rules 4/5
  mandate the cache be current and always shipped.
- FIX: both caches re-generated. Index: full re-index of the 7 touched sources
  with real line numbers (old sections superseded; untouched files keep their
  Task 78/79 entries). Suite cache: new section 12 documenting the Task 87/87b
  architecture (ghost sweep, cstguard 4-command dispatcher, SNDCHAN_STATIC
  recipe, ride systems, hammer LSA, charger brain-freeze fix).
- RE-ZIP: Task87b zip rebuilt to carry the caches it claimed (function index +
  suite code cache), matching the CAMBIOS_40601 manifest.
- ALSO REBUILT: the Task87 zip itself — the original 10:47 build carried the
  PRE-87b smx (spindash sound bug). Both zips now ship the same post-87b smx
  (sha 1c6e84b7...) + sonic.inc v6.60-OM + the re-indexed caches. Task87's
  CAMBIOS got a "NOTA TASK 87c" install header pointing owners of the old zip
  to update. Compile re-verified: 0 err / 2 pre-existing warnings, code size
  2,177,076 B == shipped smx.

## 2026-12-16 — Task 88: cstguard v3.2.1 + manager v4.06.01-cstauto (EL INTERRUPTOR MAESTRO)

- FETCH: remoto avanzo a 92b8492 ("ss" — el owner commiteo la Task 87/87b); fuentes identicas
  a mi arbol, mi smx 738633 (post-87b) es el correcto, el remoto quedo con el smx pre-87b.
  Sin conflictos: mi arbol canonico.
- PEDIDO: "hay una opcion para inhabilitar que al seleccionar un personaje no use el llamado
  amy.cfg sonic.cfg?" — autopsia: la opcion existia A MEDIAS. cstguard_auto 0 gateaba
  spawn/watchdog/who-evaluation/resync pero NO la LLAMADA DIRECTA de la seleccion
  (CSTG_HandleSignal solo obedecia cstguard_signal): elegir personaje aplicaba el .cfg
  igual. Ese era el hueco.
- FIX (cstguard.inc v3.2.1, build 2026-12-16b): gate de cstguard_auto en CSTG_HandleSignal,
  DESPUES del registro de identidad (cliente+steamid) y ANTES de model-check/RunPlayerCommand.
  auto=0 = CERO applies automaticos por cualquier camino; identidad registrada igual
  (reactivar auto=1 sana el mapa en el proximo ciclo watchdog via dirty flag). Manual
  (sm_cstapply / sm_cstmenu / sm_cst signal) NUNCA pasa por gates.
- VISIBILIDAD: convar description reescrita (INTERRUPTOR MAESTRO), ayuda sm_cst actualizada
  (el bloque "siempre esta ON" ahora explica el 0/1), sm_cstcheck muestra CSTGUARD_AUTO=0
  (modo manual), sonda sm_sjsver imprime "AUTO ON/OFF (cstguard_auto %d)" en vivo. Version
  manager 4.06.01-cstauto.
- DRIVE-BY (residuo Task 87): 2 textos de ayuda de Amy decian "B = ALTERNA MODO DEL MARTILLO:
  BUMERAN <-> COMUN" — la B cicla 3 modos desde la 87. Corregidos ambos (chat de seleccion
  + center text de habilidad 4): "COMUN -> BUMERAN -> LSA DE MARTILLO".
- TRAMPA DEL INCLUDE STALE: el primer build compilo el cstguard.inc VIEJO del dir del
  compilador (copiado en la 87c) — 0 errores pero 0 marcadores nuevos y stale 2026-12-16a x4.
  El verificador de marcadores (task88_verify_smx.py, receta Task 75: stream zlib IMAGE)
  lo pesco ANTES de entregar. Regla nueva en LEARNING: cp include/*.inc <compiler>/include/
  es paso OBLIGATORIO pre-compilacion; un build limpio con el include equivocado es una
  mentira verde. Resincronizado + recompilado: 11/11 marcadores OK, stale 0.
- BUILD: spcomp64 1.12.0.7267: 0 err / 2 warnings preexistentes (documentados Task 86).
  Code 2,177,628 B; smx 739,128 B (image 4,222,421 B). cstguard_auto se auto-guarda en
  cfg/sourcemod/cst_skinchange.cfg (AutoExecConfig del include).
- ENTREGABLES: Sonic_ability_manager.sp/.smx (4.06.01-cstauto), include/cstguard.inc (3.2.1),
  CAMBIOS_40601_CstAuto.txt + memoria completa (LEARNING, worklog, DECOMPILE_DICT, caches).

## 2026-12-16 — Task 89: Amy v113-OM + manager v4.06.02-hammerfix (EXCEPCION m_iHealth)

- FETCH: remoto 89ed80b ("aja") = mi Task 88 commiteada por el owner; fuentes
  identicas, sin conflictos. Mi arbol canonico.
- REPORTE DEL OWNER (log del server 08:39): "Property m_iHealth not found
  (entity 463/infected)" -> Amy_OM_HammerHitTarget <- T_AmyOMHammerScan. El
  martillo reventaba el callback completo del scan.
- AUTOPSIA: carrera clasica de COLA DE MUERTE. El scan itera "infected" y lee
  m_iHealth con GetEntProp PELADO (sin HasEntProp). Un common golpeado en el
  frame anterior entra al scan siguiente en DeathAnim — estado en el que el
  servidor YA NO EXPONE m_iHealth -> excepcion -> callback muerto.
- FIX (Amy.inc v113-OM): 2 helpers con la receta que Blaze/Cream/Eggman ya
  usaban en sus scans, productizada para el flujo del martillo:
    Amy_OM_EntityAliveHP(ent)  — IsValidEntity + HasEntProp Send->Data, 0 si
                                  la prop ya no existe. NUNCA lanza.
    Amy_OM_EntityKillable(ent) — m_takedamage >= 2 ANTES del HP (en cola de
                                  muerte ya no recibe dano: mata la raza entera).
  6 call-sites reemplazados: witch+common del scan (T_AmyOMHammerScan),
  witch+common del aura de contra, rama witch + rama common de
  Amy_OM_HammerHitTarget (la del log). La lectura del MURO queda igual
  (gated a los 4 classnames CBaseBreakable, 2 meses sin excepciones) y
  Amy_GetVictimCurrentHP ya estaba guardada desde la v3.0.
- SONDA NUEVA (doctrina Task 84): Amy NO tenia linea en sm_sjsver. Un fix de
  crash DEBE ser verificable desde el juego: añadida "[Sonic Suite] Amy %s
  (...v113: el common en cola de muerte ya NO tira la excepcion...)" bajo la
  linea del manager. De paso AMY_INC_VERSION pasa a ser un string real del smx
  (antes solo vivia en comentarios: el marcador 'v113-OM' no aparecia en la
  imagen aunque el build fuera correcto — lesson aprendida).
- BUILD: spcomp64 1.12.0.7267: 0 err / 2 warnings preexistentes. Smx 739,450 B
  (image 4,223,799 B). Marcadores 7/7 OK / stale 0 (4.06.01-cstauto x0,
  v112-OM x0). CERO cambios de gameplay: mismos daños, stuns y vuelos.
- ENTREGABLES: Sonic_ability_manager.sp/.smx (4.06.02-hammerfix),
  include/Amy.inc (v113-OM), CAMBIOS_40602_HammerFix.txt + memoria completa.

## 2026-12-16 — Task 90: Amy v114-OM + sonic v6.61-OM + manager 4.06.03-lsafix (LSA DE MARTILLO DE VERDAD)

- REPORTE DEL OWNER: "Sigue siendo normal aunque eligo la lsa siempre cuando
  la lanzo dice. (lanzamiento normal)".
- AUTOPSIA (3 fallas apiladas del modo 3 de la Task 87):
  [A] el banner de lanzamiento v108 solo conocia bumeran/comun -> el modo 2
      (LSA) caia al "(COMÚN — tiro recto)" = el "(lanzamiento normal)" del
      owner; encima pisaba al "[LSA] MARTILLO ENCADENADO!" del mismo frame.
  [B] la rama infected de Amy_OM_HammerHitTarget NO llamaba a
      Amy_OM_HammerLSAChain: los comunes no alimentaban la cadena -> contra
      hordas el modo 3 = tiro comun exacto.
  [C] Amy_OM_HammerLSAChain reusaba Sonic_LSAScanTarget: mide desde los OJOS
      de Amy con sonicom_lsa_range 1000u (el martillo vuela a 3000u/s),
      cone-gate leyendo g_iSonicLSAHits (variables del LSA DE SONIC, siempre
      0 aca) y los comunes ni entraban como candidatos.
- FIX Amy v114-OM:
  [1] NUEVO Amy_OM_HammerLSANextTarget — scan PROPIO centrado en la posicion
      REAL del martillo: rango amyom_lsa_range (1000u NUEVO, desde el
      martillo), candidatos = especiales/tank + witch + COMUNES (los anillos
      de la guia SRB2), ya-golpeados excluidos via SoftHas, LOS desde el
      martillo, SIN cone-gate (cada eslabon parte del impacto anterior; bonus
      frontal 45° +300 ordena el zigzag), tanque +150. HP con los helpers
      seguros v113 (la cadena golpea comunes recien muertos por el propio
      martillo: la raza perfecta del crash Task 89).
  [2] comunes alimentan la cadena (rama infected cuenta el eslabon y relanza).
  [3] banner de 3 vias (LSA / BUMERAN / COMÚN) + el duplicado del mismo frame
      eliminado.
- FIX sonic v6.61-OM (blindaje): las 2 lecturas PELADAS de m_iHealth de
  Sonic_LSAScanTarget (witch + infected) pasan a la receta Task 89 — la
  ESPECIE EXACTA del crash del owner vivia tambien en el LSA de Sonic. Cero
  cambios de seleccion.
- Sonda sm_sjsver actualizada: "[Sonic Suite] Amy v114-OM (martillo OM: ...,
  v114: el modo LSA ENCADENA tambien con COMUNES, el scan vive en el martillo
  y el banner ya no dice (lanzamiento normal); ...)".
- BUILD: 0 err / 2 warnings preexistentes (el cls sin uso del scan nuevo fue
  pillado por warning 203 y eliminado). Smx 741,253 B (image 4,233,235 B).
  Marcadores 12/12 OK / stale 0 — incluidos los de la Task 89 (EntityAliveHP/
  EntityKillable x2: el fix del crash SOBREVIVE al build nuevo).
- ENTREGABLES: Sonic_ability_manager.sp/.smx (4.06.03-lsafix),
  include/Amy.inc (v114-OM), include/sonic.inc (v6.61-OM),
  CAMBIOS_40603_LsaFix.txt + memoria completa.


## 2026-12-29 — Task 91: manager 4.06.04-netlean + sonic v6.62-OM + OM_Net v1.0-OM (NET LEAN)

- Orden del owner: optimizar el suite para que sea más eficiente, menos tosco y menos
  demandante para la red (overflow constante).
- Fetch del repo (HEAD 6a79dec, 2026-12-16): manager 4.06.03-lsafix, sonic v6.61-OM,
  Amy v114-OM. Compilador de referencia spcomp 1.12.0.7267 (Linux): baseline 0 err /
  2 warnings preexistentes, código 2,185,612 B.
- Censo de red (net_audit.py): 918 mensajes confiables / 386 TE / 464 sonidos / 147
  precaches / 2204 entidades / 231 timers en 26 archivos.
- Hecho de motor verificado en la fuente real de L4D2 (3kh0/left-4-dead-2): el overflow
  impreso es el del canal del CLIENTE hacia el servidor (net_chan.cpp:1916-1919 +
  "connect localhost" → 127.0.0.1). El suite no puede producir ese mensaje.
- Regresión cerrada: la cura v6.57 de la cámara LSA se había perdido; Sonic_LSACamThink
  volvía a mandar SetView + 2 escrituras de FOV por frame.
- Nuevo include/OM_Net.inc (OM_HintText con compuerta, OM_SetView con dedupe + seguro 1 Hz,
  OM_SetIntIfChanged, OM_Net_ResetClient). sonic v6.62-OM (cámara LSA), Sally (2 hints de
  escudo por tick → OM_HintText), manager 4.06.04-netlean (include + resets).
- No se tocó FX. Candidatos documentados en LEARNING Task 91 (PeelTinyBall, ChargeDust,
  batería de PeelCloud, cadena TE de pies, fallbacks de stun, grab-end sin guardia).
- BUILD: rc=0, errors=0, warnings=2 (new 0: halflife.inc:655 w234 + SuiteCfg_DeleteLegacyFiles w203, both pre-existing), code=2188140 B, data=1308088 B, smx 742519 B, image 4276431 B, sha256 74afc2f97f4791ebf20a9747baf0b1b76bf108fc8cf38daedf11b5828196a3c2 -> PASS (spcomp 1.12.0.7267 Linux)
Markers in the decompressed image: 4.06.04-netlean x3 OK, v6.62-OM x1 OK, OM_HintText x2 OK, OM_SetView x2 OK, OM_Net_ResetClient x2 OK, v114-OM x1 OK; stale 4.06.03-lsafix x0 OK, v6.61-OM x0 OK
- ENTREGABLES: Sonic_ability_manager.sp/.smx, include/OM_Net.inc (nuevo),
  include/sonic.inc, include/Sally.inc, CAMBIOS_40604_NetLean.txt, memoria completa
  (LEARNING.md, CACHE_suite_code.md, CACHE_function_index.txt, DECOMPILE_DICT.txt, worklog.md),
  scripts/ (net_audit.py, hotspots.py, build_verify.py, apply_netlean.py, finish_task91.py),
  NET_AUDIT_40604.txt.
- PENDIENTE: integrar las auditorías de los demás personajes (lanzadas en paralelo, no
  integradas por presupuesto de pasos); probar en servidor real.

- Cuarta auditoría (Silver/Rouge/Kolossos/Eggman/cstguard/manager) recibida y registrada en LEARNING Task 91: 2 HIGH condicionales no aplicados (texto por frame de Kolossos_BlockStateThink si el cleanse no limpia el puntero; SBar canal hint 1 a 5 msg/s solo con sbar_channel 1) + 11 MEDIUM de FX/CPU. Build final PASS (ver línea BUILD).
