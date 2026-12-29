import SwiftUI

@main
struct ClauApp: App {
    @StateObject private var audio = AudioEngine()
    @StateObject private var midi = MIDIInput()
    @StateObject private var store = Store()
    @StateObject private var progress = LessonProgress(defaults: ClauApp.isTest ? (UserDefaults(suiteName: "prova") ?? .standard) : .standard)

    /// Les proves automàtiques obren l'app amb «-prova»: sense micròfon i sense desar el progrés.
    static let isTest = ProcessInfo.processInfo.arguments.contains("-prova")

    var body: some Scene {
        WindowGroup {
            CourseView()
                .fontDesign(.rounded)
                .onAppear {
                    if ClauApp.isTest {
                        progress.reset()
                        #if DEBUG
                        // Les proves de les compres hi arriben amb unes quantes lliçons fetes: «-fetes 51».
                        let args = ProcessInfo.processInfo.arguments
                        if let i = args.firstIndex(of: "-fetes"), i + 1 < args.count, let n = Int(args[i + 1]) {
                            Course.allLessons.prefix(n).forEach(progress.complete)
                        }
                        #endif
                    } else {
                        midi.start()
                    }
                }
                .environmentObject(audio)
                .environmentObject(midi)
                .environmentObject(progress)
                .environmentObject(store)
                .preferredColorScheme(.light)
        }
    }
}
