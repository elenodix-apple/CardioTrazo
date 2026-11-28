# CardioTrazo para iPhone y iPad

Versión 0.1.0 · Creado por Dr. Elenes.

Prototipo educativo en SwiftUI para iOS/iPadOS 17 o posterior. Incluye la interfaz Clínica luminosa, la animación Pulso trazado, carga por Cámara, Fotos o Archivos, vista previa de imagen o PDF, informe estructurado y compendio con búsqueda. El ejemplo ficticio funciona sin conexión.

## Compilación

El flujo `.github/workflows/ios.yml` genera el proyecto de Xcode en un ejecutor macOS, compila para el simulador y entrega el artefacto `CardioTrazo-simulador`. Publica el contenido de esta carpeta en la raíz de un repositorio para activar el flujo. Para iniciar otra ejecución manual, abre Actions → Compilar iOS → Run workflow.

En un Mac también se puede ejecutar `brew install xcodegen`, luego `xcodegen generate` y abrir `CardioTrazo.xcodeproj`. Para instalar la app en dispositivos físicos o distribuirla mediante TestFlight, configura la firma y el identificador de aplicación en tu equipo de Apple Developer.

## Activar la lectura con IA

1. Ejecuta `node backend/server.mjs` con Node.js 24 y configura las variables de entorno `OPENAI_API_KEY` y `CARDIOTRAZO_TOKEN`. Usa un token aleatorio propio para el acceso desde la app y mantén ambas credenciales fuera del repositorio.
2. El servidor escucha en `127.0.0.1:3030`. Expón únicamente la ruta POST `/api/analizar` mediante un proxy HTTPS administrado para acceso privado. Conserva las cabeceras Authorization y X-ECG-Consent, aplica un límite de 10 MiB y un tiempo de espera compatible con los 120 segundos de análisis.
3. En la app, abre Acerca de e ingresa la URL HTTPS completa y el token del servidor. La clave de OpenAI permanece en el servidor.
4. Prueba con archivos ficticios o desidentificados. Los PDF se envían completos. Las imágenes se convierten a JPEG en el dispositivo. El modelo configurable mediante `OPENAI_MODEL` debe admitir entradas visuales y salidas estructuradas.

El prototipo requiere validación clínica. Sus informes requieren verificación profesional antes de utilizarlos en decisiones sobre pacientes.
