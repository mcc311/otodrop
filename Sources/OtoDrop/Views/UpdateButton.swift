import SwiftUI

/// Installs the new version, or opens the website if the app can't replace itself
struct UpdateButton: View {
    @ObservedObject var updater: Updater
    let name: String

    var body: some View {
        Button(L(updater.canInstall ? "Update to %@" : "Download %@", name)) {
            if updater.canInstall { Task { await updater.installApp() } } else { NSWorkspace.shared.open(Updater.website) }
        }
        .disabled(updater.isBusy)
    }
}
