#if Recordatorio
import Foundation

/// Almacenamiento de la configuración del recordatorio (O5).
///
/// Es de la característica, no del Core: `BookStorageProvider` no sabe que el
/// recordatorio existe. Si O5 no se compila, este fichero queda vacío.
protocol ReadingReminderStorage {
    func loadReminder() throws -> ReadingReminder
    func saveReminder(_ reminder: ReadingReminder) throws
}

/// Guarda la configuración en su propio fichero JSON, junto al de los libros.
final class JSONReadingReminderStorage: ReadingReminderStorage {
    private let fileURL: URL

    init(filename: String = "netanbook-recordatorio.json") {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        fileURL = documents.appendingPathComponent(filename)
    }

    func loadReminder() throws -> ReadingReminder {
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder().decode(ReadingReminder.self, from: data)
    }

    /// Escritura atómica: si la app se cierra a mitad, el fichero anterior sigue entero.
    func saveReminder(_ reminder: ReadingReminder) throws {
        let data = try JSONEncoder().encode(reminder)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: fileURL, options: .atomic)
    }
}

/// Almacenamiento en memoria para pruebas y vistas previas: no toca el disco.
final class MockReadingReminderStorage: ReadingReminderStorage {
    var reminder: ReadingReminder?
    /// Veces que se ha guardado: las pruebas comprueban que no se guarda sin cambios.
    private(set) var saveCount = 0

    init(reminder: ReadingReminder? = nil) {
        self.reminder = reminder
    }

    func loadReminder() throws -> ReadingReminder {
        guard let reminder else { throw CocoaError(.fileNoSuchFile) }
        return reminder
    }

    func saveReminder(_ reminder: ReadingReminder) throws {
        self.reminder = reminder
        saveCount += 1
    }
}
#endif
