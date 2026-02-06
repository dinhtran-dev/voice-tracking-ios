import Foundation

actor IdentityClusterManager {
    // Dictionary mapping UUID to a tuple of (Label, Centroid Vector)
    // We also track a count to compute the weighted average correctly, 
    // although the prompt just said "weighted average" which implies we need to know N or just keep a running average.
    // For simplicity and robustness, standard running average: new_centroid = (old_centroid * N + new_vector) / (N + 1)
    // But the prompt said "Update centroid with new vector (weighted average)".
    // Let's store the count to do it properly.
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
        
        // 1. Iterate all profiles to find the best match
        for (id, profile) in profiles {
            let sim = cosineSimilarity(profile.centroid, embedding)
            if sim > bestSimilarity {
                bestSimilarity = sim
                bestMatchID = id
            }
        }
        
        // 2. Check Threshold
        if let bestID = bestMatchID, bestSimilarity > similarityThreshold {
            // Match found -> Update centroid
            updateCentroid(for: bestID, with: embedding)
            return bestID
        } else {
            // No match -> Create new user
            return createNewProfile(with: embedding)
        }
    }
    
    private func updateCentroid(for id: UUID, with vector: [Float]) {
        guard var profile = profiles[id] else { return }
        
        // Simple moving average or true mean logic
        // New Mean = (Old Mean * N + New Vector) / (N + 1)
        let n = Float(profile.count)
        let newN = n + 1
        
        // Element-wise update
        var newCentroid: [Float] = []
        for i in 0..<vector.count {
            let oldVal = profile.centroid[i]
            let newVal = vector[i]
            let avg = ((oldVal * n) + newVal) / newN
            newCentroid.append(avg)
        }
        
        // Normalize the new centroid? 
        // Cosine similarity usually benefits from normalized vectors.
        // The prompt doesn't explicitly ask for re-normalization, but it's good practice for "centroid".
        // Let's normalize it to keep it on the unit hypersphere.
        let normalizedCentroid = normalize(newCentroid)
        
        profiles[id] = (profile.label, normalizedCentroid, profile.count + 1)
        // print("Updated profile \(profile.label) (Count: \(profile.count + 1))")
    }
    
    private func createNewProfile(with vector: [Float]) -> UUID {
        let id = UUID()
        let timestamp = Date().formatted(date: .omitted, time: .standard)
        let label = "Guest_\(timestamp)"
        
        // Normalize just in case, though encoder output should be normalized.
        let normalizedVector = normalize(vector)
        
        profiles[id] = (label, normalizedVector, 1)
        print("Created new profile: \(label)")
        return id
    }
    
    // MARK: - Math Helpers
    
    private func cosineSimilarity(_ v1: [Float], _ v2: [Float]) -> Float {
        // Dot product
        // Assuming vectors are normalized? The prompt says "result 1.0 is identical".
        // If they are normalized, Dot Product == Cosine Similarity.
        // The Python model output has L2 normalization: `return x / x.norm(dim=1, keepdim=True)`
        // So safe to assume inputs are normalized.
        // We ensure centroids are normalized on update.
        
        guard v1.count == v2.count else { return 0 }
        
        var dot: Float = 0
        for i in 0..<v1.count {
            dot += v1[i] * v2[i]
        }
        
        // If not normalized, we'd divide by (mag1 * mag2).
        // Let's do the full calc just to be safe if inputs drift or aren't perfectly normalized.
        // Optimization: if we trust normalization, we can skip magnitude calc.
        // Given "MVP", let's be robust.
        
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
