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

    /// La fila y el detalle solo salen con el ajuste encendido; la cabecera, nunca.
    func testLaFilaYElDetalleSoloSalenConSuAjusteEncendido() async {
        let (config, clear) = makeConfig()
        defer { clear() }
        let registry = PluginRegistry()
        registry.register(LoansPlugin(config: config, viewModel: BookLoansViewModel(storage: MockBookLoansStorage())))
        let book = Book(title: "Dune")
        let library = LibraryContext(books: [book], addBook: { _, _ in nil })

        XCTAssertTrue(registry.bookRowViews(for: book).isEmpty)
        XCTAssertTrue(registry.bookDetailViews(for: book).isEmpty)
        config.showLoans = true

        XCTAssertEqual(registry.bookRowViews(for: book).map(\.id), ["O2 · Préstamos"])
        XCTAssertEqual(registry.bookDetailViews(for: book).map(\.id), ["O2 · Préstamos"])
        XCTAssertTrue(registry.libraryHeaderViews(library: library).isEmpty)
        XCTAssertEqual(registry.settingsViews().map(\.id), ["O2 · Préstamos"])
    }

    /// En la fila: a quién está prestado y, si ya pasó el día de devolución, que ha vencido.
    func testTextoDeLaFilaDeUnLibroPrestado() async {
        let now = Date()
        let onTime = BookLoan(bookID: UUID(), borrowerName: "Ana", loanDate: now,
                              dueDate: now.addingTimeInterval(3 * 86_400))
        let late = BookLoan(bookID: UUID(), borrowerName: "Luis",
                            loanDate: now.addingTimeInterval(-10 * 86_400),
                            dueDate: now.addingTimeInterval(-2 * 86_400))

        XCTAssertEqual(LoansPlugin.rowText(for: onTime, at: now), "Prestado a Ana")
        XCTAssertEqual(LoansPlugin.rowText(for: late, at: now), "Prestado a Luis · ¡vencido!")
    }
}
#endif
