# TrueFile: AI-Powered Police Assistant 🚓

TrueFile is an advanced, AI-driven police reporting system designed to streamline and modernize the process of filing First Information Reports (FIRs) in India. By leveraging state-of-the-art Large Language Models (LLMs), Computer Vision, and a voice-first multilingual interface, TrueFile eliminates language barriers and formalizes raw citizen narratives into legally compliant police records (Form IF-1).

---

## 🌟 Key Features

### 1. Multilingual Voice-First Interface
- **Voice Input/Output**: Integrated with Speech-To-Text and Text-To-Speech systems to allow users to narrate their incidents hands-free.
- **Regional Language Support**: Fully supports Indian regional languages (Hindi, Marathi, Bengali, etc.). The AI automatically detects the language and replies in the exact same language.
- **Real-time Translation**: Uses deep-translator to bridge regional languages back to English for backend legal logic processing.

### 2. Automated KYC & Document Verification (OCR)
- **Aadhaar & PAN Analysis**: Users upload their national ID cards.
- **Computer Vision Pipeline**: The Python backend uses OpenCV to clean up blurry images before extraction.
- **Gemini 1.5 Flash Vision**: Extracts tabular data (Name, DOB) securely.
- **Cross-Verification**: Mathematically guarantees that the Aadhaar card name matches the PAN card name, and the user's Profile DOB matches the IDs exactly.

### 3. Official Form IF-1 Generation Parity
- **Groq Llama 3 70B Integration**: Maps the user's raw, conversational incident story into the 15 specific keys corresponding to the official Indian Police FIR Form-IF1 (Section 154 Cr.P.C).
- **Automated Penal Code Prediction**: The AI predicts the required Indian Penal Code (IPC) or Bharatiya Nyaya Sanhita (BNS) acts based on the crime described.
- **Temporal Reasoning**: Automatically converts relative times ("yesterday", "last week") into hard ISO calendar dates based on the system clock.

### 4. Dynamic PDF Exact-Layout Rendering
- **Draft Preview**: The Flutter frontend renders a perfectly structured UI layout mirroring the Form IF-1 before submission.
- **ReportLab PDF Engine**: The Python Flask backend generates an official PDF document that identically mimics the dotted-line visual structure of physical Police ledgers.

### 5. Comprehensive Evidence Management
- **MongoDB GridFS Storage**: Video, Audio, and Image evidence is chunked and stored directly within the MongoDB database, ensuring infinite scalability for large binary media files.

### 6. Role-Based Dashboards
- **Citizen Flow**: Citizens can view real-time feedback and tracking of their FIRs, rendering the exact IF-1 layout natively.
- **Admin Command**: Authorized police personnel have access to aggregate dashboards to action reports, view KYC status, and examine evidence.

---

## 📱 Application Workflow

1. **Registration & KYC**: The citizen registers and uploads their Aadhaar and PAN cards. The AI extracts and verifies their identity.
2. **Incident Reporting**: The citizen taps the microphone and casually narrates the incident in their native tongue to the AI Chatbot.
3. **AI Formalization**: The AI Chatbot asks clarifying questions (Time, Location, Suspects) until it has enough data. It then formally drafts the FIR in English.
4. **Review & Evidence**: The citizen previews the generated Form IF-1, attaches multimedia evidence (photos/videos), and submits the report.
5. **PDF Generation**: The backend locks the verified KYC identity to the report and physically draws the official PDF document.
6. **Police Action**: The FIR appears on the Admin Dashboard where officers can approve, reject, or assign the case.

---

## 🛠️ Tech Stack & Architecture

### Frontend (Mobile App)
- **Framework**: Flutter (Dart)
- **UI Design**: Premium Monochromatic Aesthetic (Deep Obsidian Black & Brilliant Gold) with Glassmorphism cards.
- **Key Packages**: `http`, `file_picker`, `flutter_tts`, `speech_to_text`, `url_launcher`.

### Backend (REST API Server)
- **Language**: Python 3.10+
- **Framework**: Flask (`flask`, `flask_cors`)
- **Database**: MongoDB Atlas (`pymongo`, `gridfs`)
- **PDF Generation**: ReportLab
- **AI Models**:
  - **Groq API**: `openai/gpt-oss-20b`, `qwen/qwen3.6-27b`, `llama-3.3-70b-versatile` (Fallback loop for high availability).
  - **Google Gemini API**: `gemini-1.5-flash` for multimodal OCR extraction.
- **Image Processing**: OpenCV, Pillow.

---

## 🎨 UI Design Tokens
- **Primary**: Deep Navy / Slate 900 (`#0F172A`)
- **Secondary**: Sky Blue (`#38BDF8`)
- **Success**: Emerald Green (`#10B981`)
- **Warning**: Amber (`#F59E0B`)
- **Typography**: Outfit (Headings) & Inter (Body).
