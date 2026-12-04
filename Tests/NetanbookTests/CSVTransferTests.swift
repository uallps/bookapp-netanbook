#if ImportarExportar
import Foundation
import XCTest
@testable import Netanbook

/// Pruebas del texto CSV (O7): comillas, separadores y saltos de línea.
/// Los métodos son `async` porque XCTest en Windows no ejecuta los métodos
/// síncronos de una clase `@MainActor`.
@MainActor
final class CSVTextTests: XCTestCase {
    func testEscribirYLeerConservaLosCamposEspeciales() async throws {
        let rows = [
            ["Título", "Autor"],
            ["Uno, dos; tres", "Ana \"la Roja\""],
            ["Dos\r\nlíneas", ""],
        ]

        let decoded = try CSVText.decode(CSVText.encode(rows))

        XCTAssertEqual(decoded, rows)
    }

    func testReconoceElSeparador() async throws {
        let semicolons = try CSVText.decode("a;b\n1,5;2")
        let tabs = try CSVText.decode("a\tb\n1\t2")

        XCTAssertEqual(semicolons, [["a", "b"], ["1,5", "2"]])
        XCTAssertEqual(tabs, [["a", "b"], ["1", "2"]])
    }

    func testIgnoraElBOMYLasLineasEnBlanco() async throws {
        let rows = try CSVText.decode("\u{FEFF}a,b\r\n\r\n1,\r\n\n")
        let empty = try CSVText.decode("")

        XCTAssertEqual(rows, [["a", "b"], ["1", ""]])
        XCTAssertTrue(empty.isEmpty)
    }

    func testLasComillasEnMitadDelCampoSonTexto() async throws {
        let rows = try CSVText.decode("a,b\n=\"0439023483\",x")

        XCTAssertEqual(rows, [["a", "b"], ["=\"0439023483\"", "x"]])
    }

    func testComillasSinCerrarEsUnError() async {
        XCTAssertThrowsError(try CSVText.decode("a,b\n\"uno,dos")) { error in
            XCTAssertEqual(error as? CSVError, .malformed)
        }
    }
}

/// Pruebas de la conversión entre libros y CSV (O7).
@MainActor
final class BookCSVTests: XCTestCase {
    func testExportarEImportarConservaTituloAutorYEstado() async throws {
        let result = try BookCSV.parse(BookCSV.data(for: Book.samples))

        XCTAssertEqual(result.format, .netanbook)
        XCTAssertEqual(result.records.map(\.title), Book.samples.map(\.title))
        XCTAssertEqual(result.records.map(\.author), Book.samples.map(\.author))
        XCTAssertEqual(result.records.map { $0.status(in: .netanbook) }, Book.samples.map(\.status))
        XCTAssertEqual(result.rowsWithoutTitle, 0)
    }

    func testElFicheroEmpiezaConBOMYCabecera() async {
        let data = BookCSV.data(for: [Book(title: "Dune", author: "Frank Herbert", status: .reading)])

        XCTAssertEqual(Array(data.prefix(3)), [0xEF, 0xBB, 0xBF])
        XCTAssertEqual(
            String(decoding: data.dropFirst(3), as: UTF8.self),
            "Título,Autor,Estado\r\nDune,Frank Herbert,Leyendo\r\n"
        )
    }

    func testLeeElCSVDeGoodreads() async throws {
        let csv = #"""
        Book Id,Title,Author,Author l-f,ISBN,My Rating,Bookshelves,Exclusive Shelf
        1,"El nombre del viento (Crónica, #1)",Patrick  Rothfuss,"Rothfuss, Patrick","=""8401337208""",5,,read
        2,Dune,Frank Herbert,"Herbert, Frank","=""""",0,currently-reading,currently-reading
        3,Emma,Jane Austen,"Austen, Jane",,0,to-read,to-read
        4,Ulises,James Joyce,"Joyce, James",,0,abandonados,abandonados
        """#

        let result = try BookCSV.parse(Data(csv.utf8))

        XCTAssertEqual(result.format, .goodreads)
        XCTAssertEqual(
            result.records.map(\.title),
            ["El nombre del viento (Crónica, #1)", "Dune", "Emma", "Ulises"]
        )
        XCTAssertEqual(result.records.first?.author, "Patrick Rothfuss")
        XCTAssertEqual(
            result.records.map { $0.status(in: .goodreads) },
            [.finished, .reading, .pending, .pending]
        )
    }

    func testBastaConElTituloYLasFilasSinTituloSeCuentan() async throws {
        let result = try BookCSV.parse(Data("AUTOR;titulo\nFrank Herbert;Dune\nNadie;  \nCorta\n".utf8))

        XCTAssertEqual(result.records, [CSVBookRecord(title: "Dune", author: "Frank Herbert", statusText: "")])
        XCTAssertEqual(result.records.first?.status(in: .netanbook), .pending)
        XCTAssertEqual(result.rowsWithoutTitle, 2)
    }

    func testLeeUnFicheroGuardadoEnLatin1() async throws {
        let data = "Título;Autor;Estado\nCien años;Gabo;Terminado\n".data(using: .isoLatin1)!

        let result = try BookCSV.parse(data)

        XCTAssertEqual(result.records.map(\.title), ["Cien años"])
        XCTAssertEqual(result.records.first?.status(in: .netanbook), .finished)
    }

    func testUnFicheroQueNoEsUnCSVDeLibrosEsUnError() async {
        for text in ["", "{\"a\": 1}", "fecha,importe\n1,2"] {
            XCTAssertThrowsError(try BookCSV.parse(Data(text.utf8))) { error in
                XCTAssertEqual(error as? CSVError, .unknownHeader)
            }
        }
        XCTAssertThrowsError(try BookCSV.parse(Data([0x50, 0x4B, 0x00, 0x03]))) { error in
            XCTAssertEqual(error as? CSVError, .malformed)
        }
    }
}

/// Pruebas del ViewModel de O7 con ficheros en memoria.
@MainActor
final class CSVTransferViewModelTests: XCTestCase {
    private let filename = "netanbook-biblioteca.csv"

    func testExportarEscribeElFichero() async {
        let store = MockCSVFileStore()
        let viewModel = CSVTransferViewModel(store: store)

        XCTAssertTrue(viewModel.exportBooks(Book.samples))

        XCTAssertEqual(store.files[filename], BookCSV.data(for: Book.samples))
        XCTAssertEqual(viewModel.status, .exported(count: Book.samples.count))
    }

    func testSustituirUnFicheroPideConfirmacion() async {
        let store = MockCSVFileStore(files: [filename: Data("antes".utf8)])
        let viewModel = CSVTransferViewModel(store: store)

        XCTAssertFalse(viewModel.exportBooks(Book.samples))
        XCTAssertEqual(viewModel.status, .confirmOverwrite)
        XCTAssertEqual(store.writeCount, 0)

        XCTAssertTrue(viewModel.exportBooks(Book.samples))
        XCTAssertEqual(store.writeCount, 1)
    }

    func testLaConfirmacionNoValeParaOtroFichero() async {
        let store = MockCSVFileStore(files: ["a.csv": Data(), "b.csv": Data()])
        let viewModel = CSVTransferViewModel(store: store)

        viewModel.path = "a.csv"
        viewModel.exportBooks(Book.samples)
        viewModel.path = "b.csv"

        XCTAssertFalse(viewModel.exportBooks(Book.samples))
        XCTAssertEqual(viewModel.status, .confirmOverwrite)
        XCTAssertEqual(store.writeCount, 0)
    }

    func testNoExportaSinLibrosNiAUnFicheroQueNoSeaCSV() async {
        let store = MockCSVFileStore()
        let viewModel = CSVTransferViewModel(store: store)

        XCTAssertFalse(viewModel.exportBooks([]))
        XCTAssertEqual(viewModel.status, .emptyLibrary)

        viewModel.path = "netanbook-libros.json"
        XCTAssertFalse(viewModel.exportBooks(Book.samples))
        XCTAssertEqual(viewModel.status, .notCSV)
        XCTAssertEqual(store.writeCount, 0)
    }

    func testSiNoSePuedeEscribirSeAvisa() async {
        let store = MockCSVFileStore()
        store.error = DiskFailure()
        let viewModel = CSVTransferViewModel(store: store)

        XCTAssertFalse(viewModel.exportBooks(Book.samples))

        XCTAssertEqual(viewModel.status, .writeFailed)
    }

    func testLaRutaPuedeIrEntreComillas() async {
        let store = MockCSVFileStore()
        let viewModel = CSVTransferViewModel(store: store)
        viewModel.path = " \"libros.csv\" "

        XCTAssertTrue(viewModel.exportBooks(Book.samples))

        XCTAssertNotNil(store.files["libros.csv"])
    }

    func testImportarAnadeLosLibrosNuevosConSuEstado() async {
        let csv = """
        Título,Autor,Estado
        DUNE,frank  herbert,Terminado
        Emma,Jane Austen,Leyendo
        emma,JANE AUSTEN,Pendiente
        ,Alguien,Pendiente
        Dune,Otra persona,Terminado
        """
        let store = MockCSVFileStore(files: [filename: Data(csv.utf8)])
        let viewModel = CSVTransferViewModel(store: store)
        var added: [Book] = []

        viewModel.importBooks(existing: [Book(title: "Dune", author: "Frank Herbert")], add: { books in
            added += books
            return books.count
        })

        XCTAssertEqual(added.map(\.title), ["Emma", "Dune"])
        XCTAssertEqual(added.map(\.status), [.reading, .finished])
        XCTAssertEqual(viewModel.status, .imported(added: 2, duplicates: 2, withoutTitle: 1))
        XCTAssertEqual(viewModel.message, "Libros importados: 2 · ya estaban: 2 · sin título: 1")
    }

    func testImportarLoExportadoNoDuplicaNada() async {
        let store = MockCSVFileStore()
        let viewModel = CSVTransferViewModel(store: store)
        viewModel.exportBooks(Book.samples)
        var calls = 0

        viewModel.importBooks(existing: Book.samples, add: { books in
            calls += 1
            return books.count
        })

        XCTAssertEqual(calls, 0)
        XCTAssertEqual(
            viewModel.status,
            .imported(added: 0, duplicates: Book.samples.count, withoutTitle: 0)
        )
    }

    func testLosFallosAlImportarSeExplicanYNoAnadenNada() async {
        let store = MockCSVFileStore(files: ["mal.csv": Data("hola".utf8)])
        let viewModel = CSVTransferViewModel(store: store)
        var calls = 0
        let add: ([Book]) -> Int = { books in
            calls += 1
            return books.count
        }

        viewModel.path = "no-existe.csv"
        viewModel.importBooks(existing: [], add: add)
        XCTAssertEqual(viewModel.status, .fileNotFound)

        viewModel.path = "mal.csv"
        viewModel.importBooks(existing: [], add: add)
        XCTAssertEqual(viewModel.status, .notRecognized)

        store.error = DiskFailure()
        viewModel.importBooks(existing: [], add: add)
        XCTAssertEqual(viewModel.status, .readFailed)

        XCTAssertEqual(calls, 0)
    }
}

/// O7 como plugin: solo la cabecera y su ajuste, y la cabecera solo con el
/// ajuste encendido.
@MainActor
final class ImportExportPluginTests: XCTestCase {
    func testO7AportaLaCabeceraSoloConSuAjusteEncendido() async {
        let defaults = UserDefaults(suiteName: "ImportExportPluginTests-\(UUID().uuidString)")!
        let config = AppConfig(defaults: defaults)
        let registry = PluginRegistry()
        registry.register(ImportExportPlugin(
            config: config,
            viewModel: CSVTransferViewModel(store: MockCSVFileStore())
        ))
        let book = Book(title: "Dune")
        let library = LibraryContext(books: [book], addBook: { _, _ in nil })

        XCTAssertTrue(registry.libraryHeaderViews(library: library).isEmpty)
        config.showImportExport = true

        XCTAssertEqual(registry.libraryHeaderViews(library: library).count, 1)
        XCTAssertTrue(registry.bookRowViews(for: book).isEmpty)
        XCTAssertTrue(registry.bookDetailViews(for: book).isEmpty)
        XCTAssertEqual(registry.settingsViews().count, 1)
    }
}

/// Error de disco simulado.
private struct DiskFailure: Error {}
#endif
