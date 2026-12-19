---
name: subeauty-modulo-builder
description: Guía para implementar o modificar módulos de SuBeautyAPP (Auth, Home, Agenda, Finanzas, Clientas/Admin) respetando el stack Flutter + Riverpod + go_router + Supabase.
---

# Skill: Construcción de Módulos SuBeautyAPP

## Módulos y archivos clave
| Módulo | Archivo principal | Providers |
|--------|-------------------|-----------|
| Auth | `features/auth/screens/login_screen.dart` | — |
| Home | `features/home/screens/home_screen.dart` | `home_providers.dart` |
| Agenda | `features/agenda/screens/agenda_screen.dart` | inline |
| Finanzas | `features/finanzas/screens/finanzas_screen.dart` | inline |
| Clientas/Admin | `features/clientas/screens/clientas_screen.dart` | inline |

## Reglas de implementación
1. **Monto obligatorio:** validar `amount > 0` antes de insertar. Usar `GsInput` para entrada.
2. **Formato Gs.:** siempre `formatGs(int)`. El `GsInput` auto-formatea `150000 → 150.000`.
3. **Fondo:** todos los `Scaffold` con `backgroundColor: Colors.transparent`. El fondo animado está en `main.dart`.
4. **Refresco tras escritura:** invalidar todos los providers afectados, no solo el local.
5. **Turnos:** solo vía `supabase.rpc('book_appointment_safe', ...)`.
6. **Categorías (emoji):** extraer con `name.characters.first`; stripear con `name.replaceFirst(name.characters.first, '').trimLeft()`.
7. **Providers públicos en finanzas:** `monthTransactionsProvider` y `finAccountsProvider` (sin `_`) para poder importarlos desde `clientas_screen.dart`.
8. **Panel Admin:** botones `IconButton(Icons.delete_outline)`. Diálogo requiere escribir "ELIMINAR". Tras borrar, invalida todos los providers de todas las features.
9. **Router:** no tocar la lógica de `_AuthNotifier` ni el `redirect`. Si se agrega una ruta nueva, agregarla dentro del `ShellRoute` para que tenga el `BottomNavigationBar`.
