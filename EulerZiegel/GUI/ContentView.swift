//
//  ContentView.swift
//  EulerZiegel-UI
//
//  Created by Fritz Chen on 19.09.25.
//

import SwiftUI

struct ContentView2: View {
    @State private var selectedTab = 0
    @State private var eulerziegel = EulerZiegel(1000)
    @State private var isCalculating = false
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Dashboard Tab
            DashboardView(eulerziegel: eulerziegel)
                .tabItem {
                    Image(systemName: "chart.bar.fill")
                    Text("Dashboard")
                }
                .tag(0)
            
            // Triplets Tab
            TripletsView(eulerziegel: eulerziegel)
                .tabItem {
                    Image(systemName: "triangle.fill")
                    Text("Triplets")
                }
                .tag(1)
            
            // Blocks Tab
            BlocksView(eulerziegel: eulerziegel)
                .tabItem {
                    Image(systemName: "cube.fill")
                    Text("Blocks")
                }
                .tag(2)
            
            // Bricks Tab
            BricksView(eulerziegel: eulerziegel)
                .tabItem {
                    Image(systemName: "building.2.fill")
                    Text("Bricks")
                }
                .tag(3)
            
            // Settings Tab
            SettingsView(eulerziegel: $eulerziegel, isCalculating: $isCalculating)
                .tabItem {
                    Image(systemName: "gear")
                    Text("Settings")
                }
                .tag(4)
        }
        .onAppear {
            calculateData()
        }
    }
    
    private func calculateData() {
        isCalculating = true
        Task {
            eulerziegel.calcTriplets()
            eulerziegel.calcScalars()
            eulerziegel.calcBricks()
            await MainActor.run {
                isCalculating = false
            }
        }
    }
}

// MARK: - Dashboard View
struct DashboardView: View {
    let eulerziegel: EulerZiegel
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVStack(spacing: 20) {
                    // Header Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "cube.transparent")
                                .font(.system(size: 40))
                                .foregroundColor(.blue)
                            VStack(alignment: .leading) {
                                Text("EulerZiegel")
                                    .font(.largeTitle)
                                    .fontWeight(.bold)
                                Text("Mathematische Analyse")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                        }
                    }
                    .padding()
                    .background(.regularMaterial)
                    .cornerRadius(12)
                    
                    // Statistics Cards
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 16) {
                        StatCard(
                            title: "Triplets",
                            value: "\(eulerziegel.triplets.count)",
                            icon: "triangle.fill",
                            color: .orange
                        )
                        
                        StatCard(
                            title: "Blocks",
                            value: "\(eulerziegel.blocks.count)",
                            icon: "cube.fill",
                            color: .green
                        )
                        
                        StatCard(
                            title: "Bricks",
                            value: "\(eulerziegel.bricks.count)",
                            icon: "building.2.fill",
                            color: .purple
                        )
                        
                        StatCard(
                            title: "Primitiv",
                            value: "\(eulerziegel.triplets.filter { $0.isPrimitiv }.count)",
                            icon: "star.fill",
                            color: .yellow
                        )
                    }
                }
                .padding()
            }
            .navigationTitle("Dashboard")
        }
    }
}

// MARK: - Statistics Card
struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                Text(title)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial)
        .cornerRadius(10)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
}

// MARK: - Triplets View
struct TripletsView: View {
    let eulerziegel: EulerZiegel
    @State private var searchText = ""
    @State private var showPrimitiveOnly = false
    
    var filteredTriplets: [Triplet] {
        var triplets = Array(eulerziegel.triplets.sorted())
        
        if showPrimitiveOnly {
            triplets = triplets.filter { $0.isPrimitiv }
        }
        
        if !searchText.isEmpty {
            triplets = triplets.filter { triplet in
                triplet.description.lowercased().contains(searchText.lowercased())
            }
        }
        
        return triplets
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Filter Toggle
                VStack {
                    Toggle("Nur primitive Triplets", isOn: $showPrimitiveOnly)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                }
				.background(.regularMaterial).opacity(0.3)

                List(filteredTriplets, id: \.self) { triplet in
                    TripletRow(triplet: triplet)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
                .searchable(text: $searchText, prompt: "Triplets durchsuchen...")
            }
            .navigationTitle("Triplets (\(filteredTriplets.count))")
        }
    }
}

// MARK: - Triplet Row
struct TripletRow: View {
    let triplet: Triplet
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(triplet.kat.a.length)² + \(triplet.kat.b.length)² = \(triplet.hyp.length)²")
                    .font(.headline)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 8)
                if triplet.isPrimitiv {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                        .font(.caption)
                        .frame(width: 20)
                }
            }
            
            HStack {
                Text("Scalar: \(triplet.scalar)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Spacer()
            }
            
            if triplet.isPythagorean {
                HStack {
                    Text("✓ Pythagoräisches Triplet")
                        .font(.subheadline)
                        .foregroundColor(.green)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Spacer()
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Blocks View
struct BlocksView: View {
    let eulerziegel: EulerZiegel
    
    var body: some View {
        NavigationView {
            List {
                ForEach(Array(eulerziegel.blocks.keys.sorted()), id: \.self) { edge in
                    if let bEdges = eulerziegel.blocks[edge] {
                        BlockRow(edge: edge, bEdges: bEdges)
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    }
                }
            }
            .navigationTitle("Blocks (\(eulerziegel.blocks.count))")
        }
    }
}

// MARK: - Block Row
struct BlockRow: View {
    let edge: Edge
    let bEdges: Set<Edge>
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("a: \(edge.length)")
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 8)
                Text("\(bEdges.count) b-Edges")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(width: 100, alignment: .trailing)
            }
            
            HStack {
                Text("Max b: \(bEdges.map { $0.length }.max() ?? 0)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Spacer()
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Bricks View
struct BricksView: View {
    let eulerziegel: EulerZiegel
    
    var body: some View {
        NavigationView {
            List(Array(eulerziegel.bricks.sorted()), id: \.self) { brick in
                BrickRow(brick: brick)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            }
            .navigationTitle("Bricks (\(eulerziegel.bricks.count))")
        }
    }
}

// MARK: - Brick Row
struct BrickRow: View {
    let brick: Brick
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("(\(brick.edge.a.length), \(brick.edge.b.length), \(brick.edge.c.length))")
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 8)
                if !brick.isScalar {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.subheadline)
                        .frame(width: 24)
                }
            }
            
            HStack {
                Text("Volume: \(brick.volume.description)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 12)
                Text("Scalar: \(brick.scalar)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: 80, alignment: .trailing)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Settings View
struct SettingsView: View {
    @Binding var eulerziegel: EulerZiegel
    @Binding var isCalculating: Bool
    @State private var endValue = 1000
    @State private var showingRecalculateAlert = false
    
    var body: some View {
        NavigationView {
            Form {
                Section("Berechnungsparameter") {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Endwert")
                                .font(.body)
                                .padding(.leading, 4)
                            Spacer()
                            TextField("Endwert", value: $endValue, format: .number)
                                .textFieldStyle(.roundedBorder)
                                .frame(minWidth: 120)
                                .multilineTextAlignment(.trailing)
                                .padding(.trailing, 4)
                        }
                        .padding(.vertical, 4)
                    }
                    
                    Button("Neu berechnen") {
                        showingRecalculateAlert = true
                    }
                    .disabled(isCalculating)
                    .padding(.vertical, 2)
                }
                .padding(.horizontal, 8)
                
                Section("Status") {
                    HStack {
                        Text("Status")
                            .font(.body)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.leading, 4)
                        Spacer(minLength: 16)
                        if isCalculating {
                            HStack(spacing: 8) {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("Berechnet...")
                                    .foregroundColor(.secondary)
                            }
                            .frame(width: 120, alignment: .trailing)
                            .padding(.trailing, 4)
                        } else {
                            Text("Bereit")
                                .foregroundColor(.green)
                                .frame(width: 120, alignment: .trailing)
                                .padding(.trailing, 4)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .padding(.horizontal, 8)
                
                Section("Aktionen") {
                    VStack(spacing: 8) {
                        Button("Triplets zurücksetzen") {
                            eulerziegel.resetTriplets()
                        }
                        .padding(.vertical, 2)
                        
                        Button("Blocks zurücksetzen") {
                            eulerziegel.resetBlocks()
                        }
                        .padding(.vertical, 2)
                        
                        Button("Bricks zurücksetzen") {
                            eulerziegel.resetBricks()
                        }
                        .padding(.vertical, 2)
                    }
                }
                .padding(.horizontal, 8)
            }
            .padding(.horizontal, 8)
            .navigationTitle("Einstellungen")
        }
        .alert("Neu berechnen", isPresented: $showingRecalculateAlert) {
            Button("Abbrechen", role: .cancel) { }
            Button("Berechnen") {
                recalculate()
            }
        } message: {
            Text("Möchtest du die Berechnung mit dem Endwert \(endValue) neu starten?")
        }
    }
    
    private func recalculate() {
        isCalculating = true
        eulerziegel = EulerZiegel(endValue)
        Task {
            eulerziegel.calcTriplets()
            eulerziegel.calcScalars()
            eulerziegel.calcBricks()
            await MainActor.run {
                isCalculating = false
            }
        }
    }
}

#Preview {
    ContentView2()
}
