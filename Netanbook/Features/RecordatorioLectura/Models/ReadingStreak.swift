#if Racha
// Restricción cruzada del modelo de características: Racha requires O1 (y es
// hija de O5). En SwiftPM el trait `Racha` ya activa `Recordatorio` y
// `SesionesLectura` (Package.swift), pero un target de Xcode podría definir solo
// `Racha`: entonces la compilación se para aquí con un mensaje claro.
#if !(Recordatorio && SesionesLectura)
#error("La Racha de O5 requiere O5 Recordatorio y O1 Sesiones de lectura: añade también las variables Recordatorio y SesionesLectura.")
#endif
import Foundation

/// Racha de lectura (subfeature de O5): días seguidos con al menos una sesión
/// de O1 terminada.
///
/// No se guarda: se calcula con las fechas de las sesiones, igual que F5 se
/// calcula con los libros. Si se borra un libro, sus sesiones desaparecen y la
/// racha se recalcula sola.
struct ReadingStreak: Equatable, Sendable {
    /// Días seguidos leyendo hasta hoy, o hasta ayer si hoy aún no se ha leído
    /// (la racha sigue viva hasta que acaba el día).
    let current: Int
    /// La racha más larga de todas.
    let best: Int
    /// Si hoy ya se ha terminado alguna sesión.
    let readToday: Bool

    init(readingDates: [Date], today: Date, calendar: Calendar) {
        let days = Set(readingDates.map { calendar.startOfDay(for: $0) })
        let todayStart = calendar.startOfDay(for: today)
        readToday = days.contains(todayStart)

        // Racha actual: hacia atrás desde hoy (o desde ayer).
        var day = readToday ? todayStart : Self.previousDay(todayStart, calendar)
        var count = 0
        while days.contains(day) {
            count += 1
            day = Self.previousDay(day, calendar)
        }
        current = count

        // Récord: el tramo más largo de días seguidos.
        var longest = 0
        var run = 0
        var previous: Date?
        for day in days.sorted() {
            if let previous, Self.previousDay(day, calendar) == previous {
                run += 1
            } else {
                run = 1
            }
            longest = max(longest, run)
            previous = day
        }
        best = longest
    }

    private static func previousDay(_ day: Date, _ calendar: Calendar) -> Date {
        calendar.date(byAdding: .day, value: -1, to: day) ?? day.addingTimeInterval(-86_400)
    }

    /// Texto de la racha: «Racha: 4 días seguidos leyendo · récord: 9 días».
    var text: String {
        let currentText = current == 1 ? "1 día seguido leyendo" : "\(current) días seguidos leyendo"
        let bestText = best == 1 ? "1 día" : "\(best) días"
        return "Racha: \(currentText) · récord: \(bestText)"
    }
}
#endif
