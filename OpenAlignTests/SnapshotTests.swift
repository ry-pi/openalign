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
        XCTAssertEqual(WearMath.cardDuration(stats.remaining), "1hrs 39mins")
        XCTAssertEqual(WearMath.minutes(stats.worn) + WearMath.minutes(stats.remaining), 1320)
        XCTAssertEqual(WearMath.cardDuration(stats.out), "2hrs 28mins")
        XCTAssertTrue(stats.over)
        XCTAssertEqual(WearMath.cardDuration(abs(stats.budgetLeft)), "28mins")
        XCTAssertEqual(WearMath.clock(stats.session), "01:50:03")
        let days = WearMath.chartDays(now: now, calendar: calendar)
        let wears = days.map { WearMath.worn(sessions: document.sessions, day: $0, now: now, calendar: calendar) }
        let average = wears.reduce(0, +) / 7
        XCTAssertEqual(WearMath.shortDuration(average), "21h 40m")
        XCTAssertEqual(AlignDates.home(now, language: "en", calendar: calendar), "SUNDAY, DEC 13")
        XCTAssertGreaterThanOrEqual(Double(wears[5]) / Double(WearMath.day), 20.0 / 24.0)
        XCTAssertGreaterThanOrEqual(Double(wears[6]) / Double(WearMath.day), 20.0 / 24.0)
        let tray = try XCTUnwrap(document.trays.last)
        XCTAssertEqual(Int((WearMath.trayProgress(tray: tray, now: now) * 100).rounded()), 59)
        XCTAssertEqual(WearMath.daysLeft(tray: tray, now: now, calendar: calendar), 3)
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
        try render("tray", height: 1400, model: model(wearing)) {
            RootView(tab: .tray)
        }
        try render("openalign-tray", height: 1400, model: model(wearing)) {
            RootView(tab: .tray)
        }
        try render("day-detail", height: 852, model: model(wearing)) {
            RootView(tab: .history, historyDay: day)
        }
        try render("onboarding", height: 852, model: model(onboarding)) {
            RootView()
        }
        try render("settings", height: nil, model: model(wearing)) {
            RootView(tab: .settings)
        }
        try render("openalign-settings", height: nil, model: model(wearing)) {
            RootView(tab: .settings)
        }

        let modern = model(wearing, style: .modern)
        let modernOut = model(out, style: .modern)
        try render("modern-home-wearing", height: 852, model: modern) {
            RootView()
        }
        try render("modern-home-out", height: 852, model: modernOut) {
            RootView()
        }
        try render("modern-history", height: 852, model: modern) {
            RootView(tab: .history)
        }
        try render("modern-tray", height: 1400, model: modern) {
            RootView(tab: .tray)
        }
        try render("modern-settings", height: 852, model: modern) {
            RootView(tab: .settings)
        }
        try render("modern-day-detail", height: 852, model: modern) {
            RootView(tab: .history, historyDay: day)
        }

        let oled = model(wearing, style: .modern, appearance: .oled)
        let light = model(wearing, style: .modern, appearance: .light)
        try render("modern-home-oled", height: 852, model: oled, scheme: .dark) {
            RootView()
        }
        try render("modern-home-light", height: 852, model: light, scheme: .light) {
            RootView()
        }
        try render("modern-tray-light", height: 1400, model: light, scheme: .light) {
            RootView(tab: .tray)
        }
        try render("modern-settings-light", height: 852, model: light, scheme: .light) {
            RootView(tab: .settings)
        }
    }

    private func model(_ document: AlignDocument, style: UIStyle = .openalign, appearance: AppearanceMode? = nil) -> AppModel {
        let resolved = appearance ?? (style == .modern ? .dark : .oled)
        return AppModel(previewDocument: document, now: now, calendar: calendar, uiStyle: style, appearance: resolved)
    }

    private func snapshotBackground(_ model: AppModel) -> Color {
        if model.appearance == .light { return Color(red: 242 / 255, green: 242 / 255, blue: 247 / 255) }
        if model.isModern && model.appearance == .dark {
            return Color(red: 18 / 255, green: 18 / 255, blue: 20 / 255)
        }
        return .black
    }

    private func loadExport() throws -> AlignDocument {
        let url = try XCTUnwrap(Bundle(for: SnapshotTests.self).url(forResource: "aligntrack-export", withExtension: "json"))
        return try AlignDocument.parse(Data(contentsOf: url))
    }

    private func render<V: View>(_ name: String, height: CGFloat?, model: AppModel, scheme: ColorScheme = .dark, @ViewBuilder content: () -> V) throws {
        let context = AlignContext(now: now, calendar: calendar)
        let measured: CGFloat
        if let height {
            measured = height
        } else {
            let probe = content()
                .environmentObject(model)
                .environment(\.alignContext, context)
                .environment(\.colorScheme, scheme)
                .environment(\.openAlignAppearance, model.appearance)
                .environment(\.openAlignModern, model.isModern)
                .environment(\.snapshotExpanded, true)
                .frame(width: 393)
            let host = UIHostingController(rootView: probe)
            host.view.bounds.size.width = 393
            measured = min(4000, max(400, host.sizeThatFits(in: CGSize(width: 393, height: 8000)).height))
        }
        let view = content()
            .environmentObject(model)
            .environment(\.alignContext, context)
            .environment(\.colorScheme, scheme)
            .environment(\.openAlignAppearance, model.appearance)
            .environment(\.openAlignModern, model.isModern)
            .environment(\.snapshotExpanded, true)
            .preferredColorScheme(scheme)
            .safeAreaPadding(.top, height == nil ? 0 : 59)
            .safeAreaPadding(.bottom, height == nil ? 0 : 34)
            .frame(width: 393, height: measured, alignment: .top)
            .background(snapshotBackground(model))
        let image = try XCTUnwrap(renderWindow(view, size: CGSize(width: 393, height: measured), scheme: scheme), "render failed for \(name)")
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

    private func renderWindow<V: View>(_ view: V, size: CGSize, scheme: ColorScheme) -> UIImage? {
        let style: UIUserInterfaceStyle = scheme == .light ? .light : .dark
        let host = UIHostingController(rootView: view)
        host.overrideUserInterfaceStyle = style
        host.view.frame = CGRect(origin: .zero, size: size)
        host.view.bounds = CGRect(origin: .zero, size: size)
        host.view.backgroundColor = style == .light ? UIColor(white: 0.95, alpha: 1) : .black
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let window = scene.map(UIWindow.init(windowScene:)) ?? UIWindow(frame: host.view.frame)
        window.frame = CGRect(origin: .zero, size: size)
        window.overrideUserInterfaceStyle = style
        window.rootViewController = host
        window.makeKeyAndVisible()
        host.view.setNeedsLayout()
        host.view.layoutIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let image = renderer.image { _ in
            host.view.drawHierarchy(in: CGRect(origin: .zero, size: size), afterScreenUpdates: true)
        }
        window.isHidden = true
        return image
    }
}
