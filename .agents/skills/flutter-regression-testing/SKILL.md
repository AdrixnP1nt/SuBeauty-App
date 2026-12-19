---
name: flutter-regression-testing
description: >-
  Ejecución mínima en tokens y creación de tests Flutter (unit/widget) sin mutar Supabase productivo.
---

# Skill: Pruebas de Regresión Flutter

1. **Cuándo ejecutar:** solo en `reviewer_agent` o si el usuario lo pide explícitamente. Nunca tras ediciones menores rutinarias.
2. **Comando mínimo:**
   - Test puntual: `flutter test test/<archivo>_test.dart --reporter compact`
   - Suite completa (QA): `flutter test --reporter compact`
3. **Diseño de tests:**
   - Sin llamadas a Supabase productivo (fakes/mocks o lógica pura).
   - Priorizar: `formatGs`/`parseGsInput`, reglas Caja Real vs Por Cobrar, validaciones `amount > 0`, estados de citas/deudas, widgets clave.
   - 0 comentarios explicativos innecesarios.
4. **Ante fallo:** leer solo el bloque de error del reporte, corregir causa raíz y re-ejecutar únicamente el test que falló.
