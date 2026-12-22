// Einstiegspunkt der SwiftUI-Oberfläche.
import SwiftUI

#if EULER_GUI
@main
struct EulerZiegelApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate
    @State private var viewModel = ScanViewModel()
    @State private var storeViewModel = StoreViewModel(defaults: .standard)

    var body: some Scene {
        WindowGroup {
            AppNavigationView(viewModel: viewModel, storeViewModel: storeViewModel)
                .onAppear {
                    appDelegate.scan = viewModel
                    appDelegate.storage = storeViewModel
                }
        }
        .commands { AppCommands() }
    }
}

/// Fragt beim Beenden nach, wenn ein Scan ohne Ablage ungesicherte Ergebnisse hat.
final class AppDelegate: NSObject, NSApplicationDelegate {
    weak var scan: ScanViewModel?
    weak var storage: StoreViewModel?

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let scan, let storage, scan.hasUnsavedResults else { return .terminateNow }
        let canSave = storage.store != nil && !scan.isScanning && !storage.isLoading && !storage.isSaving
        let alert = NSAlert()
        alert.messageText = String(localized: "Ungesicherte Ergebnisse sichern?")
        alert.informativeText = canSave
            ? String(localized: "Der letzte Scan ist noch nicht in der Datenbank gesichert.")
            : String(localized: "Der letzte Scan ist noch nicht gesichert. Zum Sichern zuerst eine Datenbank öffnen.")
        if canSave { alert.addButton(withTitle: String(localized: "Sichern")) }
        alert.addButton(withTitle: String(localized: "Nicht sichern"))
        alert.addButton(withTitle: String(localized: "Abbrechen"))
        var response = alert.runModal()
        // Ohne „Sichern“ verschieben sich die Antworten um eine Schaltfläche.
        if !canSave { response = NSApplication.ModalResponse(rawValue: response.rawValue + 1) }
        switch response {
        case .alertFirstButtonReturn:
            Task {
                await scan.save(to: storage)
                sender.reply(toApplicationShouldTerminate: !scan.hasUnsavedResults)
            }
            return .terminateLater
        case .alertSecondButtonReturn:
            return .terminateNow
        default:
            return .terminateCancel
        }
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
///
/// Die Befehle wirken auf das aktive Fenster, weil Modus und Auswahl je Fenster gelten.
struct AppCommands: Commands {
    @FocusedValue(\.windowCommands) private var window

    var body: some Commands {
        CommandGroup(after: .newItem) {
            let storage = window?.run.storage
            let blocked = storage == nil || storage?.isLoading == true || storage?.isSaving == true
                || window?.run.scan.calibration.isMeasuring == true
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

/// Bereiche der App in der Reihenfolge der Seitenleiste.
enum AppDestination: Hashable, CaseIterable {
    case scan
    case series
    case runs
    case bricks
    case stats

    var label: Label<Text, Image> {
        switch self {
        case .scan:
            Label("Scan", systemImage: "magnifyingglass")
        case .series:
            Label("Reihen", systemImage: "tablecells")
        case .runs:
            Label("Läufe", systemImage: "clock.arrow.circlepath")
        case .bricks:
            Label("Ziegel", systemImage: "cube")
        case .stats:
            Label("DB-Stats", systemImage: "chart.bar")
        }
    }
}

/// Jedes Fenster verwaltet seine Auswahl und verwendet die gemeinsamen Ansichtsmodelle.
private struct AppNavigationView: View {
    let viewModel: ScanViewModel
    let storeViewModel: StoreViewModel
    @State private var selection: AppDestination = .scan
    @State private var mode: ScanMode
    @State private var layout = ScanPaneLayout()

    init(viewModel: ScanViewModel, storeViewModel: StoreViewModel) {
        self.viewModel = viewModel
        self.storeViewModel = storeViewModel
        _mode = State(initialValue: storeViewModel.check?.viewModel.isRunning == true ? .check : .scan)
    }

    var body: some View {
        NavigationSplitView(columnVisibility: .constant(.all)) {
            List(AppDestination.allCases, id: \.self, selection: $selection) { destination in
                destination.label
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if viewModel.calibration.isMeasuring {
                    Button("Messung stoppen", systemImage: "stop.fill") { viewModel.calibration.stop() }
                        .controlSize(.small)
                        .padding(8)
                } else if viewModel.isScanning || storeViewModel.check?.viewModel.isRunning == true {
                    Button {
                        mode = viewModel.isScanning ? .scan : .check
                        selection = .scan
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
                    .disabled(viewModel.calibration.isMeasuring)
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 180, max: 300)
            .toolbar(removing: .sidebarToggle)
        } detail: {
            switch selection {
            case .scan:
                ScanView(viewModel: viewModel, storeViewModel: storeViewModel, mode: $mode, layout: $layout)
            case .series:
                SeriesListView(viewModel: storeViewModel, scan: viewModel) { series in
                    mode.select(.check, scan: viewModel, storage: storeViewModel, series: series)
                    if mode == .check && storeViewModel.check?.series.id == series.id { selection = .scan }
                }
            case .runs:
                RunsListView(viewModel: storeViewModel)
            case .bricks:
                BricksListView(viewModel: storeViewModel)
            case .stats:
                StatsView(viewModel: storeViewModel)
            }
        }
        .onChange(of: storeViewModel.store.map(ObjectIdentifier.init)) {
            viewModel.storesResults = false
            mode = .scan
        }
        .onChange(of: storeViewModel.check == nil) {
            if storeViewModel.check == nil { mode = .scan }
        }
        .focusedSceneValue(\.windowCommands, WindowCommands(
            run: RunTarget(scan: viewModel, storage: storeViewModel, mode: mode),
            showScan: { selection = .scan }
        ))
        .frame(minWidth: 960, idealWidth: 1320, minHeight: 620, idealHeight: 960)
    }
}
#endif
