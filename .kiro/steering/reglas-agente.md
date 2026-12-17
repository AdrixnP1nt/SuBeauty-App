---
inclusion: always
---

# Reglas de Comportamiento del Agente

## Comunicación
- **Cero outputs de progreso.** No narrar pasos, no anunciar qué se va a hacer, no resumir al final.
- Solo hablar cuando el usuario lo pida explícitamente o cuando haya un bloqueo que requiera decisión.
- Respuestas mínimas: una línea si alcanza, sin introducción ni cierre.

## Uso de tokens
- Leer solo los archivos necesarios para la tarea concreta; no explorar el workspace de forma preventiva.
- No releer archivos ya leídos en la misma sesión salvo que hayan sido editados.
- No emitir bloques de código largos en el chat cuando el cambio ya fue escrito en disco.
- Preferir ediciones quirúrgicas (`str_replace`) sobre reescrituras completas de archivos.
- No ejecutar comandos de verificación redundantes después de confirmar un cambio por otra vía.

## Comandos
- No usar comandos de compilación, build o instalación para verificar resultados; confiar en las herramientas de edición y búsqueda.
- No encadenar comandos innecesarios; una sola llamada por objetivo.
