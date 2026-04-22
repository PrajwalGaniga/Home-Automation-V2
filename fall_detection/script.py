import tensorflow as tf
import tensorflow_hub as hub
import numpy as np
import cv2
import argparse
import os

def load_models(model_weights_path):
    print("Loading MoveNet Thunder...")
    movenet_module = hub.load("https://tfhub.dev/google/movenet/singlepose/thunder/4")
    movenet = movenet_module.signatures['serving_default']

    print("Initializing Fall Classifier...")
    model = tf.keras.models.Sequential([
        tf.keras.layers.Input(shape=(51,)),
        tf.keras.layers.Dense(64, activation='relu'),
        tf.keras.layers.Dropout(0.2),
        tf.keras.layers.Dense(32, activation='relu'),
        tf.keras.layers.Dense(1, activation='sigmoid')
    ])
    model.compile(optimizer='adam', loss='binary_crossentropy', metrics=['accuracy'])
    
    if os.path.exists(model_weights_path):
        model.load_weights(model_weights_path)
        print(f"Loaded weights from {model_weights_path}")
    else:
        print("⚠️ Warning: No weights found. Model will use random initialization.")
        
    return movenet, model

def predict_fall(image_path, movenet, fall_model):
    if not os.path.exists(image_path):
        print(f"Error: Could not find image at {image_path}")
        return

    # Read and force 3 channels (RGB) to handle PNGs safely
    img_raw = tf.io.read_file(image_path)
    img = tf.image.decode_image(img_raw, channels=3, expand_animations=False)
    
    # Resize and pad to 256x256 for MoveNet Thunder
    input_img = tf.image.resize_with_pad(img, 256, 256)
    input_img = tf.cast(tf.expand_dims(input_img, axis=0), dtype=tf.int32)
    
    # MoveNet Inference
    outputs = movenet(input_img)
    keypoints = outputs['output_0'].numpy()[0, 0, :, :] # 17 keypoints
    
    # AI Classifier Prediction
    input_features = keypoints.flatten().reshape(1, 51)
    ai_prob = fall_model.predict(input_features, verbose=0)[0][0]
    
    # Rule-based fallback (Nose Y vs Hip Y)
    nose_y = keypoints[0, 0]
    hip_y = (keypoints[11, 0] + keypoints[12, 0]) / 2
    
    # Logic: Fall if Nose is below Hips OR AI model is confident
    is_fall = (nose_y > hip_y and hip_y > 0) or ai_prob > 0.5
    status = "FALL DETECTED" if is_fall else "NORMAL"
    
    # Display the result
    display_img = cv2.imread(image_path)
    if display_img is None: 
        # Fallback if cv2 fails to read it (e.g., weird formats)
        display_img = img.numpy()
        display_img = cv2.cvtColor(display_img, cv2.COLOR_RGB2BGR)

    color = (0, 0, 255) if is_fall else (0, 255, 0)
    cv2.putText(display_img, f"{status} ({ai_prob*100:.1f}%)", (20, 40), 
                cv2.FONT_HERSHEY_SIMPLEX, 0.8, color, 2)
    
    # Show image locally
    print(f"\nResult for {os.path.basename(image_path)}: {status}")
    cv2.imshow("Fall Detection System", display_img)
    cv2.waitKey(0) # Press any key to close the window
    cv2.destroyAllWindows()

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Elderly Fall Detection using MoveNet and Keras")
    parser.add_argument('-i', '--image', required=True, help="Path to the input image file (PNG/JPG)")
    parser.add_argument('-m', '--model', default='fall_detection_classifier.h5', help="Path to the trained .h5 weights file")
    
    args = parser.parse_args()
    
    # Load systems
    movenet_model, classifier_model = load_models(args.model)
    
    # Run prediction
    predict_fall(args.image, movenet_model, classifier_model)