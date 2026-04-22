import pickle
import os
from deepface import DeepFace
from scipy.spatial.distance import cosine

# --- STEP 1: Load the Saved Embeddings ---
# We open the .pkl file and load it back into a Python dictionary.
embeddings_file = 'known_embeddings.pkl'

if not os.path.exists(embeddings_file):
    print(f"❌ Error: Could not find {embeddings_file}")
    exit()

with open(embeddings_file, 'rb') as file:
    known_faces_db = pickle.load(file)

print(f"📂 Loaded Database: {list(known_faces_db.keys())}")


# --- STEP 2: Get the 'Live' Face ---
# Imagine this is the cropped face YOLO just handed to us
test_image_path = "test_face.jpg" 

if not os.path.exists(test_image_path):
    print(f"❌ Error: Please put a photo named '{test_image_path}' in this folder.")
    exit()

print(f"\n🔍 Analyzing new face from: {test_image_path}...")


# --- STEP 3: Generate the 'Live' Embedding ---
# DeepFace looks at the new image and turns it into a vector (list of numbers)
try:
    live_result = DeepFace.represent(
        img_path=test_image_path, 
        model_name="Facenet", 
        detector_backend="mtcnn",
        enforce_detection=True
    )
    # Extract the actual list of numbers from the result
    live_embedding = live_result[0]["embedding"]
except Exception as e:
    print("❌ Could not find a face in the test image! Error:", e)
    exit()


# --- STEP 4: The Comparison Math ---
print("\n🧮 --- MATCHING RESULTS ---")

# We start by assuming everyone is a stranger
best_match = "Stranger"
lowest_distance = 1.0  # Start with a high distance (1.0 means totally different)

# The strictness level. FaceNet generally uses 0.40 for accuracy.
THRESHOLD = 0.40       

# Loop through everyone in your saved database
for name, saved_embedding in known_faces_db.items():
    
    # Calculate how 'far apart' the live face is from the saved face
    distance = cosine(live_embedding, saved_embedding)
    
    print(f"Distance to {name}: {distance:.4f}")
    
    # If this distance is the lowest one we have seen so far, remember it!
    if distance < lowest_distance:
        lowest_distance = distance
        
        # Did it beat our strict security threshold?
        if distance < THRESHOLD:
            best_match = name


# --- STEP 5: Final Security Decision ---
print("\n🛡️ --- FINAL DECISION ---")
if best_match == "Stranger":
    print(f"🚨 ALARM! No match found below the {THRESHOLD} threshold.")
    print("🚨 STRANGER DETECTED!")
else:
    print(f"✅ ACCESS GRANTED! Welcome home, {best_match}.")
    print(f"✅ Confidence Score: {lowest_distance:.4f} (Lower is better)")