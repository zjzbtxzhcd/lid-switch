import Foundation

// This flag is global. A missing or ambiguous reading is deliberately not "off".
enum Mode: String, Equatable {
    case normal = "0", awake = "1"

    static func decode(_ text: String) -> Mode? {
        var values: [Mode] = []
        for line in text.split(whereSeparator: { $0.isNewline }) {
            let parts = line.split { $0.isWhitespace || $0 == ":" || $0 == "=" }
            guard parts.first?.lowercased() == "sleepdisabled" else { continue }
            guard parts.count == 2, let mode = Mode(rawValue: String(parts[1])) else { return nil }
            values.append(mode)
        }
        guard let first = values.first, values.allSatisfy({ $0 == first }) else { return nil }
        return first
    }

    var label: String { self == .normal ? "系统管理休眠" : "保持运行" }

    // Keep the privileged operation constant. No user input, environment-based
    // executables, downloaded code, stored credentials or privileged helper.
    var script: String {
        switch self {
        case .normal: return #"do shell script "/usr/bin/pmset -a disablesleep 0" with administrator privileges"#
        case .awake: return #"do shell script "/usr/bin/pmset -a disablesleep 1" with administrator privileges"#
        }
    }
}

enum Authorization: Equatable { case accepted, cancelled, denied }
enum Transition: Equatable {
    case changed, already, unreadable, stale, cancelled, denied, unconfirmed
    var notice: String {
        switch self {
        case .changed: return "设置已更新，已重新核对系统状态。"
        case .already: return "当前已经是这个模式。"
        case .unreadable: return "读不到系统设置，请刷新后再试。"
        case .stale: return "系统状态有变化，请核对后重新选择。"
        case .cancelled: return "已取消授权。"
        case .denied: return "系统未允许切换，请检查管理员权限。"
        case .unconfirmed: return "更改后未能确认状态，请刷新并核对。"
        }
    }
}

struct Power {
    let read: () -> Mode?
    let write: (Mode) -> Authorization

    func change(from previous: Mode?, to target: Mode) -> (Mode?, Transition) {
        guard let current = read(), let previous = previous else { return (nil, .unreadable) }
        guard current == previous else { return (current, .stale) }
        if current == target { return (current, .already) }
        let auth = write(target)
        let checked = read()
        switch auth {
        case .cancelled: return (checked, .cancelled)
        case .denied: return (checked, .denied)
        case .accepted: return (checked, checked == target ? .changed : .unconfirmed)
        }
    }

    private static func run(_ binary: String, _ args: [String]) -> (Int32, String) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: binary)
        task.arguments = args
        let result = Pipe()
        task.standardOutput = result
        task.standardError = result
        task.standardInput = FileHandle.nullDevice
        do { try task.run() } catch { return (-1, "") }
        let bytes = result.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        return (task.terminationStatus, String(decoding: bytes, as: UTF8.self))
    }

    static let system = Power(
        read: {
            let (code, text) = run("/usr/bin/pmset", ["-g"])
            return code == 0 ? Mode.decode(text) : nil
        },
        write: { target in
            let (code, text) = run("/usr/bin/osascript", ["-e", target.script])
            if code == 0 { return .accepted }
            return text.contains("(-128)") ? .cancelled : .denied
        }
    )
}
