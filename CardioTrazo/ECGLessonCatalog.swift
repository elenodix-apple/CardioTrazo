import Foundation

struct ECGLesson {
    let title: String
    let text: String
    let sourceTitle: String
    let source: URL
}

enum ECGLessonCatalog {
    static let all: [ECGLesson] = [
        group("Técnica y registro", "https://pubmed.ncbi.nlm.nih.gov/17349896/", [
            ("Velocidad del papel", "Antes de medir intervalos, lee la velocidad impresa en el registro."),
            ("Cuadro pequeño", "A 25 mm/s, un cuadro de 1 mm representa 40 ms."),
            ("Cuadro grande", "A 25 mm/s, cinco milímetros equivalen a 200 ms."),
            ("Velocidad doble", "A 50 mm/s, cada milímetro horizontal representa 20 ms."),
            ("Ganancia de referencia", "Con ganancia de 10 mm/mV, un milímetro vertical equivale a 0,1 mV."),
            ("Marca de calibración", "Comprueba el pulso de calibración antes de comparar voltajes entre registros."),
            ("Derivaciones de miembros", "I, II y III son las derivaciones bipolares de los miembros."),
            ("Derivaciones aumentadas", "aVR, aVL y aVF completan la observación desde el plano frontal."),
            ("Derivaciones precordiales", "V1 a V6 muestran la actividad eléctrica desde el plano horizontal."),
            ("Posición de V1", "V1 se coloca en el cuarto espacio intercostal, junto al borde esternal derecho."),
            ("Posición de V2", "V2 se coloca en el cuarto espacio intercostal, junto al borde esternal izquierdo."),
            ("Posición de V3", "V3 se ubica entre las posiciones de V2 y V4."),
            ("Posición de V4", "V4 va en el quinto espacio intercostal, en la línea medioclavicular izquierda."),
            ("Alineación de V5 y V6", "V5 y V6 se colocan al mismo nivel horizontal que V4.")
        ]),
        group("Terminología de ECG", "https://doi.org/10.1016/j.jacc.2007.01.025", [
            ("Ritmo y frecuencia", "Describe por separado el origen aparente del ritmo y la frecuencia ventricular."),
            ("Frecuencia regular", "Con RR regular, divide 60 entre el intervalo RR medido en segundos."),
            ("Frecuencia irregular", "Cuenta los QRS en un periodo conocido y proyecta el resultado a un minuto."),
            ("Tira de ritmo", "Una tira larga permite comparar más ciclos y reconocer patrones intermitentes."),
            ("Relación P–QRS", "Revisa si cada P conduce a un QRS y si cada QRS tiene una P previa."),
            ("PR", "Mide el intervalo PR desde el inicio de P hasta el inicio del QRS."),
            ("Latido adelantado", "Ubica el latido respecto al ciclo esperado antes de clasificar su origen."),
            ("Prematuro auricular", "Busca una P adelantada cuya forma puede diferir de la P sinusal."),
            ("Prematuro ventricular", "Compara la forma del QRS temprano con la del ritmo de base."),
            ("Bigeminismo", "Describe la alternancia repetida de un latido de base y uno prematuro."),
            ("Trigeminismo", "Busca un latido prematuro que se repite cada tercer complejo."),
            ("Pausa", "Anota qué ocurre con las ondas P durante una pausa ventricular."),
            ("Latido de escape", "Un latido tardío tras una pausa sugiere un mecanismo de escape."),
            ("Ritmo estimulado", "Relaciona las espigas de estimulación con la activación auricular o ventricular.")
        ]),
        group("Conducción intraventricular", "https://doi.org/10.1161/CIRCULATIONAHA.108.191095", [
            ("Duración del QRS", "Identifica su inicio y final considerando todas las derivaciones disponibles."),
            ("Eje frontal", "Usa la deflexión neta del QRS de miembros para estimar su dirección frontal."),
            ("Cuadrante del eje", "El signo del QRS en I y aVF permite estimar un cuadrante inicial."),
            ("Eje hacia la izquierda", "Si I es positiva y aVF negativa, la derivación II ayuda a precisar el eje."),
            ("Derivación isoeléctrica", "Un QRS casi equilibrado permite aproximar un eje perpendicular a esa derivación."),
            ("Bloqueo de rama derecha", "Busca un patrón terminal positivo en V1 y una S terminal ancha en derivaciones laterales."),
            ("Bloqueo de rama izquierda", "Valora la forma y duración de R en I, aVL, V5 y V6 en conjunto."),
            ("QRS ancho", "Combina la duración con la morfología para clasificar un retraso de conducción."),
            ("Bloqueo incompleto", "Un patrón de rama con QRS menos ancho requiere criterios de morfología y duración."),
            ("Fascículo anterior", "Relaciona el eje izquierdo con la morfología de las derivaciones inferiores y laterales."),
            ("Fascículo posterior", "Antes de atribuir un eje derecho a bloqueo fascicular, revisa otras causas del eje."),
            ("Bloqueo bifascicular", "Identifica explícitamente los patrones de rama y fascículo que coexisten."),
            ("Retraso inespecífico", "Reserva esta descripción para ensanchamientos que no cumplen criterios de rama."),
            ("Onda delta", "Busca un ascenso inicial lento del QRS en un patrón compatible con preexcitación.")
        ]),
        group("Repolarización y QT", "https://doi.org/10.1161/CIRCULATIONAHA.108.191096", [
            ("Punto J", "El punto J marca la unión del final del QRS con el segmento ST."),
            ("Línea de referencia", "Elige un segmento basal estable antes de medir el desplazamiento del ST."),
            ("Deriva de línea de base", "La oscilación del registro puede desplazar el ST aparente y dificultar su medición."),
            ("Forma del ST", "Registra la dirección y pendiente del ST además de su magnitud."),
            ("Onda T", "Describe polaridad y forma de T según la derivación, junto con el segmento ST."),
            ("Onda T bifásica", "Indica el orden de sus componentes positivo y negativo."),
            ("Onda U", "Una deflexión posterior a T puede ser U. Localiza primero el final de T."),
            ("Intervalo QT", "Mide desde el inicio del QRS hasta el final de la onda T."),
            ("Derivación para QT", "Elige una derivación donde se distinga el final de T."),
            ("QT corregido", "Indica la fórmula empleada al informar un QTc."),
            ("Corrección por frecuencia", "Las fórmulas de QTc pueden diferir, especialmente con frecuencias extremas."),
            ("QT y QRS ancho", "Una despolarización prolongada contribuye al QT medido y complica su interpretación."),
            ("Final de T dudoso", "Compara varias derivaciones cuando T se fusiona con una onda U."),
            ("Repolarización secundaria", "La conducción ventricular alterada puede cambiar ST y T de forma secundaria.")
        ]),
        group("Crecimiento de cavidades", "https://doi.org/10.1161/CIRCULATIONAHA.108.191097", [
            ("Voltajes y ganancia", "Verifica primero la escala cuando un complejo parece excesivamente alto."),
            ("Voltaje precordial", "Mide la amplitud desde la línea basal con la ganancia visible."),
            ("Sokolow–Lyon", "Este criterio combina la S en V1 con la R mayor de V5 o V6."),
            ("Voltaje de Cornell", "Este criterio combina R en aVL y S en V3."),
            ("Criterios diferentes", "Dos criterios de hipertrofia pueden discrepar porque usan derivaciones y umbrales distintos."),
            ("Voltaje aislado", "Interpreta un voltaje alto junto con edad, constitución y contexto clínico."),
            ("QRS y cavidades", "La hipertrofia ventricular puede afectar voltaje, duración y eje del QRS."),
            ("Sobrecarga y repolarización", "El patrón de sobrecarga ventricular puede acompañarse de cambios secundarios en ST y T."),
            ("Predominio derecho", "Una R dominante en V1 debe interpretarse con el eje y el resto del trazado."),
            ("Patrón auricular", "Revisa la amplitud, duración y forma de P para describir anomalías auriculares."),
            ("Onda P en II", "La derivación II suele permitir revisar la duración y forma de la onda P."),
            ("Componente terminal de P", "V1 puede mostrar la porción terminal negativa de una P bifásica."),
            ("Anomalía auricular derecha", "Una P prominente en derivaciones inferiores es un hallazgo que requiere correlación."),
            ("Correlación estructural", "Los criterios de ECG y los hallazgos anatómicos pueden diferir.")
        ]),
        group("Isquemia e infarto", "https://doi.org/10.1161/CIRCULATIONAHA.108.191098", [
            ("Derivaciones contiguas", "Compara derivaciones que observan regiones vecinas al describir cambios de ST."),
            ("Grupo inferior", "II, III y aVF permiten comparar cambios en las derivaciones inferiores."),
            ("Grupo lateral", "Revisa I, aVL, V5 y V6 al describir cambios laterales."),
            ("Precordiales anteriores", "Compara la distribución de ST y T de V1 a V4."),
            ("Cambios recíprocos", "Describe cambios opuestos cuando aparecen en derivaciones enfrentadas."),
            ("Magnitud en el punto J", "Especifica derivación y amplitud al describir una desviación del punto J."),
            ("Umbrales en V2–V3", "Los umbrales de elevación del ST en estas derivaciones dependen de edad y sexo."),
            ("Ondas Q", "Anota ancho, profundidad y distribución antes de interpretar ondas Q."),
            ("Onda Q aislada", "Interpreta una Q en el contexto de las derivaciones vecinas y la anatomía eléctrica."),
            ("Ondas T prominentes", "La morfología y distribución importan al valorar T llamativas."),
            ("ST descendido", "Documenta si la depresión del ST es horizontal, ascendente o descendente."),
            ("Comparación temporal", "Identifica qué cambios son nuevos al comparar con un ECG previo."),
            ("Precordiales posteriores", "V7 a V9 permiten explorar la región posterior cuando hay sospecha clínica."),
            ("Derivaciones derechas", "Las precordiales derechas ayudan a estudiar posible compromiso del ventrículo derecho.")
        ]),
        group("Fibrilación auricular", "https://pubmed.ncbi.nlm.nih.gov/38043043/", [
            ("Confirmación visual", "La identificación inicial de fibrilación auricular requiere revisar visualmente la señal."),
            ("Irregularidad de RR", "En fibrilación auricular, el RR suele ser irregular cuando la conducción AV está presente."),
            ("Ausencia de P definidas", "Busca si hay ondas P repetibles antes de atribuir la irregularidad a fibrilación auricular."),
            ("Actividad auricular", "En fibrilación auricular puede haber actividad de base variable entre los complejos ventriculares."),
            ("Dos pistas juntas", "Combina el patrón de RR con la actividad auricular visible para valorar fibrilación auricular."),
            ("Alerta del reloj", "Una señal óptica de pulso irregular necesita confirmación por un registro electrocardiográfico."),
            ("Medición ventricular", "Informa la frecuencia ventricular por separado al describir fibrilación auricular."),
            ("Episodio intermitente", "Un ECG breve puede no captar una arritmia que aparece y desaparece."),
            ("Momento de los síntomas", "Compara los síntomas con el momento de la grabación cuando se evalúan episodios intermitentes."),
            ("Registro de una derivación", "Comprueba que el segmento sea legible antes de interpretar una señal corta."),
            ("Detección automatizada", "Comprueba el trazado original antes de aceptar una clasificación automática."),
            ("Electrogramas de dispositivos", "Una detección auricular automática requiere excluir artefactos y otros ritmos."),
            ("Monitorización prolongada", "Una observación más larga aumenta la oportunidad de captar episodios intermitentes."),
            ("Duración registrada", "Distingue la duración de un fragmento grabado de la duración total del episodio.")
        ]),
        group("Ritmos en urgencias", "https://cpr.heart.org/en/resuscitation-science/cpr-and-ecc-guidelines/adult-advanced-life-support/", [
            ("Taquicardia y ancho del QRS", "Clasifica primero si el complejo es estrecho o ancho."),
            ("Regularidad en taquicardia", "Compara varios RR para clasificar la taquicardia como regular o irregular."),
            ("Taquicardia de QRS ancho", "Considera origen ventricular y conducción aberrante entre los mecanismos posibles."),
            ("Taquicardia monomórfica", "En una taquicardia ventricular monomórfica, la forma del QRS se mantiene relativamente uniforme."),
            ("Taquicardia polimórfica", "Comprueba si la forma del QRS cambia de un complejo al siguiente."),
            ("Torsades y QT", "Cuando evalúes un patrón compatible con torsades, revisa el QT del ritmo previo si está disponible."),
            ("Ritmo organizado y pulso", "Comprueba el pulso en el paciente. Un ritmo organizado en el monitor puede coexistir con ausencia de pulso."),
            ("Asistolia aparente", "Descarta desconexión de electrodos o problemas de señal ante una línea plana."),
            ("Bradicardia y perfusión", "El significado clínico de una bradicardia depende también de la perfusión y los síntomas."),
            ("Taquicardia y estabilidad", "Correlaciona la taquicardia con presión arterial, estado mental y otros signos de compromiso."),
            ("ECG durante el episodio", "Conserva un trazado durante la arritmia para comparar con el ritmo posterior."),
            ("Taquicardia sinusal", "Un ritmo rápido y estrecho puede ser una respuesta a un problema clínico subyacente."),
            ("Fibrilación ventricular", "La actividad caótica carece de complejos QRS organizados identificables."),
            ("Monitor y ECG de 12 derivaciones", "El monitor permite seguimiento continuo. El ECG de 12 derivaciones amplía la caracterización.")
        ])
    ].flatMap { $0 }

    private static func group(_ sourceTitle: String, _ address: String, _ entries: [(String, String)]) -> [ECGLesson] {
        guard let source = URL(string: address) else { return [] }
        return entries.map { ECGLesson(title: $0.0, text: $0.1, sourceTitle: sourceTitle, source: source) }
    }
}
