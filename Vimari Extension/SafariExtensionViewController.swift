import SafariServices
import SwiftUI

class SafariExtensionViewController: SFSafariExtensionViewController {
    static let shared = SafariExtensionViewController()

    private let model = PopoverModel()

    override func loadView() {
        model.dismiss = { [weak self] in self?.dismissPopover() }
        view = NSHostingView(rootView: PopoverView(model: model))
        preferredContentSize = view.fittingSize
    }

    /// Updates the popover for the site in the active tab of the given window.
    func refresh(for window: SFSafariWindow) {
        DispatchQueue.main.async { self.model.load(site: nil) }
        window.getActiveTab { tab in
            tab?.getActivePage { page in
                page?.getPropertiesWithCompletionHandler { properties in
                    DispatchQueue.main.async { self.model.load(site: properties?.url?.host) }
                }
            }
        }
    }
}

class PopoverModel: ObservableObject {
    @Published private(set) var isEnabled = true
    @Published private(set) var isSiteEnabled = true
    @Published private(set) var site: String?

    var dismiss: () -> Void = {}

    // The extension lives in Vimari.app/Contents/PlugIns.
    let appURL = Bundle.main.bundleURL
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private let configuration: ConfigurationModelProtocol = ConfigurationModel()

    func load(site: String?) {
        self.site = site
        isEnabled = configuration.isEnabled
        isSiteEnabled = site.map { !configuration.disabledSites.contains($0) } ?? true
    }

    func setEnabled(_ enabled: Bool) {
        configuration.isEnabled = enabled
        settingsChanged()
    }

    func setSiteEnabled(_ enabled: Bool) {
        guard let site = site else { return }
        configuration.disabledSites.removeAll { $0 == site }
        if !enabled {
            configuration.disabledSites.append(site)
        }
        settingsChanged()
    }

    func editSettings() {
        do {
            try configuration.editConfigFile()
        } catch {
            NSLog(error.localizedDescription)
        }
        dismiss()
    }

    func openApp() {
        NSWorkspace.shared.openApplication(at: appURL, configuration: NSWorkspace.OpenConfiguration())
        dismiss()
    }

    private func settingsChanged() {
        load(site: site)
        // Every open page requests its settings again, so no reload is needed.
        SFSafariApplication.getAllWindows { windows in
            windows.forEach { $0.getAllTabs { tabs in
                tabs.forEach { $0.getPagesWithCompletionHandler { pages in
                    pages?.forEach { $0.dispatchMessageToScript(withName: "settingsChangedEvent", userInfo: nil) }
                } }
            } }
        }
    }
}

struct PopoverView: View {
    @ObservedObject var model: PopoverModel

    private var status: String {
        if !model.isEnabled { return "Off" }
        return model.isSiteEnabled ? "On" : "Off on this site"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: model.appURL.path))
                    .resizable()
                    .frame(width: 36, height: 36)
                    .accessibilityHidden(true)
                VStack(alignment: .leading) {
                    Text("Vimari").font(.headline)
                    Text(status).font(.subheadline).foregroundColor(.secondary)
                }
            }
            Divider()
            row("Enable Vimari", isOn: Binding(get: { model.isEnabled }, set: model.setEnabled))
            row(model.site.map { "Enable on \($0)" } ?? "Enable on this site",
                isOn: Binding(get: { model.isSiteEnabled }, set: model.setSiteEnabled))
                .disabled(!model.isEnabled || model.site == nil)
            Divider()
            HStack {
                Button("Edit Settings…", action: model.editSettings)
                Spacer()
                Button("Open Vimari", action: model.openApp)
            }
        }
        .padding(16)
        .frame(width: 300)
    }

    private func row(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(title)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(.switch)
    }
}
