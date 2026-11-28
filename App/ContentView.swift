import BlockerCore
import SwiftUI

struct ContentView: View {
    @StateObject private var model = BlockerModel()
    @Environment(\.scenePhase) private var scenePhase

    @State private var countryText = ""
    @State private var countryInvalid = false
    @State private var newPrefix = ""
    @State private var prefixError: PrefixError?

    var body: some View {
        NavigationStack {
            Form {
                statusSection
                countrySection
                addSection
                listSection
            }
            .navigationTitle("Prefix Blocker")
            .scrollDismissesKeyboard(.interactively)
        }
        .onAppear {
            countryText = "+" + model.settings.countryCode
            model.refresh()
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active { model.refresh() }
        }
    }

    private var statusSection: some View {
        Section {
            switch model.status {
            case .enabled:
                Label("Blocker is ON", systemImage: "checkmark.shield.fill")
                    .foregroundStyle(.green)
            case .disabled:
                Label("Blocker is OFF", systemImage: "xmark.shield")
                    .foregroundStyle(.orange)
                Text("Turn it on in Settings → Phone → Call Blocking & Identification.")
                    .font(.footnote)
                Button("Open Settings") { model.openSettings() }
            case .unknown:
                Text("Checking blocker…").foregroundStyle(.secondary)
            case .error(let message):
                Label("Couldn't check the blocker", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.red)
                Text(message).font(.footnote)
            }
            if let reloadError = model.lastReloadError {
                Label("Couldn't update the blocker", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.red)
                Text(reloadError).font(.footnote)
            }
            if !model.storageAvailable {
                Text("Shared storage unavailable — prefixes can't reach the blocker. See the README.")
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
    }

    private var countrySection: some View {
        Section {
            HStack {
                TextField("+91", text: $countryText)
                    .keyboardType(.phonePad)
                if countryText != "+" + model.settings.countryCode {
                    Button("Save") {
                        countryInvalid = !model.setCountryCode(countryText)
                        if !countryInvalid { countryText = "+" + model.settings.countryCode }
                    }
                }
            }
            if countryInvalid {
                Text("1–3 digits").font(.footnote).foregroundStyle(.red)
            }
        } header: {
            Text("Country code")
        }
    }

    private var addSection: some View {
        Section {
            HStack {
                TextField("First digits, e.g. 987654", text: $newPrefix)
                    .keyboardType(.numberPad)
                    .font(.body.monospacedDigit())
                Button("Add") {
                    prefixError = model.add(newPrefix)
                    if prefixError == nil { newPrefix = "" }
                }
                .disabled(newPrefix.isEmpty)
            }
            if let prefixError {
                Text(prefixError.message).font(.footnote).foregroundStyle(.red)
            }
        } header: {
            Text("Add prefix")
        } footer: {
            Text("Every \(PrefixRules.nationalLength)-digit number starting with these digits will be blocked.")
        }
    }

    private var listSection: some View {
        Section {
            if model.settings.prefixes.isEmpty {
                Text("No prefixes yet").foregroundStyle(.secondary)
            }
            ForEach(model.settings.prefixes, id: \.self) { prefix in
                Text(prefix + String(repeating: "X", count: PrefixRules.nationalLength - prefix.count))
                    .font(.body.monospaced())
            }
            .onDelete { model.delete(at: $0) }
        } header: {
            Text("Blocked prefixes")
        } footer: {
            Text("Blocking \(model.blockedCount.formatted()) numbers")
        }
    }
}
