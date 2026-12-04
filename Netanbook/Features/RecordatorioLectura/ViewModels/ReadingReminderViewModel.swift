#if Recordatorio
import Foundation
import Observation

/// ViewModel de O5 · Recordatorio de lectura.
///
/// Guarda la hora del aviso y el día en que se pospuso. No sabe nada de los
/// libros ni de las sesiones: si hoy se ha leído se lo dice quien lo usa (el
/// plugin, con la Racha).
@Observable
final class ReadingReminderViewModel {
    /// La configuración. Solo este ViewModel puede modificarla.
    private(set) var reminder: ReadingReminder

    @ObservationIgnored private let storage: ReadingReminderStorage
    /// Reloj: en la app es la hora actual; en las pruebas, una hora fija.
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored let calendar: Calendar

    /// Carga la configuración guardada. Si aún no hay nada guardado, avisa a las 21:00.
    init(
        storage: ReadingReminderStorage = JSONReadingReminderStorage(),
        now: @escaping () -> Date = { Date() },
        calendar: Calendar = .current
    ) {
        self.storage = storage
        self.now = now
        self.calendar = calendar
        reminder = (try? storage.loadReminder()) ?? ReadingReminder()
    }

    /// La hora actual según el reloj del ViewModel.
    func currentDate() -> Date { now() }

    /// La hora del aviso como texto: «21:00».
    var timeText: String { reminder.timeText }

    /// Si hay que mostrar «Hoy toca leer» ahora.
    func isDue(readToday: Bool) -> Bool {
        reminder.isDue(now: now(), readToday: readToday, calendar: calendar)
    }

    /// Cambia la hora del aviso. Devuelve `false` y no cambia nada si no es válida.
    @discardableResult
    func setTime(hour: Int, minute: Int) -> Bool {
        guard ReadingReminder.isValidTime(hour: hour, minute: minute) else { return false }
        guard reminder.hour != hour || reminder.minute != minute else { return true }
        reminder.hour = hour
        reminder.minute = minute
        // Con una hora nueva, el aviso vuelve a contar desde hoy.
        reminder.dismissedDay = nil
        save()
        return true
    }

    /// Cambia la hora del aviso a partir de un texto («21:30» o «21»).
    @discardableResult
    func setTime(text: String) -> Bool {
        guard let time = ReadingReminder.parseTime(text) else { return false }
        return setTime(hour: time.hour, minute: time.minute)
    }

    // MARK: - Campo de la hora en Ajustes

    /// Lo que se está escribiendo en el campo de la hora. Vive aquí, y no en un
    /// `@State` de la vista, para que la vista de Ajustes no tenga estado.
    var timeDraft = ""
    /// Resultado del último «Guardar hora».
    private(set) var timeMessage: String?

    /// Guarda la hora escrita en `timeDraft`. Si es válida, vacía el campo;
    /// si no, lo deja como está y avisa.
    func saveTimeDraft() {
        if setTime(text: timeDraft) {
            timeDraft = ""
            timeMessage = "Aviso a las \(timeText)"
        } else {
            timeMessage = "Escribe una hora válida, por ejemplo 21:30"
        }
    }

    /// «Ahora no»: no se vuelve a avisar hasta mañana.
    func dismissForToday() {
        let today = calendar.startOfDay(for: now())
        guard reminder.dismissedDay != today else { return }
        reminder.dismissedDay = today
        save()
    }

    private func save() {
        do {
            try storage.saveReminder(reminder)
        } catch {
            print("No se ha guardado el recordatorio: \(error)")
        }
    }
}
#endif
