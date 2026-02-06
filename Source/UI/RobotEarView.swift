import SwiftUI

struct RobotEarView: View {
    @StateObject var vm = RobotViewModel()
    
    var body: some View {
        VStack(spacing: 20) {
            // Header
            Text("Robot Ear")
                .font(.largeTitle)
                .bold()
                .padding(.top)
            
            // Status Indicator
            HStack {
                Circle()
                    .fill(vm.statusText.contains("Listening") ? Color.green : Color.orange)
                    .frame(width: 12, height: 12)
                Text(vm.statusText)
                    .font(.headline)
                    .foregroundColor(.gray)
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(10)
            
            // Main Speaker Display
            VStack {
                Text("Current Speaker")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(vm.currentSpeaker)
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .foregroundColor(.blue)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(20)
            .padding(.horizontal)
            
            // Memory / Profile List
            VStack(alignment: .leading) {
                HStack {
                    Text("Memory Bank")
                        .font(.headline)
                    Spacer()
                    Text("\(vm.activeProfiles.count) profiles")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(vm.activeProfiles, id: \.0) { profile in
                            HStack {
                                Text(profile.1) // Label
                                    .font(.system(.body, design: .monospaced))
                                Spacer()
                                Text(profile.0.uuidString.prefix(4))
                                    .font(.caption2)
                                    .foregroundColor(.gray)
                            }
                            .padding()
                            .background(Color(.white))
                            .cornerRadius(8)
                            .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
                        }
                    }
                    .padding()
                }
                .background(Color(.systemGray6).opacity(0.5))
                .cornerRadius(12)
            }
            .padding()
            
            Spacer()
            
            // Controls
            Button(action: {
                vm.resetMemory()
            }) {
                HStack {
                    Image(systemName: "trash")
                    Text("Reset Memory")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.red.opacity(0.1))
                .foregroundColor(.red)
                .cornerRadius(12)
            }
            .padding(.horizontal)
            .padding(.bottom)
        }
        .onAppear {
            // Ensure listening starts on appear if not already? ViewModel init handles it.
        }
    }
}

// Preview Logic - Dummy Data if needed, but standard preview works for empty state.
struct RobotEarView_Previews: PreviewProvider {
    static var previews: some View {
        RobotEarView()
    }
}
