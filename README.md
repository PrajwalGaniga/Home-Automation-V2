# Home-Automation-V2 (HomeGuard AI)

HomeGuard AI is a comprehensive home security monitoring system that integrates AI-powered anomaly detection, real-time alerting, and multi-channel escalation to ensure your home stays safe. 

## 🚀 Features

- **Real-Time Video Processing**: Integrates AI models (e.g., YOLOv8, MediaPipe) to detect potential security threats such as unknown visitors, unattended stoves, or falls.
- **Instant Alerts**: WebSockets ensure the frontend dashboard updates immediately upon a triggered alert.
- **Automated Escalation**: Uses Twilio to send SMS notifications and initiate emergency phone calls automatically to predefined contacts.
- **Cross-Platform Support**: Comes with a robust FastAPI backend and a responsive Flutter mobile app for seamless monitoring anywhere.

## 🛠 Prerequisites

Before starting, make sure you have the following installed:
- Python 3.10+
- Flutter SDK (for the mobile application)
- MongoDB (running locally or via Atlas)
- Twilio Account (for SMS and Voice Calling features)

## ⚙️ Setup & Installation

### 1. Backend Setup

The backend is built with FastAPI and runs on Python.

1. Navigate to the `homeguard-backend` directory:
   ```bash
   cd homeguard-backend
   ```
2. Create and activate a Python virtual environment:
   ```bash
   python -m venv venv
   # On Windows
   venv\Scripts\activate
   # On macOS/Linux
   source venv/bin/activate
   ```
3. Install the dependencies:
   ```bash
   pip install -r requirements.txt
   ```
4. Set up your environment variables by copying the example file:
   ```bash
   cp .env.example .env
   ```
5. Open the `.env` file and fill in your Twilio credentials, MongoDB URI, and other required settings:
   ```ini
   MONGODB_URI=mongodb://localhost:27017
   TWILIO_ACCOUNT_SID=your_twilio_sid
   TWILIO_AUTH_TOKEN=your_twilio_auth_token
   TWILIO_PHONE_NUMBER=your_twilio_phone_number
   # Other settings...
   ```
6. Start the backend server:
   ```bash
   uvicorn main:app --reload
   ```

### 2. Frontend (Flutter App) Setup

The mobile application provides a real-time dashboard for monitoring alerts.

1. Navigate to the `homeguard-app` directory:
   ```bash
   cd homeguard-app
   ```
2. Install Flutter dependencies:
   ```bash
   flutter pub get
   ```
3. Run the app on your preferred device or emulator:
   ```bash
   flutter run
   ```

## 🎥 Running the Demo

The system includes a demo mode that bypasses authentication and allows you to simulate alerts by uploading sample videos.
1. Access the web control panel at `http://localhost:8000/`.
2. Use the provided interface to upload a scenario video (e.g., stove, fall, door).
3. Watch the real-time processing and see the simulated alerts fire!
4. The system will automatically escalate via SMS and Twilio voice calls based on your `.env` configuration.

## 📝 Important Notes

- **API Keys**: Ensure your API keys are kept safely in your `.env` file. They are excluded from version control for your security.
- **Heavy Models**: Due to their large file size, trained AI models (`.pt`, `.onnx`, etc.) are not pushed to this repository. You will need to download or train these models independently and place them in the correct directories as configured in the backend.

## 📄 License

This project is licensed under the MIT License.
