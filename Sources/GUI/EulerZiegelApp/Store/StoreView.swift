import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Bereiche der Datenbankansicht in Anzeigereihenfolge.
enum StorePane: StackPane {
    case series, runs, bricks, stats

    var title: LocalizedStringKey {
        switch self {
        case .series: "Reihen"
        case .runs: "Läufe"
        case .bricks: "Ziegel"
        case .stats: "Statistik"
        }
    }

    /// Symbol des Bereichs in der Seitenleiste.
    var systemImage: String {
        switch self {
        case .series: "tablecells"
        case .runs: "clock.arrow.circlepath"
        case .bricks: "cube"
        case .stats: "chart.bar"
        }
    }

    /// Mindesthöhe einer Tabelle über ihren Details (`TableDetails`): Kopf und einige Zeilen.
    static let tableMinimum: CGFloat = 120

    /// Tabellen brauchen Platz für Kopf und einige Zeilen, Reihen und Läufe dazu für ihre Knöpfe.
    var minimum: CGFloat {
        switch self {
        case .series, .runs: 180
        case .bricks: 160
        case .stats: 120
        }
    }

    var weight: CGFloat {
        switch self {
        case .series, .runs, .bricks: 0.3
        case .stats: 0.1
        }
    }
}

typealias StorePaneLayout = PaneLayout<StorePane>

extension PaneLayout<StorePane> {
    /// Zu Beginn ist nur „Reihen“ offen.
    init() { self.init(open: [.series]) }
}

/// Details unter einer Tabelle eines Datenbankbereichs: höchstens so hoch wie ihr Inhalt,
/// bei wenig Platz rollbar, damit die Tabelle darüber ihre Mindesthöhe behält.
struct TableDetails<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @State private var height: CGFloat = 0

    var body: some View {
        ScrollView {
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: height)
    }
}

/// Rahmen der Datenbankansicht mit Titel und gemeinsamem Ladezustand ihrer Bereiche.
///
/// Solange die Ansicht sichtbar und die App aktiv ist, liest sie den Bestand alle
/// `refreshInterval` still neu, damit etwa Läufe der CLI erscheinen.
struct StoreView<Content: View>: View {
    static var refreshInterval: Duration { .seconds(5) }

    let title: LocalizedStringKey
    @Bindable var viewModel: StoreViewModel
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 8) {
            Text(title).font(.title)
                .frame(maxWidth: .infinity, alignment: .leading)
            if viewModel.isLoading {
                ProgressView("Datenbank wird gelesen …")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if viewModel.store == nil {
                ContentUnavailableView("Keine Datenbank geöffnet", systemImage: "externaldrive",
                                       description: Text("Öffne eine Datenbank in der Seitenleiste oder lege dort eine neue an."))
            } else {
                content()
            }
        }
        .padding()
        .task {
            while !Task.isCancelled {
                if NSApp.isActive { await viewModel.refresh() }
                try? await Task.sleep(for: Self.refreshInterval)
            }
        }
    }
}

/// Dialoge zum Öffnen und Anlegen einer Ablage für Seitenleiste und Menü „Ablage“.
@MainActor
enum StorePanels {
    fileprivate static let databaseType = UTType(filenameExtension: "sqlite") ?? .database

    /// Fragt nach einer vorhandenen Datenbank und öffnet sie.
    static func open(_ viewModel: StoreViewModel) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [databaseType]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        Task {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            // Das Modell stellt den Fehler für den Dialog bereit.
            try? await viewModel.open(url: url)
        }
    }

    /// Fragt nach Ort und Namen einer neuen Datenbank und legt sie an.
    static func create(_ viewModel: StoreViewModel) {
        let panel = NSSavePanel()
        panel.title = String(localized: "Neue Datenbank")
        panel.nameFieldStringValue = "EulerZiegel.sqlite"
        // Wie die CLI: Ordner der zentralen Datenbank, mit `EULERZIEGEL_STORE` deren Ordner.
        if let folder = try? StoreLocation.central().deletingLastPathComponent() {
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            panel.directoryURL = folder
        }
        panel.allowedContentTypes = [databaseType]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        Task {
            // Der gemeinsame Fehlerdialog zeigt auch Fehler beim Anlegen.
            try? await viewModel.create(url: url)
        }
    }
}

extension StorePanels {
    /// Fragt nach dem Ziel einer Sicherung der geöffneten Datenbank und meldet das Ergebnis.
    static func backup(_ viewModel: StoreViewModel) {
        guard let source = viewModel.storeURL else { return }
        let panel = NSSavePanel()
        panel.title = String(localized: "Datenbank sichern")
        let date = Date.now.formatted(.iso8601.year().month().day())
        panel.nameFieldStringValue = "\(source.deletingPathExtension().lastPathComponent)-\(date).sqlite"
        panel.allowedContentTypes = [databaseType]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        Task {
            // Fehler zeigt der gemeinsame Dialog.
            guard (try? await viewModel.backup(to: url)) != nil else { return }
            let alert = NSAlert()
            alert.messageText = String(localized: "Datenbank gesichert")
            alert.informativeText = url.path
            alert.runModal()
        }
    }
}

/// Untermenü „Zuletzt geöffnet“ für Menü „Ablage“ und Fuß der Seitenleiste.
struct RecentStoresMenu: View {
    let viewModel: StoreViewModel

    var body: some View {
        Menu("Zuletzt geöffnet") {
            ForEach(viewModel.recentStoreURLs, id: \.self) { url in
                Button(url.lastPathComponent) { Task { await viewModel.openRecent(url) } }
                    .help(url.path)
            }
            Divider()
            Button("Liste löschen") { viewModel.clearRecentStores() }
        }
        .disabled(viewModel.recentStoreURLs.isEmpty)
    }
}

/// Gemeinsame Datenbankverwaltung am Fuß der Seitenleiste: der Name der geöffneten Datenbank
/// als Menüknopf mit Öffnen, Neu, Zuletzt geöffnet und Schließen wie im Menü „Ablage“.
struct StoreControls: View {
    @Bindable var viewModel: StoreViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            Menu {
                Button("Öffnen…", systemImage: "folder") { StorePanels.open(viewModel) }
                Button("Neu…", systemImage: "plus") { StorePanels.create(viewModel) }
                RecentStoresMenu(viewModel: viewModel)
                Divider()
                Button("Schließen", systemImage: "eject") { viewModel.close() }
                    .disabled(viewModel.store == nil)
            } label: {
                Label {
                    if let url = viewModel.storeURL {
                        Text(url.lastPathComponent)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    } else {
                        Text("Keine Datenbank").foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "externaldrive")
                }
            }
            .menuStyle(.borderlessButton)
            .help(viewModel.storeURL?.path ?? String(localized: "Datenbank öffnen oder neu anlegen"))
        }
        .padding()
        .disabled(viewModel.isLoading || viewModel.isSaving)
        .alert("Datenbankfehler", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }
}

#if DEBUG
#Preview("Datenbank mit Beispieldaten") {
    @Previewable @State var model = StoreViewModel()
    @Previewable @State var layout = StorePaneLayout()
    StoreView(title: "Datenbank", viewModel: model) {
        PaneStack(panes: StorePane.allCases, layout: $layout, title: { $0.title },
                  accessory: { _ in EmptyView() }) { pane in
            switch pane {
            case .series: SeriesListView(viewModel: model, scan: ScanViewModel()) { _ in }
            case .runs: RunsListView(viewModel: model)
            case .bricks: BricksListView(viewModel: model)
            case .stats: StatsView(viewModel: model)
            }
        }
    }
    .frame(width: 760, height: 620)
    .previewStore(model)
    .onAppear { layout.show([.series, .runs]) }
}

#Preview("Fuß der Seitenleiste") {
    @Previewable @State var empty = StoreViewModel()
    @Previewable @State var model = StoreViewModel()
    VStack(spacing: 0) {
        StoreControls(viewModel: empty)
        StoreControls(viewModel: model)
            .previewStore(model)
    }
    .frame(width: 200)
}
#endif
