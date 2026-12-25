// Offline General MIDI rendering on macOS. Usage: swift tools/render_midi.swift input.mid output.wav
import AVFoundation
import AudioToolbox

enum Failure: Error { case invalidMIDI, empty, render, silent, outputExists }
func render(_ input: URL, _ output: URL) throws {
    guard !FileManager.default.fileExists(atPath: output.path) else { throw Failure.outputExists }
    guard try Data(contentsOf: input).prefix(4) == Data("MThd".utf8) else { throw Failure.invalidMIDI }
    let engine = AVAudioEngine()
    let desc = AudioComponentDescription(componentType: kAudioUnitType_MusicDevice,
        componentSubType: kAudioUnitSubType_DLSSynth, componentManufacturer: kAudioUnitManufacturer_Apple,
        componentFlags: 0, componentFlagsMask: 0)
    let bank = AVAudioUnitMIDIInstrument(audioComponentDescription: desc)
    engine.attach(bank)
    let stereo = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
    let mono = AVAudioFormat(standardFormatWithSampleRate: 22050, channels: 1)!
    engine.connect(bank, to: engine.mainMixerNode, format: stereo)
    let sequence = AVAudioSequencer(audioEngine: engine)
    try sequence.load(from: input, options: [])
    for track in sequence.tracks { track.destinationAudioUnit = bank }
    let duration = sequence.tracks.map { $0.lengthInSeconds }.max() ?? 0
    guard duration > 0 && duration < 3600 else { throw Failure.empty }
    // Leave headroom for simultaneous MIDI instruments before quantization.
    engine.mainMixerNode.outputVolume = 0.3875
    try engine.enableManualRenderingMode(.offline, format: mono, maximumFrameCount: 512)
    try engine.start()
    defer { sequence.stop(); engine.stop() }
    sequence.prepareToPlay()
    try sequence.start()
    let buffer = AVAudioPCMBuffer(pcmFormat: mono, frameCapacity: 512)!
    let settings: [String: Any] = [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 22050,
        AVNumberOfChannelsKey: 1, AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false]
    let file = try AVAudioFile(forWriting: output, settings: settings)
    let end = AVAudioFramePosition(duration * mono.sampleRate)
    var audible = false
    while engine.manualRenderingSampleTime < end {
        let count = AVAudioFrameCount(min(512, end - engine.manualRenderingSampleTime))
        guard try engine.renderOffline(count, to: buffer) == .success, buffer.frameLength > 0 else { throw Failure.render }
        if !audible {
            audible = (0..<Int(buffer.frameLength)).contains { abs(buffer.floatChannelData![0][$0]) > 0.0001 }
        }
        try file.write(from: buffer)
    }
    guard audible else { throw Failure.silent }
    print(input.lastPathComponent, duration, "seconds")
}
do {
    guard CommandLine.arguments.count == 3 else { throw Failure.invalidMIDI }
    try render(URL(fileURLWithPath: CommandLine.arguments[1]), URL(fileURLWithPath: CommandLine.arguments[2]))
} catch {
    fputs("MIDI render failed: \(error)\n", stderr)
    exit(1)
}
