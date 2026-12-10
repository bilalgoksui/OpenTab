import AppKit
import SwiftUI

struct SetupView: View {
    @ObservedObject var store: SwitcherStore

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("OpenTab")
                    .font(.system(size: 22, weight: .bold))
                Text(L10n.t(
                    "Windows-style window switching for Mac. Option+Tab moves window by window, not app by app.",
                    "Mac’te Windows gibi pencere geçişi. Option+Tab uygulama değil, pencere pencere dolaşır."
                ))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }

            permissionRow(
                ok: store.accessibilityTrusted,
                title: L10n.t("Accessibility", "Erişilebilirlik"),
                detail: L10n.t(
                    "Required to intercept Option+Tab and raise the selected window.",
                    "Option+Tab’i yakalayıp seçilen pencereyi öne almak için gerekli."
                ),
                action: { store.promptAccessibility() }
            )

            permissionRow(
                ok: store.screenCaptureAllowed,
                title: L10n.t("Screen Recording", "Ekran kaydı"),
                detail: L10n.t(
                    "Optional. Lets OpenTab show a live thumbnail of each window.",
                    "İsteğe bağlı. Her pencerenin küçük önizlemesini göstermek için."
                ),
                action: { store.promptScreenCapture() }
            )

            Text(L10n.t(
                "macOS Cmd+Tab still switches apps. OpenTab is Option+Tab — the same place as Alt+Tab on Windows.",
                "macOS Cmd+Tab hâlâ uygulamalar arası geçer. OpenTab Option+Tab — Windows’taki Alt+Tab’in karşılığı."
            ))
            .font(.system(size: 12))
            .foregroundStyle(.secondary)

            HStack {
                Button(L10n.t("Relaunch OpenTab", "OpenTab’i yeniden aç")) {
                    relaunch()
                }
                Spacer()
            }

            Spacer(minLength: 0)
        }
        .padding(28)
        .frame(width: 460, height: 420)
        .onAppear { store.refreshPermissions() }
    }

    private func permissionRow(ok: Bool, title: String, detail: String, action: @escaping () -> Void) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: ok ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .font(.system(size: 22))
                .foregroundStyle(ok ? Color.green : Theme.accent)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.system(size: 15, weight: .semibold))
                Text(detail)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if !ok {
                    Button(L10n.t("Open System Settings", "Sistem Ayarları’nı aç"), action: action)
                        .buttonStyle(.borderedProminent)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.primary.opacity(0.05)))
    }

    private func relaunch() {
        let url = Bundle.main.bundleURL
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration()) { _, _ in
            DispatchQueue.main.async {
                NSApp.terminate(nil)
            }
        }
    }
}
