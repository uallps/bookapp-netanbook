#if Prestamos
import Foundation
import XCTest
@testable import Netanbook

/// Pruebas de O2 como plugin, igual que las de F2: registro propio,
/// almacenamiento en memoria y una configuración con su propio `UserDefaults`.
@MainActor
final class LoansPluginTests: XCTestCase {
    /// Configuración con su propio `UserDefaults`, para no cambiar los ajustes
    /// de la app. `clear` borra ese dominio al terminar la prueba.
    private func makeConfig() -> (config: AppConfig, clear: () -> Void) {
        let suite = "LoansPluginTests-\(UUID().uuidString)"
        let config = AppConfig(defaults: UserDefaults(suiteName: suite)!)
        return (config, { UserDefaults().removePersistentDomain(forName: suite) })
    }

    /// Al borrar un libro en el listado, el registro avisa al plugin y se borran
    /// su préstamo abierto y su historial; los de otros libros se quedan.
    func testAlBorrarElLibroEnElListadoSeBorranSusPrestamos() async {
        let (config, clear) = makeConfig()
        defer { clear() }
        let registry = PluginRegistry()
        let loans = BookLoansViewModel(storage: MockBookLoansStorage())
        let plugin = LoansPlugin(config: config, viewModel: loans)
        registry.register(plugin)
        let library = BookListViewModel(storageProvider: MockBookStorageProvider(), registry: registry)
        await library.loadBooks()
        let dune = library.addBook(title: "Dune")!
        let emma = library.addBook(title: "Emma")!
        let duneLoans = plugin.loansData(for: dune.id)
        XCTAssertTrue(duneLoans.lend("Ana", 7))
        duneLoans.markReturned(duneLoans.openLoan()!.id)
        XCTAssertTrue(duneLoans.lend("Luis", nil))
        XCTAssertTrue(plugin.loansData(for: emma.id).lend("Marta", 14))

        library.removeBook(id: dune.id)

        XCTAssertNil(loans.openLoan(for: dune.id))
        XCTAssertTrue(loans.history(for: dune.id).isEmpty)
        XCTAssertEqual(loans.openLoan(for: emma.id)?.borrowerName, "Marta")
    }

    /// Solo aporta el detalle y su ajuste, y el detalle solo con el ajuste
    /// encendido. La fila, nunca: así prestar o devolver no redibuja el listado.
    func testElDetalleSoloSaleConSuAjusteEncendido() async {
        let (config, clear) = makeConfig()
        defer { clear() }
        let registry = PluginRegistry()
        registry.register(LoansPlugin(config: config, viewModel: BookLoansViewModel(storage: MockBookLoansStorage())))
        let book = Book(title: "Dune")
        let library = LibraryContext(books: [book], addBook: { _, _ in nil })

        XCTAssertTrue(registry.bookDetailViews(for: book).isEmpty)
        config.showLoans = true

        XCTAssertEqual(registry.bookDetailViews(for: book).map(\.id), ["O2 · Préstamos"])
        XCTAssertTrue(registry.bookRowViews(for: book).isEmpty)
        XCTAssertTrue(registry.libraryHeaderViews(library: library).isEmpty)
        XCTAssertEqual(registry.settingsViews().map(\.id), ["O2 · Préstamos"])
    }
}
#endif
