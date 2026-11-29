import SwiftUI

enum ClinicalRouting: String, Codable, CaseIterable {
    case general, ritmo, isquemia

    var review: String {
        switch self {
        case .general:
            return "Equipo tratante de Urgencias para correlación clínica. Si el trazado es insuficiente, considera obtener un ECG de 12 derivaciones legible."
        case .ritmo:
            return "Cardiología para confirmar el patrón de ritmo o conducción. Electrofisiología según el hallazgo confirmado y el protocolo local."
        case .isquemia:
            return "Cardiología para cotejar el patrón con síntomas y ECG seriados. El equipo tratante determina si procede activar su protocolo de síndrome coronario agudo."
        }
    }
}

struct ShockRoomSupport: View {
    let reading: Reading

    var body: some View {
        DisclosureGroup("Sala de choque · Apoyo clínico") {
            VStack(alignment: .leading, spacing: 10) {
                Text("Valora pulso, vía aérea, respiración, presión arterial, oxigenación, perfusión y estado mental. Correlaciona el trazado con síntomas, monitor y ECG de 12 derivaciones según el caso.")
                Text("Si hay deterioro clínico, activa el protocolo local sin esperar el informe.")
                Text("Interconsulta a considerar").font(.headline)
                Text((reading.calidad == "no_evaluable" ? ClinicalRouting.general : reading.orientacion ?? .general).review)
                Text("El acceso vascular, los líquidos y los medicamentos dependen de la valoración presencial, la causa y las contraindicaciones.")
                    .foregroundStyle(.secondary)
                Link("AHA · Soporte vital avanzado en adultos",
                     destination: URL(string: "https://cpr.heart.org/en/resuscitation-science/cpr-and-ecc-guidelines/adult-advanced-life-support/")!)
            }
            .font(.subheadline)
            .padding(.vertical, 6)
        }
    }
}
