import Darwin
import Foundation

@main
enum ConfigureYouDaoTranslation {
    static func main() {
        let options = Array(CommandLine.arguments.dropFirst())
        guard options.allSatisfy({ ["--verify", "--verify-existing", "--delete"].contains($0) }) else {
            fputs("Usage: configure-youdao-translation.sh [--verify | --verify-existing | --delete]\nCredentials are read from prompts or two stdin lines, never arguments.\n", stderr)
            exit(2)
        }
        do {
            if options.contains("--delete") {
                try YouDaoTranslationCredentials.delete()
                print("Youdao credentials removed from Keychain.")
                return
            }
            if !options.contains("--verify-existing") {
                let interactive = isatty(STDIN_FILENO) != 0
                if interactive { print("Youdao application ID (appKey): ", terminator: ""); fflush(stdout) }
                guard let appKey = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines), !appKey.isEmpty else { exit(2) }
                let secret: String?
                if interactive {
                    secret = getpass("Application secret (hidden): ").map { String(cString: $0) }
                } else {
                    secret = readLine()
                }
                guard let secret, !secret.isEmpty else { exit(2) }
                try YouDaoTranslationCredentials(appKey: appKey, secret: secret).save()
                print("Youdao credentials saved to macOS Keychain.")
            }
            if options.contains("--verify") || options.contains("--verify-existing") {
                verify()
            }
        } catch YouDaoTranslationCredentials.KeychainError.status(let status) {
            fputs("Keychain operation failed (OSStatus \(status)).\n", stderr)
            exit(1)
        } catch {
            fputs("Invalid credentials or Keychain data.\n", stderr)
            exit(1)
        }
    }

    private static func verify() {
        var outcome: YouDaoTranslationResult?
        let service = YouDaoTranslationService()
        let cancel = service.translate("hello") { result in
            DispatchQueue.main.async { outcome = result }
        }
        let deadline = Date().addingTimeInterval(10)
        while outcome == nil && Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
        }
        cancel()
        guard let outcome else { fputs("Verification timed out.\n", stderr); exit(1) }
        switch outcome {
        case .success(let translation): print("Youdao API verified: hello → \(translation)")
        case .failure(let failure): fputs("\(failure.message)\n", stderr); exit(1)
        }
    }
}
