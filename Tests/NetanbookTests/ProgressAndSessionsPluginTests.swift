#if SesionesLectura
import Foundation
import XCTest
@testable import Netanbook

/// Pruebas de F1 y O1 como plugins: borran sus datos al borrar un libro, sus
/// vistas siguen a su ajuste y O1 usa F1 (O1 requires F1). Todo en memoria.
/// Los métodos son `async` porque XCTest en Windows no ejecuta los métodos
/// síncronos de una clase `@MainActor`.
@MainActor
final class ProgressAndSessionsPluginTests: XCTestCase {
    private let book = Book(title: "Dune")
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    private struct Plugins {
        let config: AppConfig
        let progress: ProgressPlugin
        let sessions: ReadingSessionsPlugin
        let registry: PluginRegistry
    }

    /// F1 con 100 páginas y la página 20, O1 sin sesiones, y los dos registrados.
    private func makePlugins() -> Plugins {
        let config = AppConfig(defaults: UserDefaults(suiteName: "ProgressAndSessionsPluginTests-\(UUID().uuidString)")!)
        let progressStorage = MockReadingProgressStorage(progress: [
            ReadingProgress(bookID: book.id, totalPages: 100, currentPage: 20),
        ])
        let progress = ProgressPlugin(config: config, viewModel: ReadingProgressViewModel(storage: progressStorage))
        let sessionsViewModel = ReadingSessionsViewModel(storage: MockReadingSessionsStorage(), now: { self.start })
        let sessions = ReadingSessionsPlugin(config: config, progress: progress, viewModel: sessionsViewModel)
        let registry = PluginRegistry()
        registry.register(progress)
        registry.register(sessions)
        return Plugins(config: config, progress: progress, sessions: sessions, registry: registry)
    }

    // MARK: - F1

    func testF1AportaFilaYDetalleSoloConSuAjusteEncendido() async {
        let plugins = makePlugins()

        XCTAssertTrue(plugins.registry.bookRowViews(for: book).isEmpty)
        XCTAssertEqual(plugins.registry.settingsViews().map(\.id), ["F1 · Progreso", "O1 · Sesiones de lectura"])

        plugins.config.showProgress = true

        XCTAssertEqual(plugins.registry.bookRowViews(for: book).map(\.id), ["F1 · Progreso"])
        XCTAssertEqual(plugins.registry.bookDetailViews(for: book).map(\.id), ["F1 · Progreso"])
    }

    func testAlBorrarElLibroSeBorraSuProgreso() async {
        let plugins = makePlugins()

        plugins.registry.notifyBookWillBeDeleted(book)

        XCTAssertNil(plugins.progress.progress(for: book.id))
    }

    // MARK: - O1 requires F1

    func testLaSesionEmpiezaEnLaPaginaDeF1YAlTerminarLaActualiza() async {
        let plugins = makePlugins()

        XCTAssertTrue(plugins.sessions.startSession(bookID: book.id))
        XCTAssertEqual(plugins.sessions.viewModel.activeSession(for: book.id)?.startPage, 20)

        XCTAssertTrue(plugins.sessions.stopSession(bookID: book.id, atPage: 45))

        XCTAssertEqual(plugins.progress.progress(for: book.id)?.currentPage, 45)
        XCTAssertEqual(plugins.progress.progress(for: book.id)?.totalPages, 100)
        XCTAssertEqual(plugins.sessions.finishedSessionDates, [start])
    }

    func testNoSePuedeTerminarPasandoDelTotalDeF1() async {
        let plugins = makePlugins()
        plugins.sessions.startSession(bookID: book.id)

        XCTAssertFalse(plugins.sessions.stopSession(bookID: book.id, atPage: 150))

        XCTAssertNotNil(plugins.sessions.viewModel.activeSession(for: book.id), "La sesión sigue en curso")
        XCTAssertEqual(plugins.progress.progress(for: book.id)?.currentPage, 20, "F1 no cambia")
    }

    func testO1SoloAportaElDetalleConSuAjusteEncendido() async {
        let plugins = makePlugins()

        plugins.config.showReadingSessions = true

        XCTAssertEqual(plugins.registry.bookDetailViews(for: book).map(\.id), ["O1 · Sesiones de lectura"])
        XCTAssertTrue(plugins.registry.bookRowViews(for: book).isEmpty, "O1 no tiene nada en la fila")
    }

    func testAlBorrarElLibroSeBorranSusSesiones() async {
        let plugins = makePlugins()
        plugins.sessions.startSession(bookID: book.id)
        plugins.sessions.stopSession(bookID: book.id, atPage: 30)

        plugins.registry.notifyBookWillBeDeleted(book)

        XCTAssertTrue(plugins.sessions.viewModel.history(for: book.id).isEmpty)
        XCTAssertTrue(plugins.sessions.finishedSessionDates.isEmpty)
    }
}
#endif
