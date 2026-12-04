#if ListaDeseos
import Foundation
import XCTest
@testable import Netanbook

/// Pruebas de O6 · Lista de deseos con `MockWishlistStorage`: no se toca ningún fichero.
/// Los métodos son `async` porque XCTest en Windows no ejecuta los métodos
/// síncronos de una clase `@MainActor`.
@MainActor
final class WishlistViewModelTests: XCTestCase {
    func testSinNadaGuardadoEmpiezaConLosDeseosDeEjemplo() async {
        let viewModel = WishlistViewModel(storage: NothingSavedWishlistStorage())

        XCTAssertEqual(viewModel.items.map(\.title), ["Rayuela", "La sombra del viento"])
        XCTAssertTrue(viewModel.fulfilled.isEmpty)
    }

    func testApuntarUnLibroLoGuarda() async {
        let storage = MockWishlistStorage()
        let viewModel = WishlistViewModel(storage: storage)

        XCTAssertEqual(viewModel.add(title: "  Rayuela ", author: "  "), .added)

        XCTAssertEqual(viewModel.items.map(\.title), ["Rayuela"])
        XCTAssertNil(viewModel.items.first?.author, "Un autor en blanco se guarda como nil")
        XCTAssertEqual(storage.wishlist.items.count, 1)
        XCTAssertEqual(storage.saveCount, 1)
    }

    func testNoApuntaUnTituloVacio() async {
        let storage = MockWishlistStorage()
        let viewModel = WishlistViewModel(storage: storage)

        XCTAssertEqual(viewModel.add(title: "   ", author: "Anónimo"), .invalidTitle)

        XCTAssertTrue(viewModel.items.isEmpty)
        XCTAssertEqual(storage.saveCount, 0)
    }

    func testNoApuntaDosVecesElMismoLibro() async {
        let storage = MockWishlistStorage()
        let viewModel = WishlistViewModel(storage: storage)
        viewModel.add(title: "La sombra del viento")

        XCTAssertEqual(viewModel.add(title: "  LA SOMBRA   del viento "), .alreadyWished)

        XCTAssertEqual(viewModel.items.count, 1)
        XCTAssertEqual(storage.saveCount, 1)
    }

    func testNoApuntaUnLibroQueYaEstaEnLaBiblioteca() async {
        let viewModel = WishlistViewModel(storage: MockWishlistStorage())

        let result = viewModel.add(title: "cien anos de soledad", libraryTitles: ["Cien años de soledad", "Dune"])

        XCTAssertEqual(result, .alreadyInLibrary)
        XCTAssertTrue(viewModel.items.isEmpty)
    }

    func testLoTengoPasaElDeseoALaBibliotecaYApuntaDeDondeSalio() async {
        let storage = MockWishlistStorage()
        let viewModel = WishlistViewModel(storage: storage)
        let wishedSince = Date(timeIntervalSince1970: 1_700_000_000)
        let now = wishedSince.addingTimeInterval(30 * 86_400)
        viewModel.add(title: "Rayuela", author: "Julio Cortázar", now: wishedSince)
        let bookID = UUID()
        var added: [(title: String, author: String?)] = []

        let result = viewModel.acquire(id: viewModel.items[0].id, addBook: { title, author in
            added.append((title, author))
            return bookID
        }, now: now)

        XCTAssertEqual(result, bookID)
        XCTAssertEqual(added.map { $0.title }, ["Rayuela"])
        XCTAssertEqual(added.first?.author, "Julio Cortázar")
        XCTAssertTrue(viewModel.items.isEmpty)
        XCTAssertEqual(viewModel.fulfillment(for: bookID),
                       WishFulfillment(bookID: bookID, wishedSince: wishedSince, acquiredAt: now))
        XCTAssertEqual(storage.wishlist.fulfilled.count, 1)
    }

    func testSiNoSePuedeDarDeAltaElDeseoSeQuedaEnLaLista() async {
        let storage = MockWishlistStorage()
        let viewModel = WishlistViewModel(storage: storage)
        viewModel.add(title: "Rayuela")

        XCTAssertNil(viewModel.acquire(id: viewModel.items[0].id, addBook: { _, _ in nil }))
        XCTAssertNil(viewModel.acquire(id: UUID(), addBook: { _, _ in UUID() }))

        XCTAssertEqual(viewModel.items.map(\.title), ["Rayuela"])
        XCTAssertTrue(viewModel.fulfilled.isEmpty)
        XCTAssertEqual(storage.saveCount, 1)
    }

    func testQuitarUnDeseo() async {
        let storage = MockWishlistStorage()
        let viewModel = WishlistViewModel(storage: storage)
        viewModel.add(title: "Rayuela")
        viewModel.add(title: "Emma")

        viewModel.remove(id: viewModel.items[0].id)
        viewModel.remove(id: UUID())

        XCTAssertEqual(viewModel.items.map(\.title), ["Emma"])
        XCTAssertEqual(storage.saveCount, 3, "Quitar uno que no existe no guarda")
    }

    func testLaListaSeConservaAlVolverACargar() async {
        let storage = MockWishlistStorage()
        let first = WishlistViewModel(storage: storage)
        first.add(title: "Rayuela")
        first.add(title: "Emma")
        let bookID = first.acquire(id: first.items[1].id, addBook: { _, _ in UUID() })!

        let reopened = WishlistViewModel(storage: storage)

        XCTAssertEqual(reopened.items.map(\.title), ["Rayuela"])
        XCTAssertNotNil(reopened.fulfillment(for: bookID))
    }

    func testOlvidarDeQueDeseoSalioUnLibro() async {
        let storage = MockWishlistStorage()
        let viewModel = WishlistViewModel(storage: storage)
        viewModel.add(title: "Rayuela")
        let bookID = viewModel.acquire(id: viewModel.items[0].id, addBook: { _, _ in UUID() })!
        let saves = storage.saveCount

        viewModel.removeFulfillment(bookID: UUID())
        XCTAssertEqual(storage.saveCount, saves, "Un libro que no salió de la lista no toca el fichero")
        viewModel.removeFulfillment(bookID: bookID)

        XCTAssertNil(viewModel.fulfillment(for: bookID))
        XCTAssertEqual(storage.saveCount, saves + 1)
    }
}

/// O6 como plugin, con el listado del Core y un registro propio (no el de la
/// app). La configuración usa su propio `UserDefaults`: no cambia los ajustes de la app.
@MainActor
final class WishlistPluginTests: XCTestCase {
    private func makeConfig() -> (config: AppConfig, clear: () -> Void) {
        let suite = "WishlistPluginTests-\(UUID().uuidString)"
        let config = AppConfig(defaults: UserDefaults(suiteName: suite)!)
        return (config, { UserDefaults().removePersistentDomain(forName: suite) })
    }

    /// «¡Lo tengo!» da de alta el libro en el listado del Core a través del
    /// `LibraryContext`, sin conocer su ViewModel. Al borrar ese libro, el
    /// registro avisa al plugin y se olvida de qué deseo salió.
    func testElDeseoPasaAlListadoYAlBorrarElLibroSeOlvidaSuOrigen() async {
        let (config, clear) = makeConfig()
        defer { clear() }
        let registry = PluginRegistry()
        let wishlist = WishlistViewModel(storage: MockWishlistStorage())
        let plugin = WishlistPlugin(config: config, viewModel: wishlist)
        registry.register(plugin)
        let library = BookListViewModel(storageProvider: MockBookStorageProvider(), registry: registry)
        await library.loadBooks()
        let context = LibraryContext(books: library.books, addBook: { library.addBook(title: $0, author: $1)?.id })
        let data = plugin.wishlistData(library: context)
        XCTAssertEqual(data.add("Rayuela", "Julio Cortázar"), .added)

        XCTAssertTrue(data.acquire(data.items()[0].id))

        let book = library.books.first { $0.title == "Rayuela" }
        XCTAssertEqual(book?.author, "Julio Cortázar")
        XCTAssertEqual(book?.status, .pending)
        XCTAssertTrue(data.items().isEmpty)
        XCTAssertNotNil(wishlist.fulfillment(for: book!.id))

        library.removeBook(id: book!.id)

        XCTAssertNil(wishlist.fulfillment(for: book!.id))
    }

    /// No deja desear un libro que ya está en la biblioteca.
    func testNoDejaDesearUnLibroDeLaBiblioteca() async {
        let (config, clear) = makeConfig()
        defer { clear() }
        let plugin = WishlistPlugin(config: config, viewModel: WishlistViewModel(storage: MockWishlistStorage()))
        let context = LibraryContext(books: [Book(title: "Dune")], addBook: { _, _ in nil })

        XCTAssertEqual(plugin.wishlistData(library: context).add("dune", nil), .alreadyInLibrary)
    }

    /// Con el ajuste apagado solo aporta su interruptor. Encendido, la cabecera
    /// y el detalle (que solo muestra algo en los libros que salieron de la
    /// lista); la fila, nunca.
    func testHuecosQueAportaSegunSuAjuste() async {
        let (config, clear) = makeConfig()
        defer { clear() }
        let registry = PluginRegistry()
        registry.register(WishlistPlugin(config: config, viewModel: WishlistViewModel(storage: MockWishlistStorage())))
        let book = Book(title: "Rayuela")
        let context = LibraryContext(books: [book], addBook: { _, _ in nil })

        XCTAssertTrue(registry.libraryHeaderViews(library: context).isEmpty)
        XCTAssertTrue(registry.bookDetailViews(for: book).isEmpty)
        config.showWishlist = true

        XCTAssertEqual(registry.libraryHeaderViews(library: context).map(\.id), ["O6 · Lista de deseos"])
        XCTAssertEqual(registry.bookDetailViews(for: book).map(\.id), ["O6 · Lista de deseos"])
        XCTAssertTrue(registry.bookRowViews(for: book).isEmpty)
        XCTAssertEqual(registry.settingsViews().map(\.id), ["O6 · Lista de deseos"])
    }

    func testTextoDelDetalleDeUnLibroQueSalioDeLaLista() async {
        let calendar = Calendar.current
        let since = calendar.date(from: DateComponents(year: 2026, month: 11, day: 13, hour: 12))!
        let acquired = calendar.date(from: DateComponents(year: 2026, month: 12, day: 3, hour: 12))!

        let text = WishlistPlugin.originText(for: WishFulfillment(bookID: UUID(), wishedSince: since, acquiredAt: acquired))

        XCTAssertEqual(text, "De tu lista de deseos: lo querías desde el 13/11/2026 y lo conseguiste el 03/12/2026")
    }
}

/// El formulario de la sección de O6: qué hace cada botón con lo escrito y qué mensaje deja.
@MainActor
final class WishlistFormTests: XCTestCase {
    /// Una lista en memoria con los títulos de una biblioteca y un alta que
    /// siempre funciona (o nunca, con `canAdd: false`).
    private func makeData(library: [String] = [], canAdd: Bool = true) -> (WishlistViewModel, WishlistForLibrary) {
        let viewModel = WishlistViewModel(storage: MockWishlistStorage())
        let data = WishlistForLibrary(
            items: { viewModel.items },
            add: { viewModel.add(title: $0, author: $1, libraryTitles: library) },
            acquire: { viewModel.acquire(id: $0, addBook: { _, _ in canAdd ? UUID() : nil }) != nil },
            remove: { viewModel.remove(id: $0) }
        )
        return (viewModel, data)
    }

    /// Si el libro se apunta, el formulario se vacía; si no, lo escrito se
    /// queda. El mensaje explica cada resultado.
    func testApuntarExplicaElResultadoYSoloVaciaSiSeApunta() async {
        let (viewModel, data) = makeData(library: ["Dune"])
        let form = WishlistForm()

        form.title = "  Rayuela "
        form.author = "Julio Cortázar"
        form.add(with: data)
        XCTAssertEqual(form.title, "")
        XCTAssertEqual(form.author, "")
        XCTAssertEqual(form.message, "«Rayuela» está en tu lista de deseos")
        XCTAssertEqual(viewModel.items.first?.author, "Julio Cortázar")

        form.title = "rayuela"
        form.add(with: data)
        XCTAssertEqual(form.title, "rayuela", "Si no se apunta, lo escrito se queda")
        XCTAssertEqual(form.message, "Ese libro ya está en tu lista de deseos")

        form.title = "Dune"
        form.add(with: data)
        XCTAssertEqual(form.message, "Ese libro ya está en tu biblioteca")

        form.title = "   "
        form.add(with: data)
        XCTAssertEqual(form.message, "Escribe el título del libro que quieres")
        XCTAssertEqual(viewModel.items.count, 1)
    }

    func testLoTengoYQuitarDejanSuMensaje() async {
        let (viewModel, data) = makeData()
        let form = WishlistForm()
        viewModel.add(title: "Rayuela")
        viewModel.add(title: "Emma")

        form.acquire(viewModel.items[0], with: data)
        XCTAssertEqual(form.message, "«Rayuela» ha pasado a tu biblioteca como pendiente")

        form.remove(viewModel.items[0], with: data)
        XCTAssertEqual(form.message, "«Emma» ya no está en tu lista de deseos")
        XCTAssertTrue(viewModel.items.isEmpty)
    }

    func testSiNoSePuedePasarALaBibliotecaLoDice() async {
        let (viewModel, data) = makeData(canAdd: false)
        let form = WishlistForm()
        viewModel.add(title: "Rayuela")

        form.acquire(viewModel.items[0], with: data)

        XCTAssertEqual(form.message, "No se ha podido pasar «Rayuela» a la biblioteca")
        XCTAssertEqual(viewModel.items.map(\.title), ["Rayuela"])
    }
}

/// Almacenamiento sin nada guardado: al leer falla, como el JSON sin fichero.
private final class NothingSavedWishlistStorage: WishlistStorage {
    struct NothingSaved: Error {}

    func loadWishlist() throws -> SavedWishlist { throw NothingSaved() }
    func saveWishlist(_ wishlist: SavedWishlist) throws {}
}
#endif
