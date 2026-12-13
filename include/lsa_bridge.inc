/*
 * ============================================================
 *  lsa_bridge.inc — EL PUENTE DEL LSA AISLADO (v1.0)
 *  Suite 3.77.119-LB + Sonic_LSA.smx (plugin aparte)
 * ============================================================
 *  EL EXPERIMENTO (diseño del owner): el LSA sale del vientre
 *  del manager (todo vive en el mismo .smx por los #include) y
 *  pasa a un PLUGIN PROPIO. El manager de la 119 (la última que
 *  NO conoció el LSA) pregunta por él: si Sonic_LSA.smx está
 *  cargado, la tecla V activa el Light Speed Attack en el plugin
 *  externo; si NO está, la V simplemente no hace nada de LSA (el
 *  juego corre normal). La cámara, el vuelo, la cadena — TODO el
 *  ataque vive en el proceso/plugin aparte, con su propio budget
 *  de red y su propio sm_lsacamstat.
 *
 *  CÓMO SE CONECTA (sin romper NADA si falta el plugin):
 *  - natives declaradas OPTIONAL en el que consume (este .inc).
 *  - el plugin Sonic_LSA.smx hace RegPluginLibrary("sonico_lsa")
 *    y expone las 3 natives.
 *  - el manager en OnAllPluginsLoaded() consulta
 *    LibraryExists("sonico_lsa") para encender su bandera.
 *
 *  REGLA DE ORO: ESTE .INC NUNCA LLAMA DIRECTO sin el guard de
 *  g_bLSABridgeOn — un native de un plugin ausente = error fatal
 *  en SourcePawn si se invoca sin marcar opcional Y sin el guard.
 * ============================================================
 */

#if defined _lsa_bridge_included
 #endinput
#endif
#define _lsa_bridge_included

#define LSABRIDGE_VERSION "v1.0-119LB"

/**
 * Intenta activar el LSA para este cliente (la tecla V del Sonic).
 * El plugin externo hace TODOS sus propios gates (vida, CD,
 * bloqueos de bola/peel/homing...) — el manager solo DELEGA.
 * Devuelve: true si la cadena arrancó.
 */
native bool Sonic_LSA_TryAbility4(int client);

/**
 * Corte externo de una cadena viva (el funnel del manager: cambio
 * de personaje, incap/agarre/muerte, reset total de slot). El
 * plugin externo hace su propia limpieza (cámara, física, restore).
 */
native void Sonic_LSA_ForceEnd(int client);

/**
 * ¿Hay cadena LSA viva para este cliente? (para que el manager no
 * pise el vuelo con su propia lógica de movimiento).
 */
native bool Sonic_LSA_IsActive(int client);

/**
 * El medidor en vivo de la cámara del plugin externo: cuántas
 * escrituras de vista (SVC_SetView FIABLE) lleva el plugin desde
 * su load + las de la cadena abierta. Escrito por out_Writes /
 * out_Chain si los punteros no son null.
 */
native void Sonic_LSA_CamStat(int &totalWrites, int &chainWrites);

/**
 * La bandera que prende el consumidor en OnAllPluginsLoaded (o en
 * OnLibraryAdded("sonico_lsa")) y apaga en OnLibraryRemoved.
 */
stock bool g_bLSABridgeOn = false;

stock void LSABridge_MarkOptional()
{
    MarkNativeAsOptional("Sonic_LSA_TryAbility4");
    MarkNativeAsOptional("Sonic_LSA_ForceEnd");
    MarkNativeAsOptional("Sonic_LSA_IsActive");
    MarkNativeAsOptional("Sonic_LSA_CamStat");
}

stock bool LSABridge_Connect()
{
    g_bLSABridgeOn = LibraryExists("sonico_lsa");
    return g_bLSABridgeOn;
}

stock void LSABridge_Disconnect()
{
    g_bLSABridgeOn = false;
}
