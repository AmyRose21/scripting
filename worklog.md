# Worklog — Multi-Agent Shared Log

---
Task ID: 57
Agent: main (Super Z)
Task: L4D2/SMX 1.12 — "Chequeo de estabilidad del Ragdoll": el ragdoll falso (doble) no recibe NINGUN impulso al crearse (golpe final de Sonic, lanzamiento de martillo de Amy, autodestruccion de Metal). Mision: solucion exacta para que el doble sea lanzado con fisica real.

Work Log:
- Fuente: scripting3.zip del owner (file.garden, base 3.77.47 = arbol 3.77.45 + overlay 3.77.46). Unica fuente de verdad.
- FORENSE DEL PIPELINE: el doble lo spawnea Sonic_SpawnFlingRagdoll / Sonic_SpawnWitchRagdoll (include/sonic.inc, territorio SonicManager), llamados por sonic.inc:5204 (Sonic_OM_FinalThrow), Amy.inc:10396 (martillo OM) y Metal.inc:3068 (autodestruccion). El lanzamiento v6.11 era SOLO env_physexplosion (Sonic_RagBlast): targetname unico + magnitud escalada por masa (sonicom_ragblast 700).
- AUTOPSIA CON HL2SDK (clone sparse alliedmodders/hl2sdk rama l4d2, lectura real de motor):
  * CPhysExplosion::Explode (physobj.cpp:931): gate m_takedamage != DAMAGE_NO + MOVETYPE_VPHYSICS (CRagdollProp::InitRagdoll lo pasa: m_takedamage=DAMAGE_EVENTS_ONLY, physics_prop_ragdoll.cpp:690). Con NODAMAGE llama VPhysicsTakeDamage -> CBaseEntity::VPhysicsTakeDamage (baseentity.cpp:1399) -> ApplyForceOffset sobre VPhysicsGetObject() = SOLO el hueso raiz (list[0]).
  * CalculateExplosiveDamageForce (takedamageinfo.cpp:294): clamp duro ImpulseScale(75,400)=30.000 y multiplicacion por phys_pushscale.
  * CBaseEntity::Teleport con velocidad (baseentity.cpp:4294-4297): pPhys->SetVelocity(vel) directo al objeto vphysics = EXACTAMENTE el Entity:SetVelocity del GMod sobre ragdoll (raiz). CRagdollProp::Teleport (physics_prop_ragdoll.cpp:920) reubica todos los huesos y pasa newVelocity al base.
- EVIDENCIA CRUZADA DEL PROPIO ARBOL: la unica version que hizo volar ragdolls falsos en ESTE server (Amy v91, Rouge v10 = Rouge_FlingRagdoll Rouge.inc:1951, port directo del CreateRagdollCharacter_OM del lua) usa TeleportEntity SOLO-velocidad (dir*500 + z300) + SetEntPropVector m_angVelocity — NUNCA confio en la explosion sola para ragdolls. Hallazgo R11 documentado en Amy.inc:4400 ("el cuerpo dormido ignora m_vecVelocity"). Conclusion: en L4D2 la ruta env_physexplosion->VPhysicsTakeDamage entrega ~cero a un prop_ragdoll de servidor; la v6.11 aposto todo a esa ruta y el doble nacio muerto (solo gravedad).
- FIX QUIRURGICO (solo sonic.inc, v6.14 "LA HERENCIA"):
  * Nueva Sonic_RagFling(rag, fDir): vel = fDir*sonicom_ragblast(700 = hitdirection*700 del lua) + SONIC_RAG_LIFT 280z; TeleportEntity(rag, NULL, NULL, vel) = empuje fisico real al hueso raiz; + m_angVelocity aleatorio (-900..900/-400..400, mismo Rouge) para el tumble del AddAngleVelocity del lua.
  * SpawnFlingRagdoll y SpawnWitchRagdoll llaman Sonic_RagFling en reemplazo del bloque de la onda.
  * ELIMINADO: Sonic_RagBlast completo, g_iSonicRagSerial, targetname "sonicrag%d", #define SONIC_RAG_BLASTBACK/BLASTDOWN/BLASTRAD, la entity env_physexplosion por spawn (menos handles/netmsg).
  * sonicom_ragblast REPURPOSADO (mismo nombre/default 700/rango 50..5000, ahora = u/s de lanzamiento) = cero churn en el Sonic_Suite.cfg del server.
  * Resto INTACTO: EnableMotion+Wake al nacer, spawn +24u adelantado, DEBRIS (MakePassable v6.12), ghost collision de la victima (v6.7), RENDER_NONE, StunWatch, reaparicion con hueco seguro (v6.13).
- TESTEO SIMULADO: ragdoll despierto al inyectar (bWake=true en InitRagdoll + inputs Wake) -> SetVelocity se integra el siguiente tick de vphysics; servidor-autoritario (sin prediction); huesos viajan por m_ragPos interpolado = vuelo continuo visible; cero timers/handles nuevos; DEBRIS no afecta la integracion fisica.
- COMPILACION (spcomp64 1.12.0.7255 linux, -i arbol del owner): baseline 3.77.47 = 0 warnings / code 1.375.772 B; parcheado = 0 warnings / code 1.374.448 B / data -204 B (onda muerta fuera). EXIT 0. grep final: 0 referencias muertas (Sonic_RagBlast/serial/BLAST*/sonicrag), Sonic_RagFling definida 1x y llamada 2x (victima + witch).
- Transfernow (lua Gmod): pagina JS-gated sin link directo; no fue necesario: la receta del lua ya estaba destilada en el worklog (linea 1016: "SetVelocity 700 + AddAngleVelocity por hueso y vphysics hace el resto") y su port vivo (Rouge_FlingRagdoll) estaba en el arbol.

Stage Summary:
- CAUSA RAIZ: la v6.11 lanzaba al doble SOLO con env_physexplosion; en L4D2 esa fuerza (VPhysicsTakeDamage->ApplyForceOffset) no llega al prop_ragdoll de servidor -> el doble nacia sin impulso y solo caia. Los tres sintomas (Sonic/Amy/Metal) comparten ese unico punto.
- SOLUCION: herencia de velocidad inyectada UNA vez al hueso raiz via TeleportEntity solo-velocidad (el SetVelocity del GMod) + m_angVelocity para el giro; la onda y su plomeria (targetname/serial/explosion entity) eliminadas; sonicom_ragblast repurpouseado a u/s (default 700).
- Entregable: download/sonic.inc_v6.14_herencia_ragdoll (reemplazo directo de include/sonic.inc; compila limpio con SM 1.12, 0 warnings, verificado contra baseline).
- Cola: si el owner quiere vuelo mas alto/mas largo = sonicom_ragblast (u/s) o ajustar SONIC_RAG_LIFT; el doble sigue muriendo solo al terminar el stun (StunWatch intacto).

---
Task ID: 58
Agent: main (Super Z)
Task: 3.77.52 "EL RAGDOLL FALSO POR FIN HEREDA EL IMPULSO" — el owner respondio a la v6.14 de la Task 57 pidiendo QUE YO MODIFIQUE DIRECTAMENTE LO NECESARIO PARA ASEGURAR QUE FUNCIONE ("Y xq no simplemente lo modificas tu las cosas nesesarias. eh? para asegurarnos que esto funcione"). Entrega COMPLETA sobre SU arbol: ediciones hechas, compilado con SU compilador, paquete con smx + fuentes + diffs + informe.

Work Log:
- BASE: scripting3.zip re-descargado (13.795.005 B) — el arbol del owner ya estaba en 3.77.51 (Anti caida v3 + Metal v5.7.1) con sonic.inc v6.32 y Rouge v10.3, compila limpio con spcomp 1.12.0.7253 (0/0, verificado recompilando la baseline como referencia).
- SDK A FONDO (descarga real de hl2sdk rama l4d2, archivos: physobj.cpp, physics_prop_ragdoll.cpp, baseentity.cpp, takedamageinfo.cpp/h, vphysics_interface.h):
  * CPhysExplosion::Explode (physobj.cpp:931-1055): gate m_takedamage!=DAMAGE_NO (InitRagdoll:690 pone DAMAGE_EVENTS_ONLY=1, PASA) + la fuerza NODAMAGE va por CBaseEntity::VPhysicsTakeDamage:1399 -> ApplyForceOffset SOLO al hueso raiz (VPhysicsSetObject(list[0]) en InitRagdoll:758) — y antes CalculateExplosiveDamageForce (takedamageinfo.cpp:294-320) la clamp a ImpulseScale(75,400)=30000 y la multiplica por phys_pushscale.
  * prop_ragdoll NO TIENE m_iMass (datadesc de CRagdollProp: physics_prop_ragdoll.cpp:73-144) — el "escalado por masa" de la v6.11 nunca funciono (leia un campo inexistente, masa default 100 siempre).
  * DATAMAP PUBLICO DE HUESOS: DEFINE_PHYSPTR publica "m_pPhysicsObject" (hueso 0, baseentity.cpp:1688) y "m_ragdoll.list[i].pObject" i=1..23 + "m_ragdoll.listCount" (physics_prop_ragdoll.cpp:114 + DEFINE_RAGDOLL_ELEMENT) — los punteros IPhysicsObject de TODOS los huesos son legibles con FindDataMapInfo + GetEntityAddress + LoadFromAddress.
  * VTABLE IPhysicsObject (vphysics_interface.h branch l4d2, contada por script): IsAsleep win=2/lin=3, IsMotionEnabled win=9/lin=10, IsMoveable win=10/lin=11, GetMass win=29/lin=30, SetVelocity(const Vector*, const AngularImpulse*) win=50/lin=51 (+1 en Linux: destructor virtual doble Itanium). El bloque #if OBJECT_WELDING (slots ~78+) NO afecta esos indices.
  * TeleportEntity con velocidad -> static TeleportEntity (baseentity.cpp:4296) pPhys->SetVelocity(newVelocity, NULL) al hueso raiz; CRagdollProp::Teleport:920/951 reubica huesos y pasa la velocidad intacta = la ruta que ya vuela los cuerpos del Barrido de Rouge en este server.
  * OS: L4D_GetServerOS (left4dhooks.inc:4862, 0=Windows 1=Linux; el manager ya #incluye left4dhooks:1989). Precedente SDKCall_Raw+virtual en el MISMO server: l4d2_block_no_steam_logon.sp.
- ARQUITECTURA v6.33 (PRIMERA VUELTA): Sonic_RagPhysLaunch = SDKCall_Raw + PrepSDKCall_SetVirtual contra IPhysicsObject por hueso con 4 sondas semanticas + fallback a la onda v6.11. SEGUNDA VUELTA (final): la onda retirada del funnel porque su fuerza nunca llego al doble en este server — reemplazada por CASCADA DE 2 CAPAS: (1) Sonic_RagPhysLaunch per-bone (la receta GMod literal: lineal igual para todos + giro random POR HUESO via SetVelocity); (2) Sonic_RagFlingEngine = TeleportEntity-vel (motor puro, ruta Rouge probada, cero dependencias). La onda de Amy (Amy_PropBlastWake, AUTOS) INTACTA.
- BLINDAJE capa 1: feature-check L4D_GetServerOS -> sin left4dhooks cae a capa 2; offsets datamap cacheados 1 vez (root/count/bone[1..23]); pRoot NULL-check; 4 SONDAS sobre el hueso raiz antes de tocar velocidad (IsMotionEnabled==1 tras el input EnableMotion, IsMoveable==1, IsAsleep en {0,1}, GetMass en [0.05,10000]) — si una falla, capa 2; vecinos de sondas en vtable = getters bool puros (lecturas inocuas ante desfase hipotetico); listCount clampeado 1..24; L4D2 32-bit en ambos OS (punteros Int32, documentado).
- CAMBIOS (3 archivos del owner, cirugia minima):
  * sonic.inc v6.32 -> v6.33: bloque v6.33 completo (RagPhysPrep/Ready/CacheOffsets/Launch + RagFlingEngine); SpawnFlingRagdoll + SpawnWitchRagdoll usan la CASCADA; RETIRADO Sonic_RagBlast + g_iSonicRagSerial + #defines BLASTBACK/BLASTDOWN/BLASTRAD + targetname; sonicom_ragblast ahora = u/s de lanzamiento (default 700 = SetVelocity*700 del GMod, ambas capas, mismo rango 50..5000 = cero churn de cfg); header/changelog SONIC_OM_VERSION v6.33-OM.
  * Rouge.inc v10.3 -> v10.4: Rouge_FlingRagdoll fuera el m_angVelocity muerto; capa 1 (dir*500 + 300z + giro por hueso) y capa 2 (Sonic_RagFlingEngine con su 300 fijo).
  * Sonic_ability_manager.sp 3.77.51 -> 3.77.52: SOLO version + changelog + banner sm_sjsver ("RAGDOLL CON IMPULSO REAL..." + Rouge v10.4).
- COMPILACION FINAL (spcomp64 1.12.0.7253 linux descargado de sm.alliedmods.net/smdrop/1.12/sourcemod-1.12.0-git7253-linux.tar.gz, -i arbol del owner): 0 errores 0 warnings (baseline 3.77.51 recompilada de referencia: mismos ceros). Code 1.378.164 (base 1.375.772, +2.392 neto). smx 461.671 B sha256 7cad73c684bfab45a28e9b0dc6d261a4d5e01e3211094b7ef4629190e20550eb.
- FORENSE FINAL: payload zlib @482 (FFPS, 2.497.141 B): 26/26 marcadores presentes (5 funciones v6.33, 3 campos datamap, L4D_GetServerOS, FindDataMapInfo, PrepSDKCall_SetVirtual, 3.77.52, v6.33-OM, v10.4-OM, regresion Amy/Metal/witch/RagSafeSpot/OM_Stun/ChCh_KnxNotify) + ONDA AUSENTE del binario (Sonic_RagBlast, Sonic_RagWaveFallback, g_iSonicRagSerial, targetentityname; el env_physexplosion restante = Amy_PropBlastWake, sistema de AUTOS intacto). Balance llaves/parser: 0/0/0 en los 3 archivos.
- diff -r vs scripting3.zip: SOLO difieren los 3 archivos de la entrega (verificado).
- PAQUETE download/suite_37752_ragdoll_impulso/: smx + sp + include/sonic.inc v6.33 + include/Rouge.inc v10.4 + 3 diffs (419/66/51 lineas) + CAMBIOS_37752_RagdollImpulso.txt (autopsia + cascada + instalacion 2 caminos + plan de prueba 6 puntos + palancas) + VERIFICACION_37752.txt + worklog.md. ZIP 828 KB sha256 c4ff5e10... (ver abajo del re-upload final).
- UPLOAD filebin tails-v517-opciones-9xk2 (metodo body crudo POST octet-stream, leccion Task 54) + re-descarga verificada BYTE A BYTE + unzip -t OK. (El zip de la primera vuelta con la onda de fallback fue reemplazado por el final de la cascada.)

Stage Summary:
- ENTREGADO el fix COMPLETO del "ragdoll falso que no hereda impulso": cascada de 2 capas con fisica REAL — capa 1 = SetVelocity POR HUESO directo al simulador vphysics (SDKCall_Raw contra IPhysicsObject con punteros leidos del datamap publico del CRagdollProp — la receta GMod literal, con giro por hueso), capa 2 = TeleportEntity-vel al hueso raiz (ruta motor pura baseentity.cpp:4296, la misma que ya vuela los cuerpos de Rouge en ese server). La onda env_physexplosion v6.11 RETIRADA: su fuerza nunca llegaba (autopsia con el fuente del motor: VPhysicsTakeDamage raiz + clamp 30000 + phys_pushscale + el "escalado por masa" leyendo un campo que prop_ragdoll no tiene).
- Los 4 flingers cubiertos por el mismo embudo: golpe final de Sonic, martillo de Amy, self-destruct de Metal, ritual de la witch + el Barrido de Rouge contra comunes.
- Compilado con SU compilador (1.12.0.7253): 0/0 exacto de la baseline. Forense 26/26 + onda ausente + diff -r limpio (solo los 3 archivos).
- Descarga: https://filebin.net/tails-v517-opciones-9xk2/suite_37752_ragdoll_impulso.zip (bin expira 2026-10-19) + espejo download/suite_37752_ragdoll_impulso/.
- Cola: probar el plan de 6 puntos (sm_sjsver -> 3.77.52 + los 4 vuelos + Barrido); si las sondas no cuadraran, todo corre en capa 2 solo; palancas sonicom_ragblast (u/s) + SONIC_RAG_PHYSLIFT/SONIC_RAG_TUMBLE.

---
Task ID: 59
Agent: main (Super Z)
Task: 3.77.114 "EL DROPDASH YA NO TE CLAVA AL PISO" — reporte del owner: "la habilidad de dropdash de sonic cuando activa la habilidad en el aire es lanzado abruptamente hacia abajo en vez de solamente activar la habilidad unicamente". Fix quirurgico sobre el arbol del repo (github AmyRose21/scripting, commit 56ed613, manager 3.77.113 / sonic v6.39).

Work Log:
- FUENTE: clone del repo del owner (105 MB, 21 commits, arbol 3.77.113 = sonic v6.39 + Kolossos v2.7 + Rouge v11.0). Unica fuente de verdad: el Lua original noodles_om_pills_survivors_sonic.lua (2028 lineas) del propio arbol.
- AUTOPSIA: sonic.inc l.4238-4256 (bloque DROPDASH aire de Sonic_OM_Spindash) metia en el MISMO frame de activacion una picoada FORZADA: dive[0/1] *= 0.35 (freno horizontal 65%) + dive[2] = -700.0 + TeleportEntity. El Lua original (l.1880-1893) NO toca la velocidad JAMAS al activar en el aire: solo setea DropDash_Diving_alt + OM_airmovement_disabled_float (arma la bola, deshabilita el aire) y la GRAVEDAD hace la caida — arco balistico natural con momentum intacto. El "drop" del dropdash = caer en bola, no un tiron de -700.
- VERIFICACION DE QUE EL RESTO YA ESTABA PORTADO: el "aire deshabilitado" vive en el manager (OM_AirSteer l.4994 salta cualquier fase != SPIN_NONE — cubre DIVE); invulnerabilidad bola/picoada en Sonic_OnTakeDamage_Combat (l.7625); aterrizaje DIVE->ROLL + anillo en PhaseThink (l.4431); sin burst del salvavidas v5.4 (hook DMG_FALL l.7593); daño de toque ROLL-only (Sonic_OM_RollHit l.5043) — todo fase-based, NADA dependia de la velocidad forzada.
- FIX (sonic.inc v6.39 -> v6.40): FUERA las 6 lineas de la picoada (float dive / GetEntPropVector / *=0.35 x2 / -700.0 / TeleportEntity). Se conserva Sonic_ResetFallVelocity (higiene caida fantasma) + sonido + cartel + fases. CERO codigo nuevo en ejecucion. Version/changelog en SONIC_OM_VERSION.
- Manager 3.77.113 -> 3.77.114: SOLO PLUGIN_VERSION + banner sm_sjsver (convention: el bump confirma instalacion).
- COMPILACION (spcomp64 1.12.0.7265 linux de sm.alliedmods.net, -i include del arbol): baseline = 0 errores / 1 warning; parcheado = 0 errores / 1 warning EL MISMO (halflife.inc(655) "CreateDialog deprecated" — include STOCK de git7265, preexistente, no del suite; con el 7253 de las Tasks 57/58 no existia). Code 2.066.436 -> 2.066.072 B (-364 = la picoada fuera), data +312 B (strings de version).
- FORENSE payload zlib (receta Task 58): PRESENTES v6.40-OM x2, 3.77.114 x4, "FIX DROPDASH" x1, "DROPDASH ATERRIZADO" x1 (regresion aterrizaje OK), sonicom_ragblast x1 (regresion ragdolls OK); AUSENTE v6.39-OM (x0). diff -r vs HEAD: SOLO 2 archivos (sonic.inc + manager), 16+/10-.
- ENTREGA: download/suite_377114_fix_dropdash/ = smx (722.750 B, sha256 3f1eae42...) + Sonic_ability_manager.sp + include/sonic.inc v6.40 + diffs/ (2) + CAMBIOS_377114_FixDropdash.txt (autopsia + instalacion 2 caminos + plan de prueba 5 puntos + palancas) + worklog.md (este entry).

Stage Summary:
- CAUSA RAIZ: el puerto v6.0 invento una picoada forzada (z -700 + freno 65%) en la activacion aerea del dropdash que el Lua original no tiene — alla solo se arma la bola y la gravedad hace el resto.
- SOLUCION: 6 lineas fuera, cero lineas nuevas. El dropdash aereo ahora ARMA la habilidad (bola + anim dive + aire deshabilitado + invulnerabilidad) y cae con gravedad natural conservando el momentum; aterriza -> ROLL de siempre.
- Todo lo demas (spindash suelo, combo peel, homing, dodge, anillos, ragdolls, paredes rompibles v6.39) INTACTO — verificado por forense de marcadores y diff -r.
- Cola: (a) si el owner quiere descenso mas agresivo = gravedad extra progresiva en DIVE (nunca de golpe); (b) parity con el tope de 3s del Lua (bola se solidifica en el aire) = follow-up chico DIVE->ROLL a los 3s.
