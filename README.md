# CardioTrazo para iPhone y iPad

Versión 0.2.0 · Creado por Dr. Elenes.

Prototipo educativo en SwiftUI para iOS/iPadOS 17 o posterior. Incluye la interfaz Clínica luminosa, la animación Pulso trazado, carga por Cámara, Fotos o Archivos, vista previa de imagen o PDF, informe estructurado y compendio con búsqueda. El ejemplo ficticio funciona sin conexión.

La versión 0.2.0 añade el ícono Pulso Esmeralda, los accesos directos de carga y el botón flotante de tema. Cada análisis completado guarda una ficha local en Archivo con nombre, edad, sexo y motivo de consulta. El archivo está protegido por iOS y excluido de las copias de seguridad. La ficha no se envía al servidor y el trazado y el informe no se conservan en Archivo.

## Compilación

El flujo `.github/workflows/ios.yml` genera el proyecto de Xcode en un ejecutor macOS, compila para el simulador y entrega el artefacto `CardioTrazo-simulador`. Publica el contenido de esta carpeta en la raíz de un repositorio para activar el flujo. Para iniciar otra ejecución manual, abre Actions → Compilar iOS → Run workflow.

En un Mac también se puede ejecutar `brew install xcodegen`, luego `xcodegen generate` y abrir `CardioTrazo.xcodeproj`. Para instalar la app en dispositivos físicos o distribuirla mediante TestFlight, configura la firma y el identificador de aplicación en tu equipo de Apple Developer.

### Prueba en un dispositivo con Sideloadly

Agrega `.github/workflows/ipa.yml` a la rama principal. En GitHub, abre Actions → Compilar IPA para Sideloadly → Run workflow. Descarga el artefacto `CardioTrazo-IPA`, descomprime el ZIP de GitHub y selecciona `CardioTrazo.ipa` en Sideloadly. El flujo compila para dispositivos físicos y empaqueta la app sin firma de distribución. Sideloadly realiza la firma para la instalación con tu cuenta de Apple.

## Activar la lectura con IA

1. Ejecuta `node backend/server.mjs` con Node.js 24 y configura las variables de entorno `OPENAI_API_KEY` y `CARDIOTRAZO_TOKEN`. Usa un token aleatorio propio para el acceso desde la app y mantén ambas credenciales fuera del repositorio.
2. El servidor escucha en `127.0.0.1:3030`. Expón POST `/api/analizar` y GET `/api/estado` mediante un proxy HTTPS administrado. Conserva las cabeceras Authorization y X-ECG-Consent, aplica un límite de 10 MiB y un tiempo de espera compatible con los 120 segundos de análisis. La ruta de estado comprueba el token y la presencia de la clave.
3. Para generar el QR en tu equipo, instala la dependencia con `python -m pip install "qrcode[pil]"` y ejecuta `python backend/pairing_qr.py`. Introduce la dirección HTTPS completa y el token del servidor. El PNG contiene el token. Consérvalo en privado y bórralo una vez vinculado el dispositivo.
4. En la app, pulsa Configurar OpenAI → Escanear código QR. Confirma el dominio y pulsa Verificar y conectar. También puedes escribir la dirección HTTPS y el token en Configurar manualmente. La app guarda el vínculo en el llavero. La clave de OpenAI permanece en el servidor.
5. Prueba con archivos ficticios o desidentificados. Los PDF se envían completos. Las imágenes se convierten a JPEG en el dispositivo. El modelo configurable mediante `OPENAI_MODEL` debe admitir entradas visuales y salidas estructuradas.

El prototipo requiere validación clínica. Sus informes requieren verificación profesional antes de utilizarlos en decisiones sobre pacientes.
