#if ImportarExportar
import Foundation

/// Acceso a los ficheros CSV. No es persistencia de la app: los libros los sigue
/// guardando el Core; el CSV solo se lee o se escribe cuando el usuario lo pide.
protocol CSVFileStore {
    /// Fichero que corresponde a lo que ha escrito el usuario.
    func url(for path: String) -> URL
    func exists(_ url: URL) -> Bool
    func read(_ url: URL) throws -> Data
    func write(_ data: Data, to url: URL) throws
}

/// Ficheros del disco. Un nombre sin carpeta está en Documentos.
final class DiskCSVFileStore: CSVFileStore {
    private let documents: URL

    init() {
        documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    func url(for path: String) -> URL {
        if path.contains("/") || path.contains("\\") {
            return URL(fileURLWithPath: path)
        }
        return documents.appendingPathComponent(path)
    }

    func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    func read(_ url: URL) throws -> Data {
#if canImport(UniformTypeIdentifiers)
        // En macOS e iOS, el fichero elegido en el panel solo se puede leer
        // mientras se tiene abierto su acceso.
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
#endif
        return try Data(contentsOf: url)
    }

    /// Escritura atómica: si falla a mitad, el fichero anterior sigue entero.
    func write(_ data: Data, to url: URL) throws {
        // Documentos no existe en todos los sistemas (por ejemplo, un Linux
        // mínimo). Otra carpeta no se crea: sería una ruta mal escrita.
        if url.deletingLastPathComponent().path == documents.path {
            try FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
        }
        try data.write(to: url, options: .atomic)
    }
}

/// Ficheros en memoria para pruebas y vistas previas: no toca el disco.
final class MockCSVFileStore: CSVFileStore {
    /// Contenido de cada fichero, por su nombre.
    var files: [String: Data]
    /// Si no es `nil`, leer y escribir lanzan este error.
    var error: Error?
    /// Veces que se ha escrito un fichero.
    private(set) var writeCount = 0

    init(files: [String: Data] = [:]) {
        self.files = files
    }

    func url(for path: String) -> URL {
        URL(fileURLWithPath: path)
    }

    func exists(_ url: URL) -> Bool {
        files[url.lastPathComponent] != nil
    }

    func read(_ url: URL) throws -> Data {
        if let error { throw error }
        guard let data = files[url.lastPathComponent] else { throw CocoaError(.fileReadNoSuchFile) }
        return data
    }

    func write(_ data: Data, to url: URL) throws {
        if let error { throw error }
        files[url.lastPathComponent] = data
        writeCount += 1
    }
}
#endif
