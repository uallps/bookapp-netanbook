#if Racha
import Foundation
import XCTest
@testable import Netanbook

/// Pruebas de la Racha de O5: días seguidos con alguna sesión de O1 terminada,
/// y cómo cambia el aviso cuando hoy ya se ha leído (Racha requires O1).
/// Los métodos son `async` porque XCTest en Windows no ejecuta los métodos
/// síncronos de una clase `@MainActor`.
@MainActor
final class ReadingStreakTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    /// Una fecha de noviembre de 2026 (UTC).
    private func date(day: Int, hour: Int = 20) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour))!
    }

    private func streak(_ days: [Int], today: Int) -> ReadingStreak {
        ReadingStreak(readingDates: days.map { date(day: $0) }, today: date(day: today, hour: 22), calendar: calendar)
    }

    func testSinSesionesNoHayRacha() async {
        let result = streak([], today: 27)
        XCTAssertEqual(result.current, 0)
        XCTAssertEqual(result.best, 0)
        XCTAssertFalse(result.readToday)
    }

    func testCuentaLosDiasSeguidosHastaHoy() async {
        let result = streak([25, 26, 27], today: 27)
        XCTAssertEqual(result.current, 3)
        XCTAssertTrue(result.readToday)
    }

    func testSiHoyAunNoSeHaLeidoLaRachaSigueDesdeAyer() async {
        let result = streak([25, 26], today: 27)
        XCTAssertEqual(result.current, 2)
        XCTAssertFalse(result.readToday)
    }

    func testUnDiaSinLeerCortaLaRachaPeroNoElRecord() async {
        let result = streak([10, 11, 12, 13, 20, 26, 27], today: 27)
        XCTAssertEqual(result.current, 2)
        XCTAssertEqual(result.best, 4)
    }

    func testVariasSesionesElMismoDiaCuentanComoUnDia() async {
        let dates = [date(day: 27, hour: 8), date(day: 27, hour: 13), date(day: 27, hour: 21)]
        let result = ReadingStreak(readingDates: dates, today: date(day: 27, hour: 22), calendar: calendar)
        XCTAssertEqual(result.current, 1)
        XCTAssertEqual(result.text, "Racha: 1 día seguido leyendo · récord: 1 día")
    }

    /// Con la Racha, terminar una sesión hoy quita el aviso y sube la racha.
    func testTerminarUnaSesionHoyQuitaElAvisoYSubeLaRacha() async {
        let now = date(day: 27, hour: 22)
        let config = AppConfig(defaults: UserDefaults(suiteName: "ReadingStreakTests-\(UUID().uuidString)")!)
        let book = Book(title: "Dune")
        let progress = ProgressPlugin(
            config: config, viewModel: ReadingProgressViewModel(storage: MockReadingProgressStorage()))
        let sessions = ReadingSessionsPlugin(
            config: config, progress: progress,
            viewModel: ReadingSessionsViewModel(storage: MockReadingSessionsStorage(), now: { now }))
        let reminder = ReadingReminderPlugin(
            config: config, sessions: sessions,
            viewModel: ReadingReminderViewModel(storage: MockReadingReminderStorage(), now: { now }, calendar: calendar))

        XCTAssertTrue(reminder.isDue, "Son las 22:00 y hoy no se ha leído")
        XCTAssertEqual(reminder.streak?.current, 0)

        sessions.startSession(bookID: book.id)
        sessions.stopSession(bookID: book.id, atPage: 15)

        XCTAssertFalse(reminder.isDue)
        XCTAssertEqual(reminder.streak?.current, 1)
        XCTAssertEqual(reminder.streak?.readToday, true)
    }
}
#endif
