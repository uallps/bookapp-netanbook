#if Recordatorio
import Foundation

// O5 · Recordatorio de lectura (característica original). Solo se compila con
// `--traits Recordatorio`.
//
// Relación con el libro: ninguna. O5 no guarda datos de los libros, solo su
// configuración (la hora del aviso y el último día en que se pospuso), así que
// no tiene nada que borrar cuando se elimina un libro.

/// Configuración del recordatorio diario.
struct ReadingReminder: Codable, Equatable, Sendable {
    /// Hora del aviso (0–23) y minuto (0–59).
    var hour: Int
    var minute: Int
    /// Día en que se pulsó «Ahora no»: ese día ya no se vuelve a avisar.
    var dismissedDay: Date?

    init(hour: Int = 21, minute: Int = 0, dismissedDay: Date? = nil) {
        self.hour = hour
        self.minute = minute
        self.dismissedDay = dismissedDay
    }

    /// Si una hora es válida.
    static func isValidTime(hour: Int, minute: Int) -> Bool {
        (0...23).contains(hour) && (0...59).contains(minute)
    }

    /// Lee una hora escrita como «21:30», «9:05» o «21» (en punto).
    /// Devuelve `nil` si no es una hora válida.
    static func parseTime(_ text: String) -> (hour: Int, minute: Int)? {
        let parts = text.trimmingCharacters(in: .whitespaces).split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 1 || parts.count == 2,
              let hour = Int(parts[0]),
              let minute = parts.count == 2 ? Int(parts[1]) : 0,
              isValidTime(hour: hour, minute: minute) else { return nil }
        return (hour, minute)
    }

    /// La hora como texto: «21:00».
    var timeText: String {
        let minuteText = minute < 10 ? "0\(minute)" : "\(minute)"
        return "\(hour):\(minuteText)"
    }

    /// Momento del aviso en el mismo día que `date`.
    func reminderDate(onSameDayAs date: Date, calendar: Calendar) -> Date {
        calendar.startOfDay(for: date).addingTimeInterval(TimeInterval(hour * 3600 + minute * 60))
    }

    /// Si hay que mostrar el aviso «Hoy toca leer»: ya ha pasado la hora de hoy,
    /// hoy no se ha pospuesto y hoy no se ha leído (eso solo se sabe con la Racha,
    /// que mira las sesiones de O1; sin ella, `readToday` es siempre `false`).
    func isDue(now: Date, readToday: Bool, calendar: Calendar) -> Bool {
        guard !readToday else { return false }
        if let dismissedDay, calendar.isDate(dismissedDay, inSameDayAs: now) { return false }
        return now >= reminderDate(onSameDayAs: now, calendar: calendar)
    }
}
#endif
