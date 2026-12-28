// Einstiegspunkt der SwiftUI-Oberfläche.
import SwiftUI
import EulerZiegelCore

#if EULER_GUI
@main
struct EulerZiegelApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        WindowGroup {
            AppWindow(appDelegate: appDelegate)
        }
        .commands { AppCommands() }
    }
}

/// Ein Fenster mit eigenem Scan, eigener Datenbank und eigener Prüfung.
///
/// Jedes Fenster rechnet unabhängig. Schließt es während eines Laufs, hält es ihn kooperativ
/// an; Gesichertes bleibt gültig.
private struct AppWindow: View {
    let appDelegate: AppDelegate
    @State private var viewModel = ScanViewModel()
    @State private var storeViewModel = StoreViewModel(defaults: .standard)

    /// Debug-Builds tönen die ganze App orange, damit sie beim Testen sofort von Release
    /// unterscheidbar sind; Release behält die Systemakzentfarbe.
    private static var tint: Color? {
        #if DEBUG
        .orange
        #else
        nil
        #endif
    }

    var body: some View {
        AppNavigationView(viewModel: viewModel, storeViewModel: storeViewModel)
            .tint(Self.tint)
            .onAppear { appDelegate.register(scan: viewModel, storage: storeViewModel) }
            .onDisappear {
                if viewModel.isScanning { viewModel.stop() }
                if storeViewModel.check?.viewModel.isRunning == true { storeViewModel.check?.viewModel.stop() }
                appDelegate.unregister(scan: viewModel)
            }
    }
}

/// Fragt beim Beenden nach, wenn Fenster ungesicherte Scan-Ergebnisse haben.
final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Modelle der offenen Fenster; schwach gehalten, damit geschlossene Fenster freigegeben werden.
    private struct Window {
        weak var scan: ScanViewModel?
        weak var storage: StoreViewModel?
    }
    private var windows: [Window] = []

    @MainActor
    func register(scan: ScanViewModel, storage: StoreViewModel) {
        windows.removeAll { $0.scan == nil || $0.scan === scan }
        windows.append(Window(scan: scan, storage: storage))
    }

    @MainActor
    func unregister(scan: ScanViewModel) {
        windows.removeAll { $0.scan == nil || $0.scan === scan }
    }

    @MainActor
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        let unsaved = windows.compactMap { window -> (ScanViewModel, StoreViewModel)? in
            guard let scan = window.scan, let storage = window.storage, scan.hasUnsavedResults else { return nil }
            return (scan, storage)
        }
        guard !unsaved.isEmpty else { return .terminateNow }
        // Sichern nur anbieten, wenn jedes betroffene Fenster eine freie Datenbank hat.
        let canSave = unsaved.allSatisfy { scan, storage in
            storage.store != nil && !scan.isScanning && !storage.isLoading && !storage.isSaving
        }
        let alert = NSAlert()
        alert.messageText = String(localized: "Ungesicherte Ergebnisse sichern?")
        if unsaved.count == 1 {
            alert.informativeText = canSave
                ? String(localized: "Der letzte Scan ist noch nicht in der Datenbank gesichert.")
                : String(localized: "Der letzte Scan ist noch nicht gesichert. Zum Sichern zuerst eine Datenbank öffnen.")
        } else {
            alert.informativeText = canSave
                ? String(localized: "In \(unsaved.count) Fenstern ist der letzte Scan noch nicht gesichert.")
                : String(localized: "In \(unsaved.count) Fenstern ist der letzte Scan noch nicht gesichert. Zum Sichern braucht jedes Fenster eine geöffnete Datenbank.")
        }
        if canSave { alert.addButton(withTitle: String(localized: "Sichern")) }
        alert.addButton(withTitle: String(localized: "Nicht sichern"))
        alert.addButton(withTitle: String(localized: "Abbrechen"))
        var response = alert.runModal()
        // Ohne „Sichern“ verschieben sich die Antworten um eine Schaltfläche.
        if !canSave { response = NSApplication.ModalResponse(rawValue: response.rawValue + 1) }
        switch response {
        case .alertFirstButtonReturn:
            Task {
                for (scan, storage) in unsaved { await scan.save(to: storage) }
                sender.reply(toApplicationShouldTerminate: unsaved.allSatisfy { !$0.0.hasUnsavedResults })
            }
            return .terminateLater
        case .alertSecondButtonReturn:
            return .terminateNow
        default:
            return .terminateCancel
        }
    }
}

/// Standard-Info-Fenster; unter der App-Version stehen Core-Version und Git-Stand wie bei
/// `eulerziegel --version`, darunter die Build-Konfiguration.
enum AboutPanel {
    /// Zusatztext, z. B. „Core 0.20.0 (26)“, darunter „v0.28.0“ und „Debug“.
    static var credits: String {
        String(localized: "Core \(EulerCore.version)") + (EulerCore.gitRevision.map { "\n\($0)" } ?? "")
            + "\n" + configuration
    }

    private static var configuration: String {
        #if DEBUG
        "Debug"
        #else
        "Release"
        #endif
    }

    @MainActor static func show() {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let text = NSAttributedString(string: credits, attributes: [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
            .foregroundColor: NSColor.secondaryLabelColor,
            .paragraphStyle: paragraph,
        ])
        NSApp.orderFrontStandardAboutPanel(options: [.credits: text])
    }
}

/// Befehle des aktiven Fensters für die Menüleiste.
struct WindowCommands {
    let run: RunTarget
    /// Wechselt im Fenster zur Scanansicht, damit ein gestarteter Lauf sichtbar ist.
    let showScan: () -> Void
}

extension FocusedValues {
    @Entry var windowCommands: WindowCommands?
}

/// Menüleiste: Ablagebefehle im Menü „Ablage“ des Systems, Laufsteuerung im Menü „Lauf“.
/// Das Menü „Hilfe“ enthält nur die Befehlssuche des Systems; einen Hilfe-Katalog gibt es nicht.
/// Das App-Menü richtet die Befehlszeile ein oder entfernt sie (`CommandLinePanels`).
///
/// Die Befehle wirken auf das aktive Fenster, weil Modus und Auswahl je Fenster gelten.
struct AppCommands: Commands {
    @FocusedValue(\.windowCommands) private var window

    var body: some Commands {
        CommandGroup(replacing: .appInfo) {
            Button("Über EulerZiegelApp") { AboutPanel.show() }
        }
        CommandGroup(after: .appSettings) {
            Button("Befehlszeile einrichten…") { CommandLinePanels.install() }
            Button("Befehlszeile entfernen…") { CommandLinePanels.uninstall() }
        }
        CommandGroup(replacing: .help) {}
        CommandGroup(after: .newItem) {
            let storage = window?.run.storage
            let blocked = storage == nil || storage?.isLoading == true || storage?.isSaving == true
            Divider()
            Button("Neue Datenbank…") { storage.map(StorePanels.create) }
                .keyboardShortcut("n", modifiers: [.command, .shift])
                .disabled(blocked)
            Button("Datenbank öffnen…") { storage.map(StorePanels.open) }
                .keyboardShortcut("o")
                .disabled(blocked)
            Menu("Zuletzt geöffnet") {
                ForEach(storage?.recentStoreURLs ?? [], id: \.self) { url in
                    Button(url.lastPathComponent) { Task { await storage?.openRecent(url) } }
                        .help(url.path)
                }
                Divider()
                Button("Liste löschen") { storage?.clearRecentStores() }
                    .disabled(storage?.recentStoreURLs.isEmpty != false)
            }
            .disabled(blocked || storage?.recentStoreURLs.isEmpty != false)
            Button("Datenbank sichern…") { storage.map(StorePanels.backup) }
                .disabled(storage?.store == nil || storage?.isLoading == true || storage?.isBackingUp == true)
            Button("Datenbank schließen") { storage?.close() }
                .disabled(blocked || storage?.store == nil)
        }
        CommandGroup(replacing: .saveItem) {
            let run = window?.run
            Button("Sichern") { run?.save() }
                .keyboardShortcut("s")
                .disabled(run?.canSave != true)
            Button("Ergebnisse verwerfen") { run?.scan.discardUnsavedResults() }
                .disabled(run?.scan.hasUnsavedResults != true || run?.scan.isScanning == true
                          || run?.storage.isSaving == true)
        }
        CommandMenu("Lauf") {
            let run = window?.run
            let running = run?.running == true
            Button(run?.request == nil ? "Scan starten" : "Prüfung starten") {
                window?.showScan()
                run?.start()
            }
            .keyboardShortcut("r")
            .disabled(running || run?.canStart != true)
            Button("Scan erweitern") {
                window?.showScan()
                run?.scan.extend()
            }
            .disabled(run?.request != nil || run?.scan.canExtend != true || run?.storage.isSaving == true)
            Button("Pause/Fortsetzen") { run?.togglePause() }
                .keyboardShortcut("p", modifiers: [.command, .option])
                .disabled(!running)
            Button("Stop") { run?.stop() }
                .keyboardShortcut(".")
                .disabled(!running)
        }
    }
}

/// Ansichten der Datenbank im gleichnamigen Abschnitt der Seitenleiste.
enum StoreDestination: Hashable, CaseIterable {
    case series
    case runs
    case bricks
    case stats

    var label: Label<Text, Image> {
        switch self {
        case .series:
            Label("Reihen", systemImage: "tablecells")
        case .runs:
            Label("Läufe", systemImage: "clock.arrow.circlepath")
        case .bricks:
            Label("Ziegel", systemImage: "cube")
        case .stats:
            Label("Statistik", systemImage: "chart.bar")
        }
    }
}

/// Eintrag der Seitenleiste: ein Bereich von Scan oder Prüfung oder eine Datenbankansicht.
enum SidebarItem: Hashable {
    case pane(ScanMode, ScanPane)
    case store(StoreDestination)
}

/// Jedes Fenster verwaltet seine Auswahl mit den Ansichtsmodellen seines `AppWindow`.
///
/// Die Seitenleiste wählt mehrfach: Einträge unter „Scan“ bzw. „Prüfung“ öffnen die
/// zugehörigen Bereiche der Laufansicht (⌘-Klick für mehrere), ein Datenbankeintrag
/// ersetzt die Laufansicht.
private struct AppNavigationView: View {
    let viewModel: ScanViewModel
    let storeViewModel: StoreViewModel
    /// Gewählte Datenbankansicht; nil zeigt die Laufansicht.
    @State private var storeDestination: StoreDestination?
    @State private var mode: ScanMode
    @State private var layout = ScanPaneLayout()

    init(viewModel: ScanViewModel, storeViewModel: StoreViewModel) {
        self.viewModel = viewModel
        self.storeViewModel = storeViewModel
        _mode = State(initialValue: storeViewModel.check?.viewModel.isRunning == true ? .check : .scan)
    }

    private var target: RunTarget { RunTarget(scan: viewModel, storage: storeViewModel, mode: mode) }

    /// Angezeigter Modus; eine laufende Arbeit hat Vorrang vor dem gewählten.
    private var shownMode: ScanMode { target.request == nil ? .scan : .check }

    private var sidebarSelection: Binding<Set<SidebarItem>> {
        Binding(get: {
            if let storeDestination { return [.store(storeDestination)] }
            let shown = shownMode
            return Set(panes(shown).filter(layout.isOpen).map { .pane(shown, $0) })
        }, set: select)
    }

    /// Übernimmt eine Auswahl der Seitenleiste. Neu gewählte Einträge bestimmen den Abschnitt;
    /// ein abgelehnter Moduswechsel (z. B. während eines Laufs) lässt die Auswahl unverändert.
    /// Wechselt in den Scan, übernimmt dort Reihe oder Lauf und zeigt Profil oder Fehlermeldung.
    /// - Parameter adopt: Übernahme in das Scanprofil; gelingt sie nicht, nennt der Scan den Grund.
    private func continueInScan(_ adopt: () -> Bool) {
        mode.select(.scan, scan: viewModel, storage: storeViewModel)
        guard mode == .scan else { return }
        if adopt(), !layout.isOpen(.profile) { layout.toggle(.profile) }
        storeDestination = nil
    }

    /// Wechselt zur Prüfung der vom Lauf geprüften Reihe und übernimmt seine Einstellungen.
    private func continueCheck(_ run: SearchRun) {
        guard let series = storeViewModel.series.first(where: { $0.name == run.checkedSeries }) else {
            storeViewModel.errorMessage = String(localized: "Reihe \(run.checkedSeries ?? "–") ist nicht mehr vorhanden.")
            return
        }
        mode.select(.check, scan: viewModel, storage: storeViewModel, series: series)
        guard mode == .check, let check = storeViewModel.check, check.series.id == series.id else { return }
        if check.viewModel.continueRun(run, series: series, storage: storeViewModel), !layout.isOpen(.profile) {
            layout.toggle(.profile)
        }
        storeDestination = nil
    }

    private func select(_ items: Set<SidebarItem>) {
        let added = items.subtracting(sidebarSelection.wrappedValue)
        var addedModes: [ScanMode] = []
        for item in added {
            switch item {
            case .store(let destination):
                storeDestination = destination
                return
            case .pane(let mode, _):
                addedModes.append(mode)
            }
        }
        // Eine reine Abwahl in der Datenbank lässt deren Ansicht stehen.
        if addedModes.isEmpty && storeDestination != nil { return }
        let wanted = addedModes.first { $0 != shownMode } ?? shownMode
        if wanted != shownMode {
            mode.select(wanted, scan: viewModel, storage: storeViewModel)
            guard shownMode == wanted else { return }
        }
        storeDestination = nil
        layout.show(Set(items.compactMap { item in
            if case .pane(wanted, let pane) = item { pane } else { nil }
        }))
    }

    /// Bereiche eines Abschnitts der Seitenleiste; „Filterstatistik“ nur mit eingeschalteter Filterstatistik.
    private func panes(_ section: ScanMode) -> [ScanPane] {
        let check = section == .check ? storeViewModel.check?.viewModel : nil
        return ScanPane.panes(checking: section == .check, filterStatistics: FilterStatisticsPane.isShown(scan: viewModel, check: check))
    }

    /// Bereiche, deren Moduswechsel gerade nicht möglich wäre, bleiben unwählbar.
    private func blocked(_ section: ScanMode) -> Bool {
        guard section != shownMode else { return false }
        switch section {
        case .scan: return target.running
        case .check: return viewModel.isScanning || storeViewModel.isLoading || storeViewModel.checkableSeries.isEmpty
        }
    }

    private func paneRows(_ section: ScanMode) -> some View {
        ForEach(panes(section), id: \.self) { pane in
            Label(pane.title(checking: section == .check), systemImage: pane.systemImage(checking: section == .check))
                .tag(SidebarItem.pane(section, pane))
                .selectionDisabled(blocked(section))
                .disabled(blocked(section))
        }
    }

    var body: some View {
        NavigationSplitView(columnVisibility: .constant(.all)) {
            List(selection: sidebarSelection) {
                Section("Scan") { paneRows(.scan) }
                Section("Prüfung") { paneRows(.check) }
                Section("Datenbank") {
                    ForEach(StoreDestination.allCases, id: \.self) { destination in
                        destination.label.tag(SidebarItem.store(destination))
                            .selectionDisabled(storeViewModel.store == nil)
                            .disabled(storeViewModel.store == nil)
                    }
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if viewModel.isScanning || storeViewModel.check?.viewModel.isRunning == true {
                    Button {
                        mode = viewModel.isScanning ? .scan : .check
                        storeDestination = nil
                    } label: {
                        HStack(spacing: 6) {
                            ProgressView().controlSize(.small)
                            Text(viewModel.isScanning ? "Scan läuft" : "Prüfung läuft")
                                .font(.subheadline.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("Zum laufenden Vorgang wechseln")
                    Divider()
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                StoreControls(viewModel: storeViewModel)
            }
            .toolbar(removing: .sidebarToggle)
            // Muss nach `.toolbar(removing:)` stehen, sonst gilt das Systemminimum von 140.
            .navigationSplitViewColumnWidth(min: 220, ideal: 230, max: 300)
        } detail: {
            switch storeDestination {
            case nil:
                ScanView(viewModel: viewModel, storeViewModel: storeViewModel, mode: mode, layout: $layout)
            case .series:
                SeriesListView(viewModel: storeViewModel, scan: viewModel) { series in
                    mode.select(.check, scan: viewModel, storage: storeViewModel, series: series)
                    if mode == .check && storeViewModel.check?.series.id == series.id { storeDestination = nil }
                } continueScan: { series in
                    // Der Profilname kommt wie bei `--continue` aus dem jüngsten Suchlauf der Reihe.
                    let name = try? storeViewModel.store?.latestSearchProfileName(series: series)
                    continueInScan { viewModel.continueSeries(series, profileName: name ?? nil) }
                }
            case .runs:
                RunsListView(viewModel: storeViewModel,
                             canContinue: !viewModel.isScanning && storeViewModel.check?.viewModel.isRunning != true) { run in
                    continueInScan { viewModel.continueRun(run) }
                } repeatRun: { run in
                    continueInScan { viewModel.repeatRun(run) }
                } continueCheck: { run in
                    continueCheck(run)
                }
            case .bricks:
                BricksListView(viewModel: storeViewModel)
            case .stats:
                StatsView(viewModel: storeViewModel)
            }
        }
        .onChange(of: storeViewModel.store.map(ObjectIdentifier.init)) {
            viewModel.storesResults = false
            mode = .scan
            // Ohne Datenbank gibt es keine Datenbankansicht; zurück zur Laufansicht.
            if storeViewModel.store == nil { storeDestination = nil }
        }
        .onChange(of: storeViewModel.check == nil) {
            if storeViewModel.check == nil { mode = .scan }
        }
        .focusedSceneValue(\.windowCommands, WindowCommands(
            run: target,
            showScan: { storeDestination = nil }
        ))
        .frame(minWidth: 960, idealWidth: 1320, minHeight: 620, idealHeight: 960)
    }
}
#endif
