import Foundation
import Combine

@MainActor
class RobotViewModel: ObservableObject {
    @Published var statusText: String = "Idle"
    @Published var currentSpeaker: String = "-"
    @Published var activeProfiles: [(UUID, String)] = []
    
    // Dependencies
    private let audioManager = AudioStreamManager()
    private let inferenceService = SpeakerRecognitionService.shared
    private let clusterManager = IdentityClusterManager()
    
    private var audioStreamTask: Task<Void, Never>?
    
    init() {
        startListening()
    }
    
    func startListening() {
        if audioStreamTask != nil { return }
        
        statusText = "Listening..."
        
        audioStreamTask = Task {
            let stream = await audioManager.startStream()
            
            for await audioBuffer in stream {
                self.statusText = "Processing Audio..."
                
                // 1. Generate Embedding
                let embedding = await inferenceService.generateEmbedding(from: audioBuffer)
                
                if !embedding.isEmpty {
                    // 2. Identify Speaker
                    let speakerID = await clusterManager.identifySpeaker(embedding: embedding)
                    
                    // 3. Update UI
                    await updateUI(with: speakerID)
                } else {
                    self.statusText = "Inference Failed"
                }
                
                // Reset status to listening after brief processing UI update
                try? await Task.sleep(nanoseconds: 200_000_000) // 0.2s debounce
                self.statusText = "Listening..."
            }
        }
    }
    
    func stopListening() {
        audioStreamTask?.cancel()
        audioStreamTask = nil
        Task {
            await audioManager.stop()
        }
        statusText = "Stopped"
    }
    
    func resetMemory() {
        Task {
            await clusterManager.reset()
            await refreshProfiles()
            self.currentSpeaker = "-"
        }
    }
    
    private func updateUI(with speakerID: UUID) async {
        // Need to get the label from the manager again, or we could have returned it from identifySpeaker.
        // For now, let's just refresh the whole list and find the label.
        // Optimization: In a real app, identifySpeaker should return the label too.
        
        await refreshProfiles()
        
        if let profile = activeProfiles.first(where: { $0.0 == speakerID }) {
            self.currentSpeaker = profile.1
        } else {
            self.currentSpeaker = "Unknown ID"
        }
    }
    
    private func refreshProfiles() async {
        let profiles = await clusterManager.getProfiles()
        // Sort by label for easier reading
        self.activeProfiles = profiles.sorted(by: { $0.1 < $1.1 })
    }
}
