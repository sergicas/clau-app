import Foundation

// Fa sonar «en sec» (sense altaveu) el que sona a cada pas del curs, amb el mateix sintetitzador de l'app (PianoTone),
// i diu si satura. L'app no talla en sec: per sobre de 0,8 arrodoneix (SoftLimit) i mai no passa d'1. Però si la suma
// de notes passa d'1 sovint, el limitador treballa massa i se sent apagat: el pic és el de la suma, abans del limitador.
// Dues maneres per pas: «escolta» (l'app toca l'exemple, amb el pols) i «toca» (l'alumne toca bé a la pantalla, amb el pols).
// proves/so.sh [lliçó]   → build/so/so.txt, i un .wav de cada pas de la lliçó demanada.

let rate = 48_000.0

struct Voice { let tone: PianoTone; let start: Double }

/// El que sona: les notes, amb el guany de l'app, i els cops del pols.
func voices(_ tones: [Tone], beat: Double, meter: Int, student: Bool) -> [Voice] {
    var result: [Voice] = []
    var at = Double(meter) * beat
    let total = tones.reduce(0) { $0 + $1.beats }
    for tick in 0..<(meter + Int(total.rounded(.up))) {
        let accent = tick % meter == 0
        result.append(Voice(tone: PianoTone(frequency: accent ? 1568 : 1046.5, duration: 0.035, gain: accent ? 0.30 : 0.22), start: Double(tick) * beat))
    }
    for tone in tones {
        if !tone.rest {
            // L'app: 0,32 per nota i 0,2 a cada nota d'un acord. L'alumne: cada tecla de la pantalla, 0,32 (0,2 als passos amb acords), i s'aixeca just abans del final.
            let gain: Float = student ? (tones.contains { !$0.chord.isEmpty } ? 0.2 : 0.32) : (tone.chord.isEmpty ? 0.32 : 0.2)
            for (midi, written) in [(tone.midi, tone.written)] + tone.others.map({ ($0.midi, $0.written) }) {
                let length = student ? (written - 0.15) * beat : written * beat * 0.92
                result.append(Voice(tone: PianoTone(frequency: Music.frequency(midi), duration: length, gain: gain), start: at))
            }
        }
        at += tone.beats * beat
    }
    return result
}

func render(_ voices: [Voice]) -> [Float] {
    let end = voices.map { $0.start + $0.tone.totalDuration }.max() ?? 0
    var out = [Float](repeating: 0, count: Int(end * rate) + 1)
    for voice in voices {
        let first = Int(voice.start * rate)
        for i in 0..<Int(voice.tone.totalDuration * rate) where first + i < out.count {
            out[first + i] += voice.tone.sample(at: Double(i) / rate)
        }
    }
    return out
}

func writeWav(_ samples: [Float], to path: String) {
    var data = Data()
    func add<T>(_ value: T) { withUnsafeBytes(of: value) { data.append(contentsOf: $0) } }
    let count = UInt32(samples.count * 2)
    data.append("RIFF".data(using: .ascii)!); add(UInt32(36) + count); data.append("WAVEfmt ".data(using: .ascii)!)
    add(UInt32(16)); add(UInt16(1)); add(UInt16(1)); add(UInt32(rate)); add(UInt32(rate * 2)); add(UInt16(2)); add(UInt16(16))
    data.append("data".data(using: .ascii)!); add(count)
    for s in samples { add(Int16(max(-1, min(1, s)) * 32767)) }
    try? data.write(to: URL(fileURLWithPath: path))
}

let wanted = CommandLine.arguments.count > 1 ? Int(CommandLine.arguments[1]) : nil
try? FileManager.default.createDirectory(atPath: "build/so", withIntermediateDirectories: true)
print("Pic: el màxim de la suma (per sobre de 1,00 l'app talla). Tallat: part del temps que sona tallat.")
print("Avís si el pic passa d'1,00 i més de l'1 per mil del temps queda tallat.\n")
var warnings: [String] = []
for lesson in Course.allLessons {
    for (index, step) in lesson.steps.enumerated() {
        let tones: [Tone], bpm: Double, meter: Int
        switch step {
        case .listen(_, let t, let b, let k, _): tones = t; bpm = b; meter = k.score?.meter ?? 4
        case .rhythm(_, let t, let b, _, let k): tones = t; bpm = b; meter = k.score?.meter ?? 4
        default: continue
        }
        let isRhythm: Bool = { if case .rhythm = step { return true } else { return false } }()
        for student in isRhythm ? [false, true] : [false] {
            let samples = render(voices(tones, beat: 60 / bpm, meter: meter, student: student))
            let peak = samples.map { abs($0) }.max() ?? 0
            let clipped = Double(samples.filter { abs($0) > 1 }.count) / Double(max(samples.count, 1))
            let way = student ? "toca" : "escolta"
            let line = String(format: "L%02d pas %2d %-7@ pic %.2f  tallat %5.2f %%", lesson.number, index + 1, way as NSString, peak, clipped * 100)
            if wanted == nil || wanted == lesson.number { print(line) }
            if peak > 1, clipped > 0.001 { warnings.append(line) }
            if wanted == lesson.number {
                writeWav(samples.map(SoftLimit.apply), to: String(format: "build/so/l%02d-pas%02d-%@.wav", lesson.number, index + 1, way))
            }
        }
    }
}
print(warnings.isEmpty ? "\nCap pas no satura." : "\nAvisos (\(warnings.count)):\n" + warnings.joined(separator: "\n"))
