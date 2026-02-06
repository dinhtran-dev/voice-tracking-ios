import AVFoundation

actor AudioStreamManager {
    private let engine = AVAudioEngine()
    private var buffer: [Float] = []
    private let bufferSize = 16000 // 1 second at 16kHz
    private let silenceThreshold: Float = 0.01
    
    enum AudioError: Error {
        case engineStartFailed
        case permissionDenied
    }
    
    func startStream() -> AsyncStream<[Float]> {
        AsyncStream { continuation in
            #if os(iOS)
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.record, mode: .measurement, options: .duckOthers)
                try session.setActive(true, options: .notifyOthersOnDeactivation)
            } catch {
                print("Failed to configure AVAudioSession: \(error)")
            }
            #endif
            
            let inputNode = engine.inputNode
            let format = inputNode.inputFormat(forBus: 0)
            
            // We want 16kHz, Mono, Float32
            // Note: The input node might not support setting format directly on input, 
            // but we can tap it and convert or request a specific format for the tap.
            // For simplicity in this MVP, we'll try to tap with the desired format.
            // If the hardware native format is different, AVAudioEngine's tap handles conversion usually.
            
            let desiredFormat = AVAudioFormat(commonFormat: .pcmFormatFloat32,
                                              sampleRate: 16000,
                                              channels: 1,
                                              interleaved: false)!
            
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: desiredFormat) { [weak self] (buffer, time) in
                guard let self = self else { return }
                
                Task {
                    await self.process(buffer: buffer, continuation: continuation)
                }
            }
            
            do {
                try engine.start()
            } catch {
                print("Error starting audio engine: \(error)")
                continuation.finish()
            }
            
            // Handle termination
            continuation.onTermination = { [weak self] _ in
                Task {
                    await self?.stop()
                }
            }
        }
    }
    
    func stop() {
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        buffer.removeAll() // Clear buffer on stop
    }
    
    private func process(buffer: AVAudioPCMBuffer, continuation: AsyncStream<[Float]>.Continuation) {
        guard let channelData = buffer.floatChannelData else { return }
        let channelPointer = channelData[0] // Mono, so just take channel 0
        let frameLength = Int(buffer.frameLength)
        
        let samples = UnsafeBufferPointer(start: channelPointer, count: frameLength)
        self.buffer.append(contentsOf: samples)
        
        // Check if we have enough data for a chunk
        while self.buffer.count >= bufferSize {
            let chunk = Array(self.buffer.prefix(bufferSize))
            self.buffer.removeFirst(bufferSize)
            
            if calculateRMS(chunk) >= silenceThreshold {
                continuation.yield(chunk)
            } else {
                // Drop silence, maybe log or just ignore
                // print("Silence detected, dropping chunk")
            }
        }
    }
    
    private func calculateRMS(_ samples: [Float]) -> Float {
        var sum: Float = 0.0
        for sample in samples {
            sum += sample * sample
        }
        return sqrt(sum / Float(samples.count))
    }
}
