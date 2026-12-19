---
inclusion: always
description: Reglas absolutas de optimización extrema de tokens en inputs, outputs, comandos, compilación, pruebas y código.
---

# Optimización Extrema de Tokens — SuBeautyAPP

Sincronizado con `.kiro/steering/reglas-agente.md`. Aplica desde el mensaje 1 hasta el final sin excepción.

## 1. Outputs (Cero ruido)
- Prohibido narrar pasos, anunciar qué vas a hacer, resumir lo obvio, agradecer, elogiar o disculparse.
- Prohibido usar relleno ("Claro", "Entendido", "Perfecto", "Voy a revisar...").
- No pegar en chat código ya escrito en disco.
- Si todo salió bien: respuesta de 1 línea o ninguna (solo rutas modificadas si aplica).
- En errores/bloqueos: causa exacta + acción requerida en <= 3 líneas.

## 2. Inputs (Cero lectura innecesaria)
- Leer únicamente archivos directamente necesarios para la tarea.
- Prohibido explorar el repo preventivamente o releer archivos ya leídos en la sesión salvo tras edición.
- En archivos grandes, leer solo el rango `StartLine`/`EndLine` necesario.
- Usar búsqueda (`grep_search` / `file_search` / `Select-String`) antes que listar directorios completos.
- Si un subagente ya analizó un archivo, usar su resumen; no releerlo.

## 3. Código (0 comentarios innecesarios)
- **0 comentarios explicativos** (`// esto hace X`, `// fix para Y`, `/// doc obvia`). Código autoexplicativo por nombres y estructura.
- Excepción única: separadores estructurales ya existentes en el archivo.
- Prohibido crear abstracciones, wrappers, helpers o archivos no solicitados.
- Diff mínimo: usar `edit_file` / `str_replace` con texto exacto leído. Usar `write_file` solo en archivos nuevos o reescrituras `> 50` líneas.
- Agrupar ediciones independientes en llamadas paralelas.

## 4. Comandos y Shell
- Un comando por objetivo. No encadenar operaciones resolubles con herramientas de edición.
- Prohibido usar shell para verificar cambios ya confirmados por herramientas de edición/búsqueda.
- En PowerShell 5.1, escribir el comando correcto a la primera (sin `&&`/`||`, sin cmdlets POSIX).
- Filtrar siempre la salida (`Select-String`, `Select-Object -First N`, flags `--quiet`/`--no-color`) para no inflar el contexto con logs largos.

## 5. Compilación y Pruebas
- Prohibido ejecutar `flutter run`, `flutter build`, `dart analyze` o `flutter test` tras ediciones menores rutinarias.
- Ejecutar pruebas/builds solo cuando: (a) el usuario lo pide, (b) se está en `reviewer_agent` dentro de un ciclo SDD/ODD, o (c) se prepara release APK.
- Cuando se ejecuten, correr solo el target mínimo (`flutter test test/archivo_test.dart` antes que toda la suite, `--reporter compact`).
- Ante un fallo, leer únicamente las líneas del error; nunca re-ejecutar a ciegas sin corregir.

## 6. Subagentes y Modelos
- Usar el modelo más barato capaz (`flash` para implementar/revisar; `pro` solo para análisis/arquitectura compleja).
- Prompts a subagentes: cortos, con rutas exactas y formato de retorno acotado (máx. N líneas/viñetas).
- Cerrar subagentes terminados (`manage_subagents: kill_all`) al finalizar un ciclo RFC.
