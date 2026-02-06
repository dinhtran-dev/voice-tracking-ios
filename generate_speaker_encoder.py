import torch
import torch.nn as nn
import coremltools as ct
import os

# Define a lightweight Speaker Encoder Architecture
class SimpleSpeakerEncoder(nn.Module):
    def __init__(self):
        super(SimpleSpeakerEncoder, self).__init__()
        # Input: (Batch, 1, 16000) -> 1 second audio
        self.conv1 = nn.Conv1d(1, 64, kernel_size=3, stride=1, padding=1)
        self.relu = nn.ReLU()
        self.pool = nn.AdaptiveAvgPool1d(1)
        self.fc = nn.Linear(64, 192) # Embedding Dimension

    def forward(self, x):
        x = x.unsqueeze(1) # Add channel dim
        x = self.conv1(x)
        x = self.relu(x)
        x = self.pool(x)
        x = x.squeeze(2)
        x = self.fc(x)
        # L2 Normalization (Crucial for Cosine Similarity)
        return x / x.norm(dim=1, keepdim=True)

if __name__ == "__main__":
    print("Initializing model...")
    # Trace and Convert
    model = SimpleSpeakerEncoder()
    model.eval()
    dummy_input = torch.rand(1, 16000)
    print("Tracing model...")
    traced_model = torch.jit.trace(model, dummy_input)

    print("Converting to CoreML...")
    # Convert to CoreML
    mlmodel = ct.convert(
        traced_model,
        inputs=[ct.TensorType(name="audio", shape=(1, 16000))],
        outputs=[ct.TensorType(name="embedding")]
    )
    
    output_path = "SpeakerEncoder.mlpackage"
    mlmodel.save(output_path)
    print(f"✅ Saved {output_path}")
