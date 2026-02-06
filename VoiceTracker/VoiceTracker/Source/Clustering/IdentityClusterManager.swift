import Foundation

actor IdentityClusterManager {
    // Dictionary mapping UUID to a tuple of (Label, Centroid Vector, Count)
    private var profiles: [UUID: (label: String, centroid: [Float], count: Int)] = [:]
    
    private let similarityThreshold: Float = 0.85
    
    init() {}
    
    /// Returns a list of active profiles for debugging/UI.
    func getProfiles() -> [(UUID, String)] {
        return profiles.map { ($0.key, $0.value.label) }
    }
    
    /// Resets all memory.
    func reset() {
        profiles.removeAll()
        print("Memory reset.")
    }
    
    /// Identifies the speaker from an embedding.
    /// - Parameter embedding: The input speaker embedding.
    /// - Returns: The UUID of the identified speaker (existing or new).
    func identifySpeaker(embedding: [Float]) -> UUID {
        var bestMatchID: UUID?
        var bestSimilarity: Float = -1.0
        
        // Find the best matching profile by cosine similarity
        for (id, profile) in profiles {
            let sim = cosineSimilarity(profile.centroid, embedding)
            if sim > bestSimilarity {
                bestSimilarity = sim
                bestMatchID = id
            }
        }
        
        if let bestID = bestMatchID, bestSimilarity > similarityThreshold {
            updateCentroid(for: bestID, with: embedding)
            return bestID
        } else {
            return createNewProfile(with: embedding)
        }
    }
    
    private func updateCentroid(for id: UUID, with vector: [Float]) {
        guard let profile = profiles[id] else { return }
        
        let n = Float(profile.count)
        let newN = n + 1
        
        var newCentroid: [Float] = []
        for i in 0..<vector.count {
            let oldVal = profile.centroid[i]
            let newVal = vector[i]
            let avg = ((oldVal * n) + newVal) / newN
            newCentroid.append(avg)
        }
        
        let normalizedCentroid = normalize(newCentroid)
        profiles[id] = (profile.label, normalizedCentroid, profile.count + 1)
    }
    
    private func createNewProfile(with vector: [Float]) -> UUID {
        let id = UUID()
        let timestamp = Date().formatted(date: .omitted, time: .standard)
        let label = "Guest_\(timestamp)"
        
        let normalizedVector = normalize(vector)
        profiles[id] = (label, normalizedVector, 1)
        print("Created new profile: \(label)")
        return id
    }
    
    // MARK: - Math Helpers
    
    private func cosineSimilarity(_ v1: [Float], _ v2: [Float]) -> Float {
        guard v1.count == v2.count else { return 0 }
        
        var dot: Float = 0
        for i in 0..<v1.count {
            dot += v1[i] * v2[i]
        }
        
        let mag1 = sqrt(v1.reduce(0) { $0 + $1 * $1 })
        let mag2 = sqrt(v2.reduce(0) { $0 + $1 * $1 })
        
        if mag1 == 0 || mag2 == 0 { return 0 }
        
        return dot / (mag1 * mag2)
    }
    
    private func normalize(_ v: [Float]) -> [Float] {
        let mag = sqrt(v.reduce(0) { $0 + $1 * $1 })
        if mag == 0 { return v }
        return v.map { $0 / mag }
    }
}
