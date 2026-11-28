import AppKit
import SwiftUI

// Homebrew installs to /opt/homebrew on Apple Silicon and /usr/local on Intel.
let spoofdpiPath = ["/opt/homebrew/bin/spoofdpi", "/usr/local/bin/spoofdpi"]
    .first { FileManager.default.isExecutableFile(atPath: $0) }
let proxyHost = "127.0.0.1"
let proxyPort = "8080"

@discardableResult
func run(_ path: String, _ args: [String], wait: Bool = true) -> String {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: path)
    p.arguments = args
    let pipe = Pipe()
    p.standardOutput = pipe
    p.standardError = FileHandle.nullDevice
    guard (try? p.run()) != nil else { return "" }
    guard wait else { return "" }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    return String(decoding: data, as: UTF8.self)
}

func networksetup(_ args: String...) -> String { run("/usr/sbin/networksetup", args) }

// Discord's updater ignores --proxy-server and follows the system HTTPS proxy.
enum SystemProxy {
    struct Saved { let service, server, port: String; let enabled: Bool }

    static func services() -> [String] {
        networksetup("-listallnetworkservices").split(separator: "\n").dropFirst()
            .filter { !$0.hasPrefix("*") }.map(String.init)
    }

    static func current(_ service: String) -> Saved {
        var f: [String: String] = [:]
        for line in networksetup("-getsecurewebproxy", service).split(separator: "\n") {
            let kv = line.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            if kv.count == 2 { f[kv[0]] = kv[1] }
        }
        return Saved(service: service, server: f["Server"] ?? "", port: f["Port"] ?? "0", enabled: f["Enabled"] == "Yes")
    }

    static func enable() -> [Saved] {
        services().map { s in
            let saved = current(s)
            _ = networksetup("-setsecurewebproxy", s, proxyHost, proxyPort)
            return saved
        }
    }

    static func restore(_ saved: [Saved]) {
        for x in saved {
            if !x.server.isEmpty { _ = networksetup("-setsecurewebproxy", x.service, x.server, x.port) }
            _ = networksetup("-setsecurewebproxystate", x.service, x.enabled ? "on" : "off")
        }
    }

    // After a crash the proxy would still point at a dead spoofdpi and break all HTTPS.
    static func clearStale() {
        for s in services() {
            let c = current(s)
            if c.enabled && c.server == proxyHost && c.port == proxyPort {
                _ = networksetup("-setsecurewebproxystate", s, "off")
            }
        }
    }
}

@MainActor
final class Bypass: ObservableObject {
    @Published var running = false
    @Published var error: String?
    private var process: Process?
    private var savedProxy: [SystemProxy.Saved] = []

    init() {
        SystemProxy.clearStale()
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.stop() }
        }
    }

    func start() {
        guard let spoofdpiPath else {
            error = "spoofdpi not found. Run: brew install spoofdpi"
            return
        }
        // A spoofdpi left over from a crashed or force-quit run would hold the port.
        run("/usr/bin/pkill", ["-x", "spoofdpi"])
        let p = Process()
        p.executableURL = URL(fileURLWithPath: spoofdpiPath)
        p.arguments = ["--no-tui", "--listen-addr", "\(proxyHost):\(proxyPort)", "--dns-mode", "https"]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        p.terminationHandler = { [weak self] _ in
            Task { @MainActor in self?.stop() }
        }
        do {
            try p.run()
        } catch {
            self.error = "Failed to start spoofdpi: \(error.localizedDescription)"
            return
        }
        process = p
        savedProxy = SystemProxy.enable()
        running = true
        error = nil
        relaunchDiscord()
    }

    func stop() {
        process?.terminationHandler = nil
        process?.terminate()
        process = nil
        SystemProxy.restore(savedProxy)
        savedProxy = []
        running = false
    }

    private func relaunchDiscord() {
        let old = NSRunningApplication.runningApplications(withBundleIdentifier: "com.hnc.Discord")
        old.forEach { $0.terminate() }
        Task {
            // A new launch is ignored while the old Discord is still exiting.
            while old.contains(where: { !$0.isTerminated }) {
                try? await Task.sleep(for: .milliseconds(200))
            }
            run("/usr/bin/open", ["-na", "Discord", "--args", "--proxy-server=http://\(proxyHost):\(proxyPort)"], wait: false)
        }
    }
}

@main
struct DiscordTRApp: App {
    @StateObject private var bypass = Bypass()

    var body: some Scene {
        MenuBarExtra("DiscordTR", systemImage: bypass.running ? "bubble.left.fill" : "bubble.left") {
            Text(bypass.running ? "Bypass: ON" : "Bypass: OFF")
            if let error = bypass.error { Text(error) }
            Divider()
            if bypass.running {
                Button("Stop") { bypass.stop() }
            } else {
                Button("Start + open Discord") { bypass.start() }
            }
            Divider()
            Button("Quit") { NSApp.terminate(nil) }
        }
    }
}
