# FinChat Analyzer

AI-Powered Financial Document Analysis with RAG Technology

## 🚀 Quick Start

### Prerequisites
- Flutter 3.19+
- Node.js 20+
- Firebase & Supabase accounts
- Groq API key
- Qdrant instance

### Backend Setup
```bash
cd lib/backend
npm install
echo "QDRANT_ENDPOINT=your_endpoint
QDRANT_API_KEY=your_key
GROQ_API_KEY=your_groq_key" > .env
node server.js
```

### Mobile App Setup
```bash
flutter pub get
# Add Firebase configs:
# - android/app/google-services.json
# - ios/Runner/GoogleService-Info.plist
flutter run
```

## 📁 Project Structure
```
finchat_analyzer/
├── lib/
│   ├── backend/          # Node.js RAG server
│   ├── screens/          # Flutter UI
│   ├── providers/        # State management
│   └── main.dart
├── android/              # Android config
├── ios/                  # iOS config
└── pubspec.yaml         # Dependencies
```

## 🔧 API Endpoints
- `GET /api/health` - Health check
- `POST /api/finchat` - Ask questions
- `POST /api/index` - Index PDFs

## 🌟 Features
- 📄 PDF upload & auto-indexing
- 🤖 AI Q&A with Groq LLM
- 🔍 Semantic search via Qdrant
- 🔐 Firebase authentication
- ☁️ Supabase storage
- 📱 Beautiful Flutter UI

## 📦 Build
```bash
# Android
flutter build apk --release

# iOS
flutter build ipa --release
```

## 📄 License
MIT

---

**Made with ❤️ | [Report Issues](https://github.com/yourusername/finchat-analyzer/issues)**
