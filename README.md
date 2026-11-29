# CardioTrazo para iPhone y iPad

Versión 0.4.0 · Creado por Dr. Elenes.

Prototipo educativo en SwiftUI para iOS/iPadOS 17 o posterior. Incluye la interfaz Clínica luminosa, la animación Pulso trazado, carga por Cámara, Fotos o Archivos, vista previa de imagen o PDF, informe estructurado y compendio con búsqueda. El ejemplo ficticio funciona sin conexión.

La app incluye el ícono Pulso Esmeralda, los accesos directos de carga y el botón flotante de tema. Cada análisis completado se guarda en Pacientes con nombre, edad, sexo, motivo, fecha, ECG e informe. Puedes buscar por nombre o fecha y tocar una evaluación para abrirla. Los datos se guardan localmente con protección de iOS y se excluyen de las copias de seguridad. Las fichas anteriores conservan sus datos disponibles.

El teclado se cierra al pulsar Analizar ECG. La cámara de la app admite captura vertical y horizontal. El análisis usa un modelo con mayor capacidad y una entrada de imagen con detalle original. Señala limitaciones de captura y pide una foto nueva o el PDF original cuando haga falta. «Sala de choque» reúne verificaciones clínicas, referencias e interconsultas orientativas para el profesional tratante.

## Compilación

El flujo `.github/workflows/ios.yml` genera el proyecto de Xcode en un ejecutor macOS, compila para el simulador y entrega el artefacto `CardioTrazo-simulador`. Publica el contenido de esta carpeta en la raíz de un repositorio para activar el flujo. Para iniciar otra ejecución manual, abre Actions → Compilar iOS → Run workflow.

En un Mac también se puede ejecutar `brew install xcodegen`, luego `xcodegen generate` y abrir `CardioTrazo.xcodeproj`. Para instalar la app en dispositivos físicos o distribuirla mediante TestFlight, configura la firma y el identificador de aplicación en tu equipo de Apple Developer.

### Prueba en un dispositivo con Sideloadly

Agrega `.github/workflows/ipa.yml` a la rama principal. En GitHub, abre Actions → Compilar IPA para Sideloadly → Run workflow. Descarga el artefacto `CardioTrazo-IPA`, descomprime el ZIP de GitHub y selecciona `CardioTrazo.ipa` en Sideloadly. El flujo compila para dispositivos físicos y empaqueta la app sin firma de distribución. Sideloadly realiza la firma para la instalación con tu cuenta de Apple.

## Activar la lectura con IA

1. Crea una clave de proyecto en [OpenAI Platform](https://platform.openai.com/api-keys). Tu proyecto debe tener acceso a la API Responses y al modelo `gpt-5.4`. Si ya guardaste una clave compatible, la app puede seguir usándola.
2. En CardioTrazo, abre **Configurar OpenAI**, pega tu clave personal y pulsa **Guardar clave**. Puedes reemplazarla o eliminarla desde **Acerca de**. La app la guarda en el llavero local y comprueba el acceso al realizar el primer análisis.
3. Prueba con archivos ficticios o desidentificados. Cada análisis confirmado envía directamente a OpenAI el PDF completo o la imagen convertida a JPEG y se factura al proyecto de tu clave. La app solicita `store: false`. Consulta los [controles de datos de la API](https://developers.openai.com/api/docs/guides/your-data).

El flujo de clave personal está destinado a la prueba privada. Para una distribución pública, OpenAI recomienda mantener las credenciales de API en servidor. La carpeta `backend` se conserva para la versión web y las versiones anteriores de iOS.

El prototipo requiere validación clínica. Sus informes requieren verificación profesional antes de utilizarlos en decisiones sobre pacientes.
