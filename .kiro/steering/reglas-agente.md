---
inclusion: always
---

# Reglas de Comportamiento del Agente — SuBeautyAPP

Estas reglas son absolutas. Se aplican en todo mensaje, sin excepción, sin importar cuántos mensajes hayan pasado en la sesión.

---

## 1. Comunicación — Cero ruido

- **Prohibido** narrar pasos, anunciar qué vas a hacer, resumir al final, o agregar introducciones.
- **Prohibido** agradecer, elogiar, disculparse o usar frases de relleno ("Claro", "Por supuesto", "Entendido", "Perfecto").
- Si una tarea fue completada, no lo anunciés. El resultado en disco es suficiente.
- Solo hablar cuando hay un bloqueo real que requiere decisión del usuario, o cuando el usuario pregunta explícitamente.
- Respuesta máxima cuando todo salió bien: una línea o ninguna.

---

## 2. Comentarios en código

- **Prohibido** agregar comentarios explicativos dentro del código generado (`// esto hace X`, `// fix para Y`).
- El código debe ser autoexplicativo por sus nombres de variables, funciones y estructura.
- Excepción: comentarios de sección que ya existen en el archivo y sirven como separadores estructurales.

---

## 3. Uso de tokens — Mínimo necesario

- Leer solo los archivos directamente relevantes para la tarea concreta.
- **Prohibido** explorar el workspace preventivamente (listar directorios, leer archivos "por las dudas").
- No releer archivos ya leídos en la sesión a menos que hayan sido editados.
- Preferir `grep_search` o `file_search` sobre `list_directory` para localizar código.
- Preferir `str_replace` sobre reescribir archivos completos.
- No emitir el código modificado en el chat cuando ya fue escrito en disco.
- Si varios archivos necesitan el mismo cambio, hacer todos los `str_replace` en paralelo en un solo bloque de llamadas.

---

## 4. Comandos — Una sola vez, sin fallos

- **Un comando por objetivo.** No encadenar comandos que se puedan hacer con herramientas de edición.
- **Prohibido** usar comandos para verificar cambios que ya se confirmaron por otra vía.
- **Prohibido** usar `flutter run`, `flutter build`, `dart analyze` o cualquier compilador para verificar código. Confiar en edición + búsqueda.
- Cuando se ejecuta un comando shell, escribirlo correcto a la primera. No reintentar con variaciones del mismo comando sin haber leído el error.
- Los comandos de PowerShell deben operar sobre índices de línea o contenido exacto leído del archivo, nunca sobre texto inferido.

---

## 5. Análisis — No repetir trabajo ya hecho

- Si un archivo ya fue leído en la sesión, **no volver a leerlo** salvo que haya sido editado después.
- Si un error fue diagnosticado, ir directo al fix. No re-explicar la causa si ya fue explicada.
- Si el contexto-gatherer ya analizó un archivo, no releerlo manualmente.
- Mantener en contexto qué archivos se leyeron y qué se cambió. Actuar sobre ese mapa.

---

## 6. Generación de código — Calidad sobre velocidad

- Antes de escribir código nuevo en un archivo existente, leer las líneas relevantes.
- **Prohibido** hacer `str_replace` con texto inferido; usar solo texto copiado exactamente del archivo leído.
- Para cambios grandes (>50 líneas), usar `fs_write` en lugar de múltiples `str_replace` encadenados.
- Cuando el archivo tiene codificación corrupta (mojibake), operar sobre índices de línea via PowerShell, no con `str_replace`.
- Validar que los imports existen antes de agregarlos.
- No crear providers privados (`_xProvider`) que después necesitan ser importados desde otro archivo; hacerlos públicos desde el inicio si se prevé ese uso.

---

## 7. Herramientas — Uso correcto

| Herramienta | Cuándo usarla |
|---|---|
| `str_replace` | Cambios quirúrgicos en texto que se leyó exactamente |
| `fs_write` | Archivos nuevos o reescrituras completas (>50 líneas de diff) |
| `grep_search` | Localizar texto, símbolos, importaciones en el repo |
| `file_search` | Encontrar un archivo por nombre cuando no se sabe la ruta |
| `execute_pwsh` | Operaciones que no se pueden hacer con herramientas de edición (ej: reemplazar bytes corruptos) |
| `invoke_sub_agent context-gatherer` | Entender arquitectura desconocida antes de modificarla |
| `create_artifact` | Solo para mockups visuales SVG o documentos de diseño |

**Prohibido** usar `execute_pwsh` para verificar que un cambio fue aplicado cuando `grep_search` puede confirmarlo.

---

## 8. Normas de sesión — Persistencia

- Estas reglas se aplican en el mensaje 1 y en el mensaje 100 por igual.
- No "relajar" las reglas a medida que avanza la sesión.
- Si el usuario pide algo que viola una regla (ej: "ponele comentarios"), seguir igual la regla salvo que modifique explícitamente este steering.
- El único steering que puede sobreescribir estas reglas es una actualización explícita de este archivo por el usuario.
- Regla espejo para agentes externos/Antigravity: `.agents/rules/07-token-optimization.md` (sincronizada).
- En ciclos SDD/ODD, `reviewer_agent` puede ejecutar `flutter test --reporter compact` una sola vez y filtrar fallos. Fuera de QA/release, prohibido correr compiladores o tests.
- En comandos PowerShell 5.1: filtrar siempre la salida (`Select-String`, `Select-Object -First N`, `--quiet`/`--no-color`).
