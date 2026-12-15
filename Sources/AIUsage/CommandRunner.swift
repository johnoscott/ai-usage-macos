import Foundation

/// Runs a command-line tool with a time limit and collects what it prints.
///
/// Both pipes are drained while the tool runs (a full pipe would stall it), and the run ends when the process
/// exits, not when its output closes: a tool can leave helpers behind that hold the pipes open.
///
/// `finishedWhen` ends a run early: it is asked about everything printed so far (standard output, then standard
/// error), and once it says the answer is complete the tool is stopped. `agy` needs this: signed out, it says so on
/// standard error and then waits for a browser sign-in that never comes.
enum CommandRunner {
    struct Output: Sendable {
        var status: Int32
        var stdout: Data
        var stderr: Data
        /// Stopped by `finishedWhen` rather than exiting by itself.
        var stoppedEarly = false
    }

    enum Failure: Error, Equatable {
        case timedOut
        case couldNotStart(String)
    }

    static func run(_ executable: URL, arguments: [String], environment: [String: String]? = nil,
                    directory: URL? = nil, timeout: Duration,
                    finishedWhen: (@Sendable (_ stdout: Data, _ stderr: Data) -> Bool)? = nil) async throws -> Output {
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        if let environment { process.environment = environment }
        if let directory { process.currentDirectoryURL = directory }
        process.standardInput = FileHandle.nullDevice

        let out = Pipe(), err = Pipe()
        process.standardOutput = out
        process.standardError = err
        let collected = Collected()
        let check: @Sendable () -> Void = {
            if let finishedWhen, !collected.stopped, finishedWhen(collected.stdout, collected.stderr) {
                collected.markStopped()
                process.terminate()
            }
        }
        out.fileHandleForReading.readabilityHandler = { collected.append($0.availableData, to: \.stdout); check() }
        err.fileHandleForReading.readabilityHandler = { collected.append($0.availableData, to: \.stderr); check() }

        let exited = AsyncStream<Int32>.makeStream()
        process.terminationHandler = { exited.continuation.yield($0.terminationStatus); exited.continuation.finish() }

        do { try process.run() } catch {
            out.fileHandleForReading.readabilityHandler = nil
            err.fileHandleForReading.readabilityHandler = nil
            throw Failure.couldNotStart(error.localizedDescription)
        }

        let pid = process.processIdentifier
        let watchdog = Task {
            try await Task.sleep(for: timeout)
            collected.markTimedOut()
            process.terminate()
            try await Task.sleep(for: .seconds(1))
            if process.isRunning { kill(pid, SIGKILL) }
        }

        var status: Int32 = -1
        for await code in exited.stream { status = code }
        watchdog.cancel()

        out.fileHandleForReading.readabilityHandler = nil
        err.fileHandleForReading.readabilityHandler = nil
        // Whatever arrived between the last handler call and exit.
        collected.append((try? out.fileHandleForReading.readToEnd()) ?? Data(), to: \.stdout)
        collected.append((try? err.fileHandleForReading.readToEnd()) ?? Data(), to: \.stderr)

        if collected.timedOut { throw Failure.timedOut }
        return Output(status: status, stdout: collected.stdout, stderr: collected.stderr,
                      stoppedEarly: collected.stopped)
    }

    /// Output gathered from the pipes' handlers, which run on their own queues.
    private final class Collected: @unchecked Sendable {
        private let lock = NSLock()
        private var data = Output(status: 0, stdout: Data(), stderr: Data())
        private var didTimeOut = false
        private var didStop = false

        func append(_ chunk: Data, to path: WritableKeyPath<Output, Data>) {
            guard !chunk.isEmpty else { return }
            lock.withLock { data[keyPath: path].append(chunk) }
        }
        func markTimedOut() { lock.withLock { didTimeOut = true } }
        func markStopped() { lock.withLock { didStop = true } }
        var stopped: Bool { lock.withLock { didStop } }
        var stdout: Data { lock.withLock { data.stdout } }
        var stderr: Data { lock.withLock { data.stderr } }
        var timedOut: Bool { lock.withLock { didTimeOut } }
    }
}
