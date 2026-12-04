#if Recordatorio
import Foundation
import SwiftUI

/// Plugin de O5 · Recordatorio de lectura, con su subfeature opcional Racha.
///
/// Es solo un plugin de vista: no guarda datos de los libros (su configuración
/// va en su propio fichero), así que no es un `DataPlugin` y no tiene nada que
/// borrar al eliminar un libro. Aporta:
/// - la sección «Recordatorio de lectura» en la cabecera del listado;
/// - su interruptor y la hora del aviso en Ajustes.
///
/// **Racha requires O1**: con el trait `Racha`, recibe el plugin de O1 en su
/// `init` y calcula los días seguidos leyendo con sus sesiones. Sin la Racha,
/// O5 funciona solo, sin O1 ni F1.
final class ReadingReminderPlugin: ViewPlugin {
    let name = "O5 · Recordatorio de lectura"

    private let config: AppConfig
    /// El ViewModel de O5: dueño de la configuración del aviso.
    let viewModel: ReadingReminderViewModel
#if Racha
    /// O1, del que depende la Racha.
    private let sessions: ReadingSessionsPlugin

    init(
        config: AppConfig,
        sessions: ReadingSessionsPlugin,
        viewModel: ReadingReminderViewModel = ReadingReminderViewModel()
    ) {
        self.config = config
        self.sessions = sessions
        self.viewModel = viewModel
    }
#else
    init(config: AppConfig, viewModel: ReadingReminderViewModel = ReadingReminderViewModel()) {
        self.config = config
        self.viewModel = viewModel
    }
#endif

    /// La racha de hoy, o `nil` en un producto sin Racha.
    var streak: ReadingStreakValue? {
#if Racha
        ReadingStreak(
            readingDates: sessions.finishedSessionDates,
            today: viewModel.currentDate(),
            calendar: viewModel.calendar
        )
#else
        nil
#endif
    }

    /// Si hay que mostrar «Hoy toca leer». Con la Racha, no se avisa si hoy ya
    /// se ha terminado una sesión.
    var isDue: Bool {
        viewModel.isDue(readToday: streak?.readToday ?? false)
    }

    // MARK: - ViewPlugin

    /// El ajuste «Mostrar recordatorio de lectura».
    var isEnabled: Bool { config.showReminder }

    func libraryHeaderView(library: LibraryContext) -> some View {
        ReadingReminderBannerView(
            isDue: isDue,
            timeText: viewModel.timeText,
            streakText: streak?.text,
            dismiss: { self.viewModel.dismissForToday() }
        )
    }

    func settingsView() -> some View {
        ReadingReminderSettingsView(
            isOn: Binding(
                get: { self.config.showReminder },
                set: { self.config.showReminder = $0 }
            ),
            timeText: viewModel.timeText,
            draft: Binding(
                get: { self.viewModel.timeDraft },
                set: { self.viewModel.timeDraft = $0 }
            ),
            message: viewModel.timeMessage,
            save: { self.viewModel.saveTimeDraft() }
        )
    }
}

#if Racha
/// Con la Racha, el plugin devuelve la racha calculada.
typealias ReadingStreakValue = ReadingStreak
#else
/// Sin la Racha no hay racha: un tipo vacío que nunca tiene valor, para que el
/// plugin se escriba igual en los dos productos.
struct ReadingStreakValue {
    let readToday: Bool
    let text: String
}
#endif
#endif
