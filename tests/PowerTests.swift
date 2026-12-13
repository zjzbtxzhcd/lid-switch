import Foundation

@main struct PowerTests {
    static func main() {
        precondition(Mode.decode("System-wide power settings:\n SleepDisabled\t\t0\n sleep 10") == .normal)
        precondition(Mode.decode("   sleepdisabled  =  1\n") == .awake)
        precondition(Mode.decode("SleepDisabled: 1\nSleepDisabled 1") == .awake)
        for broken in ["", "sleep 1", " SleepDisabled 11", "SleepDisabled", "NoSleepDisabled 0",
                       "SleepDisabled 0\nSleepDisabled 1", "SleepDisabled 0 #n", "SleepDisabled 2"] {
            precondition(Mode.decode(broken) == nil, broken)
        }
        for mode in [Mode.normal, .awake] {
            precondition(mode.script == "do shell script \"/usr/bin/pmset -a disablesleep " + mode.rawValue + "\" with administrator privileges")
        }
        var state: Mode? = .normal
        var auth: Authorization = .accepted
        var attempts: [Mode] = []
        var ignoreChange = false
        let mock = Power(read: { state }, write: { target in
            attempts.append(target)
            if auth == .accepted && !ignoreChange { state = target }
            return auth
        })
        precondition(mock.change(from: .normal, to: .normal).1 == .already)
        precondition(mock.change(from: .awake, to: .normal).1 == .stale)
        precondition(attempts.isEmpty)
        precondition(mock.change(from: .normal, to: .awake) == (.awake, .changed))
        auth = .cancelled
        precondition(mock.change(from: .awake, to: .normal) == (.awake, .cancelled))
        auth = .denied
        precondition(mock.change(from: .awake, to: .normal) == (.awake, .denied))
        auth = .accepted
        ignoreChange = true
        precondition(mock.change(from: .awake, to: .normal) == (.awake, .unconfirmed))
        ignoreChange = false
        precondition(mock.change(from: .awake, to: .normal) == (.normal, .changed))
        state = nil
        precondition(mock.change(from: .normal, to: .awake) == (nil, .unreadable))
        precondition(attempts == [.awake,.normal,.normal,.normal,.normal])
        print("OK · decode, both transitions, conflicts, duplicate operation, cancellation, denial and readback")
    }
}
