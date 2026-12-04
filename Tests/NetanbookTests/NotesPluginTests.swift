#if Notas
import Foundation
import XCTest
@testable import Netanbook

/// Pruebas de F2 como plugin. Cada prueba usa su propio `PluginRegistry` (no el
/// de la app), un almacenamiento en memoria y una configuración con su propio
/// `UserDefaults`: no se toca ningún fichero ni los ajustes de la app.
@MainActor
final class NotesPluginTests: XCTestCase {
    /// Configuración con su propio `UserDefaults`, para no cambiar los ajustes
    /// de la app. `clear` borra ese dominio al terminar la prueba.
    private func makeConfig() -> (config: AppConfig, clear: () -> Void) {
        let suite = "NotesPluginTests-\(UUID().uuidString)"
        let config = AppConfig(defaults: UserDefaults(suiteName: suite)!)
        return (config, { UserDefaults().removePersistentDomain(forName: suite) })
    }

    /// El núcleo no sabe que hay notas: al borrar el libro avisa al registro, y
    /// el registro avisa al plugin, que borra las notas de ese libro y solo esas.
    func testAlBorrarElLibroEnElListadoSeBorranSusNotas() async {
        let (config, clear) = makeConfig()
        defer { clear() }
        let registry = PluginRegistry()
        let notes = BookNotesViewModel(storage: MockBookNotesStorage())
        let plugin = NotesPlugin(config: config, viewModel: notes)
        registry.register(plugin)
        let library = BookListViewModel(storageProvider: MockBookStorageProvider(), registry: registry)
        await library.loadBooks()
        let dune = library.addBook(title: "Dune")!
        let emma = library.addBook(title: "Emma")!
        XCTAssertTrue(plugin.notesData(for: dune.id).add(.quote, "El miedo mata la mente", 8))
        XCTAssertTrue(plugin.notesData(for: emma.id).add(.note, "Releer el final", nil))

        library.removeBook(id: dune.id)

        XCTAssertTrue(notes.notes(for: dune.id).isEmpty)
        XCTAssertEqual(notes.notes(for: emma.id).map(\.text), ["Releer el final"])
    }

    /// Las closures que recibe la sección del detalle leen y cambian las notas
    /// de ese libro.
    func testLaSeccionDelDetalleEditaYBorraLasNotasDeSuLibro() async {
        let (config, clear) = makeConfig()
        defer { clear() }
        let notes = BookNotesViewModel(storage: MockBookNotesStorage())
        let plugin = NotesPlugin(config: config, viewModel: notes)
        let data = plugin.notesData(for: UUID())

        XCTAssertTrue(data.add(.note, "Primera idea", nil))
        let id = data.notes()[0].id
        XCTAssertTrue(data.update(id, .quote, "Cita corregida", 21))
        XCTAssertEqual(data.notes().map(\.text), ["Cita corregida"])
        XCTAssertEqual(data.notes().first?.page, 21)

        data.remove(id)
        XCTAssertTrue(data.notes().isEmpty)
    }

    /// Solo aporta el detalle y su ajuste, y el detalle solo con el ajuste encendido.
    func testElDetalleSoloSaleConSuAjusteEncendido() async {
        let (config, clear) = makeConfig()
        defer { clear() }
        let registry = PluginRegistry()
        registry.register(NotesPlugin(config: config, viewModel: BookNotesViewModel(storage: MockBookNotesStorage())))
        let book = Book(title: "Dune")
        let library = LibraryContext(books: [book], addBook: { _, _ in nil })

        XCTAssertTrue(registry.bookDetailViews(for: book).isEmpty)
        config.showNotes = true

        XCTAssertEqual(registry.bookDetailViews(for: book).map(\.id), ["F2 · Notas y citas"])
        XCTAssertTrue(registry.bookRowViews(for: book).isEmpty)
        XCTAssertTrue(registry.libraryHeaderViews(library: library).isEmpty)
        XCTAssertEqual(registry.settingsViews().map(\.id), ["F2 · Notas y citas"])
    }
}
#endif
