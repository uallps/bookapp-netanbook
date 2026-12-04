#if ImportarExportar
import Foundation
import Observation

/// ViewModel de O7 · Exportar e importar CSV.
///
/// No conoce el ViewModel del listado: recibe los libros que hay y, para
/// importar, una closure que los añade.
@Observable
final class CSVTransferViewModel {
    /// Resultado de la última acción; decide el mensaje que ve el usuario.
    enum Status: Equatable {
        case idle
        case exported(count: Int)
        case imported(added: Int, duplicates: Int, withoutTitle: Int)
        case emptyLibrary
        case notCSV
        /// El fichero ya existe: pulsar Exportar otra vez lo sustituye.
        case confirmOverwrite
        case writeFailed
        case fileNotFound
        case readFailed
        case notRecognized
    }

    /// Nombre que se propone al exportar.
    static let defaultFilename = "netanbook-biblioteca.csv"

    /// Fichero que escribe el usuario (Linux y Windows). La vista lo edita directamente.
    var path: String

    private(set) var status: Status = .idle

    /// Fichero que se sustituirá si se vuelve a pulsar Exportar.
    @ObservationIgnored private var overwriteCandidate: URL?
    @ObservationIgnored private let store: CSVFileStore

    init(store: CSVFileStore = DiskCSVFileStore()) {
        self.store = store
        path = Self.defaultFilename
    }

    /// Texto que explica el estado actual.
    var message: String {
        switch status {
        case .idle:
            return "Admite el CSV de Netanbook y el de Goodreads"
        case .exported(let count):
            return "Libros exportados: \(count)"
        case .imported(let added, let duplicates, let withoutTitle):
            var parts = ["Libros importados: \(added)"]
            if duplicates > 0 { parts.append("ya estaban: \(duplicates)") }
            if withoutTitle > 0 { parts.append("sin título: \(withoutTitle)") }
            return parts.joined(separator: " · ")
        case .emptyLibrary: return "No hay libros que exportar"
        case .notCSV: return "El nombre del fichero tiene que acabar en .csv"
        case .confirmOverwrite: return "El fichero ya existe: pulsa Exportar otra vez para sustituirlo"
        case .writeFailed: return "No se ha podido escribir el fichero"
        case .fileNotFound: return "No se encuentra el fichero"
        case .readFailed: return "No se ha podido leer el fichero"
        case .notRecognized: return "No es un CSV de Netanbook ni de Goodreads"
        }
    }

    // MARK: - Exportar

    /// Escribe los libros en el fichero de `path`. Si ya existe, no lo toca
    /// hasta que se pulsa Exportar por segunda vez con el mismo fichero: así no
    /// se pierde, por ejemplo, el CSV de Goodreads que se iba a importar.
    /// Devuelve `true` si se ha escrito.
    @discardableResult
    func exportBooks(_ books: [Book]) -> Bool {
        let confirmed = overwriteCandidate
        overwriteCandidate = nil
        guard !books.isEmpty else {
            status = .emptyLibrary
            return false
        }
        let url = store.url(for: cleanPath)
        // Evita sustituir otro fichero de la app, como netanbook-libros.json.
        guard url.pathExtension.lowercased() == "csv" else {
            status = .notCSV
            return false
        }
        if store.exists(url) && confirmed != url {
            overwriteCandidate = url
            status = .confirmOverwrite
            return false
        }
        do {
            try store.write(BookCSV.data(for: books), to: url)
            status = .exported(count: books.count)
            return true
        } catch {
            print("No se ha exportado el CSV: \(error)")
            status = .writeFailed
            return false
        }
    }

    /// Resultado de exportar con el panel del sistema (macOS e iOS), que
    /// escribe el fichero él mismo.
    func exportDidFinish(count: Int, succeeded: Bool) {
        status = succeeded ? .exported(count: count) : .writeFailed
    }

    // MARK: - Importar

    /// Importa el fichero de `path`.
    func importBooks(existing: [Book], add: ([Book]) -> Int) {
        importBooks(from: store.url(for: cleanPath), existing: existing, add: add)
    }

    /// Importa un fichero concreto. Añade sus libros con su estado, menos los
    /// que ya están en la biblioteca o repetidos en el fichero (mismo título y
    /// autor). No modifica los libros que ya hay. `add` añade los libros y
    /// devuelve cuántos ha añadido.
    func importBooks(from url: URL, existing: [Book], add: ([Book]) -> Int) {
        overwriteCandidate = nil
        let data: Data
        do {
            data = try store.read(url)
        } catch {
            print("No se ha leído el CSV: \(error)")
            // Se mira después de fallar, y no antes de leer, porque en macOS e
            // iOS un fichero elegido en el panel no se ve hasta abrir su acceso.
            status = store.exists(url) ? .readFailed : .fileNotFound
            return
        }
        guard let parsed = try? BookCSV.parse(data) else {
            status = .notRecognized
            return
        }

        var known = Set(existing.map { key(title: $0.title, author: $0.author) })
        var newBooks: [Book] = []
        for record in parsed.records {
            let isNew = known.insert(key(title: record.title, author: record.author)).inserted
            guard isNew else { continue }
            newBooks.append(Book(
                title: record.title,
                author: record.author,
                status: record.status(in: parsed.format)
            ))
        }
        let added = newBooks.isEmpty ? 0 : add(newBooks)
        status = .imported(
            added: added,
            duplicates: parsed.records.count - newBooks.count,
            withoutTitle: parsed.rowsWithoutTitle
        )
    }

    /// El panel del sistema no ha podido dar el fichero.
    func importDidFail() {
        status = .readFailed
    }

    // MARK: - Auxiliares

    /// Dos libros son el mismo si coinciden en título y autor, sin contar
    /// mayúsculas, tildes ni espacios de más.
    private func key(title: String, author: String?) -> [String] {
        [title.csvNormalized, (author ?? "").csvNormalized]
    }

    /// Ruta sin espacios en los extremos ni las comillas que pone Windows en
    /// «Copiar como ruta de acceso».
    private var cleanPath: String {
        path.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "\""))
    }
}
#endif
