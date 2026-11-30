# CardioTrazo para iPhone y iPad

Versión 0.7.0 · Creado por Dr. Elenes.

Prototipo educativo en SwiftUI para iOS/iPadOS 17 o posterior. Incluye la interfaz Clínica luminosa, la animación Pulso trazado, carga por Cámara, Fotos o Archivos, vista previa de imagen o PDF, informe estructurado y compendio con búsqueda. El ejemplo ficticio funciona sin conexión.

La app incluye el ícono Pulso Esmeralda, los accesos directos de carga y el botón flotante de tema. Cada análisis completado se guarda en Pacientes con nombre, edad, sexo, motivo, fecha, ECG e informe. Puedes buscar por nombre o fecha y tocar una evaluación para abrirla. Los datos se guardan localmente con protección de iOS y se excluyen de las copias de seguridad. Las fichas anteriores conservan sus datos disponibles.

El teclado se cierra al pulsar Analizar ECG. La cámara de la app admite captura vertical y horizontal. El análisis usa un modelo con mayor capacidad y una entrada de imagen con detalle original. Señala limitaciones de captura y pide una foto nueva o el PDF original cuando haga falta. «Sala de choque» reúne verificaciones clínicas, referencias e interconsultas orientativas para el profesional tratante.

La pantalla de estudio usa el diseño Perla clínica. La tarjeta inferior ofrece 112 lecciones con enlaces a sus publicaciones originales. Se presentan en orden aleatorio, cambian cada cinco segundos mientras la pantalla está activa y se pueden pausar.

Después del análisis aparece **Conversar sobre el ECG**, también disponible al abrir una evaluación guardada con su trazado. Cada pregunta envía a OpenAI el ECG, el informe y hasta los últimos 12 mensajes para conservar el contexto. La conversación permanece en memoria de la pantalla y los campos de la ficha quedan en el dispositivo.

## Flujo de revisión

1. Al cargar una foto, usa **Preparar foto** para girar, recortar y ampliar el trazado. Los avisos locales de baja resolución o poco detalle son orientativos. Revisa visualmente los reflejos y que estén completas las derivaciones y la calibración. Puedes repetir la captura o usar un PDF.
2. Tras analizar, abre **Trazado** o **Informe** en iPhone. En ancho regular aparecen juntos. Puedes ampliar la imagen o PDF tanto en el estudio como en la evaluación archivada.
3. Para agregar un ECG a la misma ficha, abre **Pacientes**, elige la persona y pulsa **Nueva evaluación para este paciente**. Las fichas anteriores mantienen su identidad original para evitar fusionar personas con el mismo nombre. Con dos o más evaluaciones que contengan ECG e informe, selecciona dos y abre **Comparar ECG**.
4. En el chat, abre **Preguntas rápidas** y envía la que prefieras. Usa **Guardar como nota** en una respuesta para archivarla en esa evaluación, identificada como texto asistido por IA.
5. En la evaluación guardada, abre **Revisión profesional** y registra quién revisó, el resultado y las correcciones u observaciones. **Exportar informe revisado (PDF)** genera un PDF con datos de la ficha, revisión profesional y lectura original de IA. El PDF contiene datos identificables.

## Verificación clínica propuesta

Para evaluar el desempeño hace falta un conjunto de ECG desidentificados y anotados por especialistas. Prueba cada caso con su PDF original y con fotos nítidas, borrosas, con reflejos y recortadas. Registra por separado la detección de entradas no evaluables, las discrepancias en intervalos, los falsos negativos en hallazgos relevantes y los casos que requieran repetir la toma. Conserva la versión de la app y el modelo por cada resultado. Todavía no se han medido sensibilidad ni especificidad.

## Compilación

El flujo `.github/workflows/ios.yml` genera el proyecto de Xcode en un ejecutor macOS, compila para el simulador y entrega el artefacto `CardioTrazo-simulador`. Publica el contenido de esta carpeta en la raíz de un repositorio para activar el flujo. Para iniciar otra ejecución manual, abre Actions → Compilar iOS → Run workflow.

En un Mac también se puede ejecutar `brew install xcodegen`, luego `xcodegen generate` y abrir `CardioTrazo.xcodeproj`. Para instalar la app en dispositivos físicos o distribuirla mediante TestFlight, configura la firma y el identificador de aplicación en tu equipo de Apple Developer.

### Prueba en un dispositivo con Sideloadly

Agrega `.github/workflows/ipa.yml` a la rama principal. En GitHub, abre Actions → Compilar IPA para Sideloadly → Run workflow. Descarga el artefacto `CardioTrazo-IPA`, descomprime el ZIP de GitHub y selecciona `CardioTrazo.ipa` en Sideloadly. El flujo compila para dispositivos físicos y empaqueta la app sin firma de distribución. Sideloadly realiza la firma para la instalación con tu cuenta de Apple.

## Activar la lectura con IA

1. Crea una clave de proyecto en [OpenAI Platform](https://platform.openai.com/api-keys). Tu proyecto debe tener acceso a la API Responses y al modelo `gpt-5.4`. Si ya guardaste una clave compatible, la app puede seguir usándola.
2. En CardioTrazo, abre **Configurar OpenAI**, pega tu clave personal y pulsa **Guardar clave**. Puedes reemplazarla o eliminarla desde **Acerca de**. La app la guarda en el llavero local y comprueba el acceso al realizar el primer análisis.
3. Prueba con archivos ficticios o desidentificados. Al tocar **Analizar ECG**, se envía directamente a OpenAI el PDF completo o la imagen convertida a JPEG y el uso se factura al proyecto de tu clave. Los campos de la ficha se conservan localmente. La app solicita `store: false`. Consulta los [controles de datos de la API](https://developers.openai.com/api/docs/guides/your-data).

El flujo de clave personal está destinado a la prueba privada. Para una distribución pública, OpenAI recomienda mantener las credenciales de API en servidor. La carpeta `backend` se conserva para la versión web y las versiones anteriores de iOS.

El prototipo requiere validación clínica. Sus informes requieren verificación profesional antes de utilizarlos en decisiones sobre pacientes.
