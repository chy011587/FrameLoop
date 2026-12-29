import AppKit

let app = NSApplication.shared
let studio = MainActor.assumeIsolated { Studio() }
app.delegate = studio
app.setActivationPolicy(.regular)
app.run()
