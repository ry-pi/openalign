import XCTest
import SwiftUI
import UIKit
@testable import OpenAlign

@MainActor
final class SnapshotTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_797_220_203)
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: -5 * 3600)!
        return calendar
    }

    func testExportMomentMatchesReferenceScreen() throws {
        let document = try loadExport()
        let stats = WearMath.today(document, now: now, calendar: calendar)
        XCTAssertEqual(WearMath.cardDuration(stats.worn), "20hrs 21mins")
        XCTAssertEqual(WearMath.cardDuration(stats.remaining), "1hrs 38mins")
        XCTAssertEqual(WearMath.cardDuration(stats.out), "2hrs 28mins")
        XCTAssertTrue(stats.over)
        XCTAssertEqual(WearMath.cardDuration(abs(stats.budgetLeft)), "28mins")
        XCTAssertEqual(WearMath.clock(stats.session), "01:50:03")
        let days = WearMath.chartDays(now: now, calendar: calendar)
        let wears = days.map { WearMath.worn(sessions: document.sessions, day: $0, now: now, calendar: calendar) }
        let average = wears.reduce(0, +) / 7
        XCTAssertEqual(WearMath.shortDuration(average), "21h 40m")
        XCTAssertEqual(AlignDates.home(now, language: "en", calendar: calendar), "SUNDAY, DEC 13")
        let tray = try XCTUnwrap(document.trays.last)
        XCTAssertEqual(Int((WearMath.trayProgress(tray: tray, now: now) * 100).rounded()), 59)
        XCTAssertEqual(WearMath.daysLeft(tray: tray, now: now), 3)
    }

    func testRenderScreens() throws {
        let wearing = try loadExport()
        var out = wearing
        AlignMutations.takeOut(&out, now: now)
        let day = calendar.startOfDay(for: now)
        var onboarding = wearing
        onboarding.onboardingCompleted = false

        try render("home-wearing", height: 852, model: model(wearing)) {
            RootView()
        }
        try render("home-out", height: 852, model: model(out)) {
            RootView()
        }
        try render("history", height: 852, model: model(wearing)) {
            RootView(tab: .history)
        }
        try render("tray", height: 852, model: model(wearing)) {
            RootView(tab: .tray)
        }
        try render("day-detail", height: 852, model: model(wearing)) {
            RootView(tab: .history, historyDay: day)
        }
        try render("onboarding", height: 852, model: model(onboarding)) {
            RootView()
        }
        try render("settings", height: nil, model: model(wearing)) {
            SettingsView()
                .environment(\.snapshotExpanded, true)
        }
    }

    private func model(_ document: AlignDocument) -> AppModel {
        AppModel(previewDocument: document, now: now, calendar: calendar)
    }

    private func loadExport() throws -> AlignDocument {
        let url = try XCTUnwrap(Bundle(for: SnapshotTests.self).url(forResource: "aligntrack-export", withExtension: "json"))
        return try AlignDocument.parse(Data(contentsOf: url))
    }

    private func render<V: View>(_ name: String, height: CGFloat?, model: AppModel, @ViewBuilder content: () -> V) throws {
        let context = AlignContext(now: now, calendar: calendar)
        let base = content()
            .environmentObject(model)
            .environment(\.alignContext, context)
            .environment(\.colorScheme, .dark)
            .preferredColorScheme(.dark)
            .safeAreaPadding(.top, 59)
            .safeAreaPadding(.bottom, height == nil ? 0 : 34)
            .frame(width: 393, height: height, alignment: .top)
            .background(Color.black)
        let measured: CGFloat
        if let height {
            measured = height
        } else {
            let host = UIHostingController(rootView: base.fixedSize(horizontal: false, vertical: true))
            measured = min(4000, host.sizeThatFits(in: CGSize(width: 393, height: 8000)).height)
        }
        let view = content()
            .environmentObject(model)
            .environment(\.alignContext, context)
            .environment(\.colorScheme, .dark)
            .preferredColorScheme(.dark)
            .safeAreaPadding(.top, 59)
            .safeAreaPadding(.bottom, height == nil ? 0 : 34)
            .frame(width: 393, height: max(measured, 200), alignment: .top)
            .background(Color.black)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        renderer.isOpaque = true
        let image = try XCTUnwrap(renderer.uiImage, "ImageRenderer returned nil for \(name)")
        let data = try XCTUnwrap(image.pngData(), "PNG encode failed for \(name)")
        XCTAssertGreaterThan(data.count, 8_000, "\(name) looks blank")
        XCTAssertEqual(image.size.width, 393, accuracy: 1)
        var folders = [
            FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("openalign-snapshots", isDirectory: true)
        ]
        if let shared = ProcessInfo.processInfo.environment["SIMULATOR_SHARED_RESOURCES_DIRECTORY"], !shared.isEmpty {
            folders.append(URL(fileURLWithPath: shared).appendingPathComponent("openalign-snapshots", isDirectory: true))
        }
        for folder in folders {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let url = folder.appendingPathComponent("\(name).png")
            try data.write(to: url)
            print("SNAPSHOT \(name) \(url.path) \(image.size.width)x\(image.size.height) @\(image.scale) bytes \(data.count)")
        }
        let attachment = XCTAttachment(image: image)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
