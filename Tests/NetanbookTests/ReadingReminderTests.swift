#if Recordatorio
import Foundation
import XCTest
@testable import Netanbook

/// Pruebas de O5 · Recordatorio de lectura con `MockReadingReminderStorage` y un
/// reloj falso: no se toca ningún fichero ni se espera tiempo real.
/// Los métodos son `async` porque XCTest en Windows no ejecuta los métodos
/// síncronos de una clase `@MainActor`.
@MainActor
final class ReadingReminderTests: XCTestCase {
    /// Calendario fijo (UTC) para que las pruebas no dependan del ordenador.
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    final class Clock {
        var now: Date
        init(now: Date) { self.now = now }
    }

    /// Una fecha del 27/11/2026 a la hora indicada (UTC).
    private func date(day: Int = 27, hour: Int, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute))!
    }

    private func makeViewModel(
        at now: Date,
        storage: MockReadingReminderStorage = MockReadingReminderStorage()
    ) -> (ReadingReminderViewModel, Clock) {
        let clock = Clock(now: now)
        let viewModel = ReadingReminderViewModel(storage: storage, now: { clock.now }, calendar: calendar)
        return (viewModel, clock)
    }

    // MARK: - Hora

    func testLeeLaHoraEscrita() async {
        XCTAssertEqual(ReadingReminder.parseTime("21:30")?.hour, 21)
        XCTAssertEqual(ReadingReminder.parseTime("21:30")?.minute, 30)
        XCTAssertEqual(ReadingReminder.parseTime(" 9 ")?.minute, 0)
        XCTAssertNil(ReadingReminder.parseTime("24:00"))
        XCTAssertNil(ReadingReminder.parseTime("21:60"))
        XCTAssertNil(ReadingReminder.parseTime("nueve"))
        XCTAssertNil(ReadingReminder.parseTime(""))
        XCTAssertEqual(ReadingReminder(hour: 9, minute: 5).timeText, "9:05")
    }

    func testCambiarLaHoraLaGuardaYUnaHoraNoValidaNoCambiaNada() async {
        let storage = MockReadingReminderStorage()
        let (viewModel, _) = makeViewModel(at: date(hour: 10), storage: storage)

        XCTAssertTrue(viewModel.setTime(text: "20:15"))
        XCTAssertFalse(viewModel.setTime(text: "25:00"))
        XCTAssertTrue(viewModel.setTime(text: "20:15"), "La misma hora es válida")

        XCTAssertEqual(viewModel.timeText, "20:15")
        XCTAssertEqual(storage.reminder?.hour, 20)
        XCTAssertEqual(storage.saveCount, 1, "Solo se guarda cuando cambia")
    }

    func testGuardarLoEscritoEnAjustes() async {
        let (viewModel, _) = makeViewModel(at: date(hour: 10))

        viewModel.timeDraft = "las nueve"
        viewModel.saveTimeDraft()
        XCTAssertEqual(viewModel.timeDraft, "las nueve", "Si no es válida, no se borra lo escrito")
        XCTAssertEqual(viewModel.timeMessage, "Escribe una hora válida, por ejemplo 21:30")

        viewModel.timeDraft = "9:15"
        viewModel.saveTimeDraft()
        XCTAssertEqual(viewModel.timeDraft, "")
        XCTAssertEqual(viewModel.timeMessage, "Aviso a las 9:15")
    }

    func testSinNadaGuardadoAvisaALas21() async {
        let (viewModel, _) = makeViewModel(at: date(hour: 10))
        XCTAssertEqual(viewModel.timeText, "21:00")
    }

    // MARK: - Aviso

    func testAvisaSoloDespuesDeLaHora() async {
        let (viewModel, clock) = makeViewModel(at: date(hour: 20, minute: 59))

        XCTAssertFalse(viewModel.isDue(readToday: false))
        clock.now = date(hour: 21)
        XCTAssertTrue(viewModel.isDue(readToday: false))
    }

    func testSiHoyYaSeHaLeidoNoAvisa() async {
        let (viewModel, _) = makeViewModel(at: date(hour: 22))
        XCTAssertFalse(viewModel.isDue(readToday: true))
    }

    func testAhoraNoPosponeHastaManana() async {
        let storage = MockReadingReminderStorage()
        let (viewModel, clock) = makeViewModel(at: date(hour: 22), storage: storage)

        viewModel.dismissForToday()
        XCTAssertFalse(viewModel.isDue(readToday: false))

        clock.now = date(day: 28, hour: 21, minute: 30)
        XCTAssertTrue(viewModel.isDue(readToday: false), "Al día siguiente vuelve a avisar")
        XCTAssertNotNil(storage.reminder?.dismissedDay, "El «Ahora no» se guarda")
    }

    func testCambiarLaHoraAnulaElAhoraNo() async {
        let (viewModel, _) = makeViewModel(at: date(hour: 22))
        viewModel.dismissForToday()

        viewModel.setTime(hour: 21, minute: 30)

        XCTAssertTrue(viewModel.isDue(readToday: false))
    }

    func testLaConfiguracionSeConservaAlReiniciar() async {
        let storage = MockReadingReminderStorage()
        let (first, _) = makeViewModel(at: date(hour: 22), storage: storage)
        first.setTime(hour: 7, minute: 45)
        first.dismissForToday()

        let (second, _) = makeViewModel(at: date(hour: 23), storage: storage)

        XCTAssertEqual(second.timeText, "7:45")
        XCTAssertFalse(second.isDue(readToday: false), "Sigue pospuesto hoy")
    }

    // MARK: - Plugin

    func testElPluginSoloAportaCabeceraYAjustes() async {
        let config = AppConfig(defaults: UserDefaults(suiteName: "ReadingReminderTests-\(UUID().uuidString)")!)
        let registry = PluginRegistry()
        registry.register(makePlugin(config: config))
        let book = Book(title: "Dune")
        let library = LibraryContext(books: [book], addBook: { _, _ in nil })

        XCTAssertTrue(registry.libraryHeaderViews(library: library).isEmpty, "Apagado no se ve")
        config.showReminder = true

        XCTAssertEqual(registry.libraryHeaderViews(library: library).map(\.id), ["O5 · Recordatorio de lectura"])
        XCTAssertTrue(registry.bookRowViews(for: book).isEmpty)
        XCTAssertTrue(registry.bookDetailViews(for: book).isEmpty)
        XCTAssertEqual(registry.settingsViews().map(\.id), ["O5 · Recordatorio de lectura"])
    }

    /// El plugin de O5 en este producto: con la Racha necesita O1 (y O1, F1).
    private func makePlugin(config: AppConfig) -> ReadingReminderPlugin {
        let (viewModel, _) = makeViewModel(at: date(hour: 10))
#if Racha
        let progress = ProgressPlugin(
            config: config, viewModel: ReadingProgressViewModel(storage: MockReadingProgressStorage()))
        let sessions = ReadingSessionsPlugin(
            config: config, progress: progress,
            viewModel: ReadingSessionsViewModel(storage: MockReadingSessionsStorage()))
        return ReadingReminderPlugin(config: config, sessions: sessions, viewModel: viewModel)
#else
        return ReadingReminderPlugin(config: config, viewModel: viewModel)
#endif
    }
}
#endif
