import SwiftUI

struct LibraryView: View {
    @State private var search = ""
    private let topics: [(String, String)] = [
        ("Calidad y calibración", "Comprueba velocidad, ganancia, artefacto y etiquetas. A 25 mm/s, un cuadro pequeño equivale a 40 ms. A 10 mm/mV, equivale a 0,1 mV en vertical."),
        ("Derivaciones", "Compara II, III y aVF para la región inferior, I, aVL, V5 y V6 para la lateral y V1 a V4 para cambios septales y anteriores."),
        ("Frecuencia", "Si el ritmo es regular, divide 60 entre el RR en segundos. Para ritmos irregulares, cuenta complejos en un tramo de duración conocida y extrapola a un minuto."),
        ("Onda P y ritmo sinusal", "Busca ondas P de aspecto consistente, típicamente positivas en II y negativas en aVR, y comprueba su relación con los QRS."),
        ("Arritmias auriculares", "Evalúa la regularidad de RR, la presencia de ondas P repetibles y si existe actividad auricular organizada."),
        ("Eje eléctrico", "Evalúa el signo neto del QRS en I y aVF. Cuando I es positiva y aVF negativa, revisa también II."),
        ("Intervalo PR", "Mide del inicio de P al inicio de QRS. Compara los intervalos sucesivos y revisa si todas las ondas P se conducen."),
        ("QRS y conducción", "Mide el ancho del QRS. Si es ancho, revisa V1 e I/V6 y considera estimulación, preexcitación u origen ventricular."),
        ("Progresión de R y ondas Q", "Compara los complejos en precordiales y documenta las ondas Q por derivación. Contrasta con registros previos."),
        ("QT y QTc", "Mide del inicio del QRS al final de T. Documenta derivación, método y fórmula de corrección por frecuencia."),
        ("ST y onda T", "Describe magnitud, forma y distribución de los cambios y su presencia en derivaciones contiguas."),
        ("Informe y verificación", "Distingue hallazgos observados, cifras del equipo, mediciones manuales y segmentos no evaluables.")
    ]

    var body: some View {
        List {
            let filtered = topics.filter { search.isEmpty || ($0.0 + " " + $0.1).localizedStandardContains(search) }
            if filtered.isEmpty { Text("No se encontraron temas.").foregroundStyle(.secondary) }
            ForEach(filtered.indices, id: \.self) { index in
                let topic = filtered[index]
                DisclosureGroup(topic.0) { Text(topic.1).padding(.vertical, 6) }
            }
            Section("Referencias") {
                Link("AHA/ACC/HRS · Registro y técnica", destination: URL(string: "https://pubmed.ncbi.nlm.nih.gov/17349896/")!)
                Link("AHA/ACCF/HRS · ST, T y QT", destination: URL(string: "https://doi.org/10.1161/CIRCULATIONAHA.108.191096")!)
            }
        }
        .searchable(text: $search, prompt: "Buscar un tema")
    }
}
