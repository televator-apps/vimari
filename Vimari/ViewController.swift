import Cocoa
import SafariServices.SFSafariApplication
import OSLog

class ViewController: NSViewController {
    @IBOutlet var extensionStatus: NSTextField!
    @IBOutlet var spinner: NSProgressIndicator!
    
    private enum Constant {
        static let extensionIdentifier = "net.televator.Vimari.SafariExtension"
        static let checkSettings = "checkSettings"
        static let openSettings = "openSettings"
        static let resetSettings = "resetSettings"
    }

    func refreshExtensionStatus() {
        NSLog("Refreshing extension status")
        spinner.startAnimation(self)
        extensionStatus.stringValue = "Checking extension status"

        if SFSafariServicesAvailable() {
            SFSafariExtensionManager.getStateOfSafariExtension(
            withIdentifier: Constant.extensionIdentifier) {
                state, error in
                print("State", state as Any, "Error", error as Any, state?.isEnabled as Any)

                DispatchQueue.main.async {
                    // TODO: handle this getting updated in the Safari preferences too.
                    if let state = state {
                        if state.isEnabled {
                            self.extensionStatus.stringValue = "Enabled"
                            self.checkSettings()
                        } else {
                            self.extensionStatus.stringValue = "Disabled"
                        }
                    }
                    if let error = error {
                        NSLog("Error", error.localizedDescription)
                        self.extensionStatus.stringValue = error.localizedDescription
                    }
                    self.spinner.stopAnimation(self)
                }
            }
        } else {
            NSLog("SFSafariServices not available")
            extensionStatus.stringValue = "Unavailable, Vimari requires Safari 10 or greater."
            spinner.stopAnimation(self)
        }
    }

    private var settingsReply: Notification.Name?

    private func checkSettings() {
        let center = DistributedNotificationCenter.default()
        if let previous = settingsReply {
            center.removeObserver(self, name: previous, object: nil)
        }
        let request = UUID().uuidString
        settingsReply = Notification.Name("net.televator.Vimari.settings.\(request)")
        center.addObserver(self, selector: #selector(settingsChecked), name: settingsReply, object: nil)
        SFSafariApplication.dispatchMessage(
            withName: Constant.checkSettings,
            toExtensionWithIdentifier: Constant.extensionIdentifier,
            userInfo: ["request": request]) { error in
                if let error = error {
                    NSLog("Could not check Vimari settings: %@", error.localizedDescription)
                }
        }
    }

    @objc private func settingsChecked(_ notification: Notification) {
        guard notification.name == settingsReply else { return }
        DistributedNotificationCenter.default().removeObserver(self, name: settingsReply, object: nil)
        settingsReply = nil
        guard let message = notification.object as? String, !message.isEmpty, let window = view.window else { return }
        let alert = NSAlert()
        alert.messageText = "Check userSettings.json"
        alert.informativeText = message + "\n\nYour file is unchanged. Save your edits and reload the page in Safari."
        alert.addButton(withTitle: "Open Configuration File")
        alert.addButton(withTitle: "OK")
        alert.window.contentView?.widthAnchor.constraint(greaterThanOrEqualToConstant: 360).isActive = true
        alert.beginSheetModal(for: window) { response in
            if response == .alertFirstButtonReturn { self.dispatchOpenSettings() }
        }
    }

    deinit {
        DistributedNotificationCenter.default().removeObserver(self)
    }

    @IBAction func refreshButton(_: NSButton) {
        refreshExtensionStatus()
    }

    override func viewDidAppear() {
        super.viewDidAppear()

        refreshExtensionStatus()
    }

    @IBAction func openSafariExtensionPreferences(_: AnyObject?) {
        SFSafariApplication.showPreferencesForExtension(
            withIdentifier: Constant.extensionIdentifier) { error in
            if let _ = error {
                // Insert code to inform the user that something went wrong.
            }
        }
    }
    
    @IBAction func openSettingsAction(_ sender: Any) {
        dispatchOpenSettings()
    }
    
    @IBAction func resetSettingsAction(_ sender: Any) {
        dispatchResetSettings()
    }
    
    func dispatchOpenSettings() {
        SFSafariApplication.dispatchMessage(
            withName: Constant.openSettings,
            toExtensionWithIdentifier: Constant.extensionIdentifier,
            userInfo: nil) { (error) in
                if let error = error {
                    DispatchQueue.main.async {
                        NSAlert(error: error).runModal()
                    }
                }
        }
    }
    
    func dispatchResetSettings() {
        SFSafariApplication.dispatchMessage(
            withName: Constant.resetSettings,
            toExtensionWithIdentifier: Constant.extensionIdentifier,
            userInfo: nil) { (error) in
                if let error = error {
                    DispatchQueue.main.async {
                        NSAlert(error: error).runModal()
                    }
                }
        }
    }
}
