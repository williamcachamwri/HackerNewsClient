import SwiftUI
import Sparkle

struct SettingsView: View {
    @Bindable var viewModel: FeedViewModel
    @EnvironmentObject private var checkForUpdatesViewModel: CheckForUpdatesViewModel
    @Environment(\.updater) private var updater
    @Environment(StyleController.self) private var styleController

    var body: some View {
        if styleController.style == .obsidian { obsidianBody } else { classicBody }
    }

    // MARK: - Obsidian

    private func group<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(Obsidian.mono(10)).foregroundStyle(Obsidian.text3)
            content()
            Hairline().padding(.top, 8)
        }
    }

    private var obsidianBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                Text("settings")
                    .font(Obsidian.serif(44, .light))
                    .foregroundStyle(Obsidian.text)
                    .padding(.top, 40)

                group("interface") {
                    HStack(spacing: 18) {
                        ForEach(AppStyle.allCases) { st in
                            TextAction(title: st.label, active: styleController.style == st) { styleController.set(st) }
                        }
                    }
                    Text("⌥⌘T switches at any time.").font(Obsidian.ui(11.5)).foregroundStyle(Obsidian.text3)
                }

                group("text size · \(Int(viewModel.textScale * 100))%") {
                    Slider(value: $viewModel.textScale, in: 0.75...1.5, step: 0.05)
                        .controlSize(.small)
                    TextAction(title: "reset") { viewModel.resetTextScale() }
                        .opacity(viewModel.textScale == 1 ? 0.3 : 1)
                        .allowsHitTesting(viewModel.textScale != 1)
                }

                group("web content") {
                    obsidianToggle("block ads", $viewModel.adBlockingEnabled)
                    obsidianToggle("block pop-ups", $viewModel.popUpBlockingEnabled)
                }

                if let updater {
                    group("updates") {
                        obsidianToggle("check automatically", Binding(
                            get: { updater.automaticallyChecksForUpdates },
                            set: { updater.automaticallyChecksForUpdates = $0 }
                        ))
                        TextAction(title: "check now") { checkForUpdatesViewModel.checkForUpdates() }
                            .opacity(checkForUpdatesViewModel.canCheckForUpdates ? 1 : 0.3)
                            .allowsHitTesting(checkForUpdatesViewModel.canCheckForUpdates)
                    }
                }

                group("about") {
                    Text("created by dylan ironside · mit license")
                        .font(Obsidian.ui(12.5)).foregroundStyle(Obsidian.text2)
                    HStack(spacing: 18) {
                        link("github", "https://github.com/IronsideXXVI")
                        link("x", "https://x.com/IronsideXXVI")
                        link("repository", "https://github.com/IronsideXXVI/Hacker-News")
                        link("donate", "https://github.com/sponsors/IronsideXXVI")
                    }
                }
            }
            .frame(maxWidth: 560, alignment: .leading)
            .padding(.horizontal, 44)
            .padding(.bottom, 80)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.never)
    }

    private func link(_ title: String, _ url: String) -> some View {
        TextAction(title: title + " ↗") { if let u = URL(string: url) { NSWorkspace.shared.open(u) } }
    }

    private func obsidianToggle(_ title: String, _ binding: Binding<Bool>) -> some View {
        Button { withAnimation(.spring(duration: 0.35, bounce: 0.15)) { binding.wrappedValue.toggle() } } label: {
            HStack {
                Text(title).font(Obsidian.ui(13.5)).foregroundStyle(Obsidian.text)
                Spacer()
                ZStack(alignment: binding.wrappedValue ? .trailing : .leading) {
                    Capsule().fill(binding.wrappedValue ? Obsidian.text : Obsidian.raised)
                        .overlay(Capsule().strokeBorder(Obsidian.hair, lineWidth: 0.5))
                    Circle().fill(binding.wrappedValue ? Obsidian.bg : Obsidian.text2)
                        .frame(width: 12, height: 12).padding(3)
                }
                .frame(width: 36, height: 18)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Classic

    private var classicBody: some View {
        Form {
            Section {
                Picker("Interface", selection: Binding(get: { styleController.style }, set: { styleController.set($0) })) {
                    ForEach(AppStyle.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Style")
            } footer: {
                Text("Obsidian is a minimal editorial look over a dithered backdrop. Toggle anytime with ⌥⌘T.")
            }

            Section {
                Picker("Color Scheme", selection: $viewModel.appearanceMode) {
                    ForEach(AppearanceMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue.capitalized).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Appearance")
            }

            Section {
                HStack {
                    Text("Text Size")
                    Spacer()
                    Text("\(Int(viewModel.textScale * 100))%")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                HStack(spacing: 8) {
                    Text("A")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Slider(value: $viewModel.textScale, in: 0.75...1.5, step: 0.05)
                    Text("A")
                        .font(.system(size: 18))
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Button {
                        viewModel.resetTextScale()
                    } label: {
                        Text("Reset to Default")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.textScale == 1.0)
                    Spacer()
                }
            } header: {
                Text("Text Size")
            }

            Section {
                Toggle("Block Ads", isOn: $viewModel.adBlockingEnabled)
                Toggle("Block Pop-ups", isOn: $viewModel.popUpBlockingEnabled)
            } header: {
                Text("Web Content")
            }

            if let updater {
                Section {
                    Toggle(
                        "Automatically check for updates",
                        isOn: Binding(
                            get: { updater.automaticallyChecksForUpdates },
                            set: { updater.automaticallyChecksForUpdates = $0 }
                        )
                    )
                    HStack {
                        Button {
                            checkForUpdatesViewModel.checkForUpdates()
                        } label: {
                            Text("Check for Updates Now")
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(!checkForUpdatesViewModel.canCheckForUpdates)
                        Spacer()
                    }
                } header: {
                    Text("Updates")
                }
            }

            Section {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Created by Dylan Ironside")
                    Text("Free and Open Source, MIT License")
                }
                .foregroundStyle(.secondary)
                Link(destination: URL(string: "https://github.com/IronsideXXVI")!) {
                    Label {
                        Text("GitHub")
                            .foregroundStyle(.tint)
                    } icon: {
                        Image(systemName: "link")
                            .foregroundColor(Color(NSColor.labelColor))
                    }
                }
                Link(destination: URL(string: "https://x.com/IronsideXXVI")!) {
                    Label {
                        Text("X")
                            .foregroundStyle(.tint)
                    } icon: {
                        Image(systemName: "link")
                            .foregroundColor(Color(NSColor.labelColor))
                    }
                }
                Link(destination: URL(string: "https://github.com/IronsideXXVI/Hacker-News")!) {
                    Label {
                        Text("Project Repository")
                            .foregroundStyle(.tint)
                    } icon: {
                        Image(systemName: "book.closed")
                            .foregroundColor(Color(NSColor.labelColor))
                    }
                }
                Link(destination: URL(string: "https://github.com/sponsors/IronsideXXVI")!) {
                    Label {
                        Text("Donate")
                            .foregroundStyle(.tint)
                    } icon: {
                        Image(systemName: "heart")
                            .foregroundColor(Color(NSColor.labelColor))
                    }
                }
            } header: {
                Text("About")
            }
        }
        .font(.system(size: 13 * viewModel.textScale))
        .tint(Color(red: 1.0, green: 0.4, blue: 0.0))
        .formStyle(.grouped)
        .scrollContentBackground(styleController.style == .obsidian ? .hidden : .automatic)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
