#if SesionesLectura
import Foundation
import SwiftUI

/// Plugin de O1 · Sesiones de lectura.
///
/// **O1 requires F1**: recibe el plugin de F1 en su `init`. La sesión empieza en
/// la página actual de F1 y, al terminarla, la página final pasa a ser la página
/// actual de F1. Cada característica solo cambia sus propios datos: O1 guarda la
/// sesión y le pide a F1 que actualice su página.
///
/// - Como plugin de **datos**: las sesiones viven en `netanbook-sesiones.json`.
///   Al borrar un libro, el registro le avisa y borra sus sesiones.
/// - Como plugin de **vista**: aporta la sección «Sesiones de lectura» del
///   detalle y su interruptor en Ajustes.
final class ReadingSessionsPlugin: DataPlugin, ViewPlugin {
    let name = "O1 · Sesiones de lectura"

    private let config: AppConfig
    /// F1, del que depende O1.
    private let progress: ProgressPlugin
    /// El ViewModel de O1: dueño de las sesiones.
    let viewModel: ReadingSessionsViewModel

    init(
        config: AppConfig,
        progress: ProgressPlugin,
        viewModel: ReadingSessionsViewModel = ReadingSessionsViewModel()
    ) {
        self.config = config
        self.progress = progress
        self.viewModel = viewModel
    }

    // MARK: - Acciones (las usa la vista y se prueban sin interfaz)

    /// Inicia una sesión desde la página actual de F1 (0 si no tiene progreso).
    @discardableResult
    func startSession(bookID: UUID) -> Bool {
        let page = progress.progress(for: bookID)?.currentPage ?? 0
        return viewModel.start(bookID: bookID, fromPage: page)
    }

    /// Termina la sesión en una página y la pasa a F1. Devuelve `false` y no
    /// cambia nada si la página pasa del total de F1 o es menor que la inicial.
    @discardableResult
    func stopSession(bookID: UUID, atPage page: Int) -> Bool {
        if let total = progress.progress(for: bookID)?.totalPages, page > total {
            return false
        }
        guard viewModel.stop(bookID: bookID, atPage: page) != nil else { return false }
        progress.setCurrentPage(bookID: bookID, page: page)
        return true
    }

    /// Fechas en que se terminó cada sesión, de todos los libros. Las usa la
    /// Racha de O5 para contar los días seguidos leyendo.
    var finishedSessionDates: [Date] {
        viewModel.sessions.compactMap(\.endDate)
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        viewModel.removeSessions(bookID: book.id)
    }

    // MARK: - ViewPlugin

    /// El ajuste «Mostrar sesiones de lectura».
    var isEnabled: Bool { config.showReadingSessions }

    func bookDetailView(for book: Book) -> some View {
        ReadingSessionsView(data: SessionsForBook(
            active: { self.viewModel.activeSession(for: book.id) },
            history: { self.viewModel.history(for: book.id) },
            currentPage: { self.progress.progress(for: book.id)?.currentPage ?? 0 },
            totalPages: { self.progress.progress(for: book.id)?.totalPages },
            start: { self.startSession(bookID: book.id) },
            stop: { self.stopSession(bookID: book.id, atPage: $0) },
            cancel: { self.viewModel.cancel(bookID: book.id) },
            remove: { self.viewModel.removeSession(id: $0) }
        ))
    }

    func settingsView() -> some View {
        Toggle("Mostrar sesiones de lectura", isOn: Binding(
            get: { self.config.showReadingSessions },
            set: { self.config.showReadingSessions = $0 }
        ))
    }
}
#endif
