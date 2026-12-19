---
name: flutter-apk-build
description: >-
  Build de release APK de SuBeautyAPP con --dart-define y verificación previa de secretos.
---

# Skill: Build APK Flutter

1. **Cuándo ejecutar:** solo cuando el usuario pida compilar/generar APK. Prohibido usar `flutter build` para validar ediciones.
2. **Pre-check obligatorio:** ejecutar `.agents/scripts/check-secrets.ps1`.
3. **Comando único release:**
   ```powershell
   flutter build apk --dart-define=SUPABASE_URL=https://jmkplkfmhkotiuhxzwoj.supabase.co --dart-define=SUPABASE_ANON_KEY=sb_publishable_-ve3oWvcZAUp9klrDYQOeQ_Uus1vwLW
   ```
4. **Salida:** reportar únicamente éxito/fallo y ruta del APK (`build/app/outputs/flutter-apk/app-release.apk`).
