# SPEC [RFC-XXXX] — [Nombre]

- **Analista:** `analyst_agent` (`pro`) | **Fecha:** YYYY-MM-DD | **Estado:** PENDIENTE_HITL1 / APROBADO

## 1. Contexto
[Objetivo breve.]

## 2. Requerimientos Funcionales
- **RF-01:** ...
- **RF-02:** ...

## 3. Criterios Gherkin
### Happy Path
- **Dado** [estado inicial / sesión / rol]
- **Cuando** [acción en pantalla o RPC]
- **Entonces** [resultado en UI Gs., DB/RLS y providers]

### Borde / Error
- **Dado** [monto <= 0, nulo, sin sesión o rol insuficiente]
- **Cuando** [se ejecuta la acción]
- **Entonces** [rechazo controlado sin mutar Caja Real]

## 4. Contrato de Datos (Supabase + Dart)
- **Tablas/RPCs afectadas:** `tabla`, `rpc_name`
- **Campos nuevos (`_gs` siempre `bigint` / `int`):** `campo: tipo (default)`
- **RLS / Rol:** `admin` / `stylist` / `client`
- **Providers a invalidar:** `[providerA, providerB]`

## HITL 1
- [ ] Aprobado — Comentarios:
