@echo off
echo Compilando SuBeautyAPP...
flutter build apk --dart-define=SUPABASE_URL=https://jmkplkfmhkotiuhxzwoj.supabase.co --dart-define=SUPABASE_ANON_KEY=sb_publishable_-ve3oWvcZAUp9klrDYQOeQ_Uus1vwLW
if %ERRORLEVEL% NEQ 0 (
    echo.
    echo Error en la compilacion. Revisa los logs de arriba.
    pause
    exit /b 1
)
echo.
echo APK generado en: build\app\outputs\flutter-apk\app-release.apk
pause
