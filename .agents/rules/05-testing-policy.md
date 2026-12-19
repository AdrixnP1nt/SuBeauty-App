---
inclusion: always
description: Política de pruebas Flutter y verificación no-regresión en SuBeautyAPP.
---

# Política de Pruebas — SuBeautyAPP

## 1. Regla de Doble Verificación (en fase QA/Revisor)
```text
[Suite] = [Tests Existentes (No-Regresión)] + [Tests Nuevos del RFC]
```
- **No-regresión:** ejecutar `flutter test` (o archivos afectados si aplica en ciclo rápido; suite completa en `reviewer_agent`). Cualquier fallo = dictamen `RECHAZADO`.
- **Nuevas pruebas:** cubrir criterios Given-When-Then del spec (`formatGs`, `parseGsInput`, lógica de estado, widgets clave, validaciones `amount > 0`, casos de borde).
- **Aislamiento:** prohibido mutar base de datos Supabase productiva en tests. Usar fakes/mocks o datos en memoria.

## 2. Optimización de Ejecución (Anti-desperdicio de tokens)
- **Implementación puntual (fuera de ciclo QA):** NO ejecutar `flutter run`, `flutter build`, ni `dart analyze` para verificar ediciones menores. Respetar `.kiro/steering/reglas-agente.md`.
- **Ciclo `reviewer_agent` o solicitud explícita:** ejecutar solo el comando necesario una sola vez y filtrar salida relevante (fallos/resumen), nunca volcar logs extensos al chat.

## 3. Criterios de Aprobación (`reviewer_agent`)
- [ ] Tests existentes pasan (0 failures).
- [ ] Nuevos tests cubren happy path y borde/error del spec.
- [ ] Sin dependencia de DB productiva.
- [ ] `check-secrets.ps1` OK (sin `service_role_key` ni `sb_secret_`).
- [ ] RLS en tablas nuevas, `int`/`bigint` en `_gs`, `Scaffold` transparente, providers invalidados.
