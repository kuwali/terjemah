import Foundation
import SwiftUI

class ServerManager: ObservableObject {
    enum Status {
        case stopped
        case downloading(String)   // "Downloading model-00001-of-00002… 45%"
        case loading               // model on disk, loading into memory
        case running
        case error(String)
    }

    @Published var status: Status = .stopped
    @Published var precision: String = UserDefaults.standard.string(forKey: "precision") ?? "bf16"

    var isRunning: Bool {
        if case .running = status { return true }
        return false
    }

    private var serverProcess: Process?

    private var executablePath: String {
        let home = NSHomeDirectory()
        let candidates = [
            "\(home)/.local/bin/plamo-translate",
            "/opt/homebrew/bin/plamo-translate",
            "/usr/local/bin/plamo-translate"
        ]
        return candidates.first { FileManager.default.fileExists(atPath: $0) } ?? "plamo-translate"
    }

    private var configPath: String {
        let tmp = ProcessInfo.processInfo.environment["TMPDIR"] ?? NSTemporaryDirectory()
        return (tmp as NSString).appendingPathComponent("plamo-translate-config.json")
    }

    // MARK: - Start / Stop

    func start() {
        guard case .stopped = status else { return }
        status = .loading

        try? FileManager.default.removeItem(atPath: configPath)

        DispatchQueue.global(qos: .background).async { [weak self] in
            guard let self else { return }

            let process = Process()
            let outPipe = Pipe()
            let errPipe = Pipe()

            process.executableURL = URL(fileURLWithPath: self.executablePath)
            process.arguments = ["server", "--precision", self.precision]
            process.environment = self.env()
            process.standardOutput = outPipe
            process.standardError = errPipe

            process.terminationHandler = { [weak self] _ in
                outPipe.fileHandleForReading.readabilityHandler = nil
                errPipe.fileHandleForReading.readabilityHandler = nil
                DispatchQueue.main.async { self?.status = .stopped }
            }

            // Read server output live to show download/startup progress
            let handler: (FileHandle) -> Void = { [weak self] handle in
                let data = handle.availableData
                guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
                self?.parseServerOutput(text)
            }
            outPipe.fileHandleForReading.readabilityHandler = handler
            errPipe.fileHandleForReading.readabilityHandler = handler

            do {
                try process.run()
                self.serverProcess = process
                self.waitForReady {
                    DispatchQueue.main.async { self.status = .running }
                }
            } catch {
                DispatchQueue.main.async {
                    self.status = .error(error.localizedDescription)
                }
            }
        }
    }

    func stop() {
        serverProcess?.terminate()
        serverProcess = nil
        status = .stopped
    }

    // MARK: - Translate

    func translate(_ text: String, to language: String, completion: @escaping (String?) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { completion(nil); return }

            print("[Terjemah] translate() executable: \(self.executablePath)")
            print("[Terjemah] translate() --input \"\(text.prefix(40))\" --to \(language)")

            let process = Process()
            let outPipe = Pipe()
            let errPipe = Pipe()

            process.executableURL = URL(fileURLWithPath: self.executablePath)
            process.arguments = ["--input", text, "--to", language]
            process.standardOutput = outPipe
            process.standardError = errPipe
            process.environment = self.env()

            do {
                try process.run()
                process.waitUntilExit()

                let data    = outPipe.fileHandleForReading.readDataToEndOfFile()
                let errData = errPipe.fileHandleForReading.readDataToEndOfFile()

                if let errStr = String(data: errData, encoding: .utf8), !errStr.isEmpty {
                    print("[Terjemah] ⚠️ translate stderr: \(errStr)")
                }

                let result = String(data: data, encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                print("[Terjemah] translate exit=\(process.terminationStatus) output=\(result?.prefix(100) ?? "(empty)")")

                DispatchQueue.main.async {
                    completion(result?.isEmpty == false ? result : nil)
                }
            } catch {
                print("[Terjemah] ❌ translate error: \(error)")
                DispatchQueue.main.async { completion(nil) }
            }
        }
    }

    // MARK: - Server output parsing

    private func parseServerOutput(_ raw: String) {
        // Split on newlines and carriage returns (tqdm uses \r for in-place updates)
        let lines = raw.components(separatedBy: CharacterSet(charactersIn: "\n\r"))
        for line in lines {
            let clean = stripANSI(line).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !clean.isEmpty else { continue }
            print("[Terjemah] server: \(clean)")

            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                // Don't overwrite .running status
                if case .running = self.status { return }

                if self.isDownloadLine(clean) {
                    let summary = self.summarizeDownloadLine(clean)
                    self.status = .downloading(summary)
                } else if clean.lowercased().contains("loading") || clean.lowercased().contains("fetching model") {
                    self.status = .loading
                }
                // "startup complete" / "Uvicorn running" → waitForReady() handles .running
            }
        }
    }

    private func isDownloadLine(_ line: String) -> Bool {
        let keywords = ["downloading", "fetching", ".safetensors", ".gguf", "huggingface", "it/s", "mb/s", "gb/s", "%|"]
        let lower = line.lowercased()
        return keywords.contains { lower.contains($0) }
    }

    /// Trim long tqdm lines to something short enough for the menu bar label
    private func summarizeDownloadLine(_ line: String) -> String {
        // Extract filename + percentage if present, e.g. "model-00001…safetensors 45%"
        if let pctRange = line.range(of: #"\d+%"#, options: .regularExpression) {
            let pct = String(line[pctRange])
            // Grab the first "word" which is usually the filename
            let firstWord = line.components(separatedBy: .whitespaces).first ?? ""
            let name = firstWord.count > 30
                ? String(firstWord.prefix(12)) + "…" + String(firstWord.suffix(8))
                : firstWord
            return "Downloading \(name) \(pct)"
        }
        // Fallback: first 60 chars
        return String(line.prefix(60))
    }

    /// Strip ANSI colour/control codes (e.g. \u001B[32m)
    private func stripANSI(_ string: String) -> String {
        string.replacingOccurrences(of: #"\u001B\[[0-9;]*[A-Za-z]"#,
                                    with: "",
                                    options: .regularExpression)
    }

    // MARK: - Helpers

    private func waitForReady(timeout: TimeInterval = 300, completion: @escaping () -> Void) {
        let deadline = Date().addingTimeInterval(timeout)
        func poll() {
            if FileManager.default.fileExists(atPath: configPath) {
                completion(); return
            }
            guard Date() < deadline else {
                DispatchQueue.main.async { self.status = .error("Server startup timed out") }
                return
            }
            Thread.sleep(forTimeInterval: 1.0)
            poll()
        }
        poll()
    }

    private func env() -> [String: String] {
        var e = ProcessInfo.processInfo.environment
        let home = NSHomeDirectory()
        e["PATH"] = "\(home)/.local/bin:/opt/homebrew/bin:/usr/local/bin:\(e["PATH"] ?? "/usr/bin:/bin")"
        return e
    }
}
