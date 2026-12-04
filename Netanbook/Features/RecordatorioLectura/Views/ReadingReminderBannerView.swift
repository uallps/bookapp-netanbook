#if Recordatorio
import SwiftUI

/// Sección de O5 al principio del listado.
///
/// - Si ya ha pasado la hora y hoy no se ha leído ni pospuesto: «Hoy toca leer»
///   con el botón «Ahora no».
/// - Si no: la hora del próximo aviso.
/// - Con la Racha: los días seguidos leyendo y el récord.
///
/// No conoce ningún ViewModel: recibe los datos y la acción. Los dos estados
/// ocupan una línea, así la sección tiene siempre el mismo alto (en Windows,
/// SwiftOpenUI no recoloca lo de debajo cuando una sección crece).
struct ReadingReminderBannerView: View {
    let isDue: Bool
    let timeText: String
    /// Texto de la racha; `nil` en un producto sin Racha.
    let streakText: String?
    let dismiss: () -> Void

    var body: some View {
        Section(header: Text("Recordatorio de lectura")) {
            if isDue {
                HStack {
                    Text("Hoy toca leer (aviso de las \(timeText))")
                        .bookCaption(color: .bookAccent)
                    Button("Ahora no", action: dismiss)
                }
            } else {
                Text("Aviso diario a las \(timeText)")
                    .bookCaption()
            }
            if let streakText {
                Text(streakText)
                    .bookCaption(color: .bookAccent)
            }
        }
    }
}
#endif
