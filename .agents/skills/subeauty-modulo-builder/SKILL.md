---
name: subeauty-modulo-builder
description: >-
  Guía rápida para implementar o modificar módulos Flutter de SuBeautyAPP
  (Auth, Home, Agenda, Finanzas, Clientas/Admin, Recordatorios y Deudas).
---

# Skill: Construcción de Módulos SuBeautyAPP (Flutter)

1. Identificar módulo y archivos exactos (no explorar el repo):
   - Auth: `lib/features/auth/screens/`, `lib/core/router/app_router.dart` (`_AuthNotifier`).
   - Home: `lib/features/home/providers/home_providers.dart`, `home_screen.dart` (turnos hoy + recordatorios + deudas).
   - Agenda: `lib/features/agenda/screens/agenda_screen.dart` (siempre `book_appointment_safe`).
   - Finanzas: `lib/features/finanzas/screens/finanzas_screen.dart` (5 tabs, `fin_accounts`, `fin_notes`).
   - Clientas/Admin: `lib/features/clientas/screens/clientas_screen.dart` (Admin solo `role == 'admin'`, confirmar `ELIMINAR`).
2. Reglas de código:
   - `int` para Gs., `formatGs()`, `GsInput`, validar `amount > 0`.
   - `Scaffold(backgroundColor: Colors.transparent)`. Nunca duplicar `AnimatedBackground`.
   - Emojis de categoría con `name.characters.first`.
   - 0 comentarios explicativos; nombres autoexplicativos.
   - Invalidar todos los providers afectados tras escribir/borrar.
3. Si es un RFC formal, seguir `.agents/templates/SPEC_TEMPLATE.md` → `ODD_TEMPLATE.md`.
4. Seguridad: correr `.agents/scripts/check-secrets.ps1` si se tocaron credenciales/config.
