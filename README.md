# NovaChat: Chat With Your Documents

NovaChat is a full-stack RAG (Retrieval-Augmented Generation) app. Upload a PDF and ask questions about it in plain English. Answers come only from your document, so the app doesn't make things up.

- **Frontend:** Flutter (Android, iOS, web)
- **Backend:** FastAPI + PostgreSQL
- **AI:** LangChain, Google Gemini, ChromaDB

> 🎥 Demo: _add your screen recording or GIF here_

---

## ✨ Features

### Authentication
- Sign up and log in with email and password, Google or GitHub
- JWT access and refresh tokens
- Passwords hashed with bcrypt
- Password reset with a one-time code sent by email

### Chat
- Create, rename and delete chat sessions
- Chat history is saved and can be reopened later
- Answers are formatted in Markdown (lists, tables, bold text)
- Layout adapts to phones, tablets and the web

### RAG pipeline
| Step | What it does |
|------|--------------|
| **Load** | Reads text PDFs with `pypdf` and `pdfplumber`. Scanned PDFs go through **Tesseract OCR**. |
| **Tables** | Turns tables into Markdown so each value stays with its row and column headers. |
| **Split** | Splits text into 1000-character chunks with 150 characters of overlap. Large tables are split by rows, with the header repeated in each part. |
| **Embed** | Creates embeddings with `gemini-embedding-001` and stores them in **ChromaDB**. Each user has their own collection. |
| **Deduplicate** | Each document gets an ID from a SHA-256 hash, so uploading the same file again doesn't create duplicate chunks. |
| **Rewrite** | Follow-up questions ("what about the second one?") are rewritten using the chat history so they can be searched on their own. |
| **Answer** | Gemini answers only from the passages it finds. If the answer isn't in the document, it says so. |

---

## 🏗️ Architecture

```
Flutter app
   │  (REST + JWT)
   ▼
FastAPI backend ──► PostgreSQL (users, sessions, messages)
   │
   ├─► Loader (pypdf / pdfplumber / Tesseract OCR)
   ├─► Splitter (LangChain text splitters)
   ├─► Gemini embeddings ──► ChromaDB (per-user collection)
   └─► Gemini chat model ──► grounded answer
```

---

## 📁 Project structure

```
RagChatApp/
├── backend/
│   ├── main.py            # FastAPI app entry point
│   ├── database.py        # SQLAlchemy + PostgreSQL setup
│   ├── models/            # Database models
│   ├── schemas/           # Pydantic schemas
│   ├── crud/              # Database operations
│   ├── routers/           # API routes (auth, chat, rag, password reset)
│   ├── security/          # JWT, password hashing, OAuth token checks
│   ├── services/          # LLM calls and email (OTP) service
│   ├── rag/               # Loader, splitter, embeddings, retriever, pipeline
│   └── vector_db/         # ChromaDB setup
└── frontend/chatapp/
    └── lib/
        ├── screens/       # Welcome, login, signup, home, password reset
        ├── widgets/       # Chat bubble, chat input, history drawer
        ├── services/      # API, auth and chat services
        └── utils/         # Theme, constants, responsive helpers
```

---

## 🚀 Getting started

### Prerequisites
- Python 3.11+
- Flutter SDK
- PostgreSQL
- [Tesseract OCR](https://github.com/tesseract-ocr/tesseract) and [Poppler](https://poppler.freedesktop.org/) (for scanned PDFs)
- A Google Gemini API key

### 1. Backend

```bash
cd backend
python -m venv venv
venv\Scripts\activate        # Windows
# source venv/bin/activate   # macOS / Linux
pip install -r requirements.txt
```

Create `backend/.env`:

```env
# Database
DB_HOST=localhost
DB_PORT=5432
DB_USER=your_user
DB_PASSWORD=your_password
DB_NAME=novachat

# Auth
SECRET_KEY=your_jwt_secret
GOOGLE_CLIENT_ID=your_google_client_id

# Gemini
GOOGLE_API_KEY=your_gemini_api_key
RAG_CHAT_MODEL=gemini-3.5-flash-lite        # optional
RAG_EMBEDDING_MODEL=gemini-embedding-001    # optional
RAG_CHROMA_DIR=./chroma                     # optional

# Email (for password reset codes)
SMTP_EMAIL=your_email
SMTP_PASSWORD=your_app_password

# OCR (only needed on Windows if they are not on PATH)
TESSERACT_PATH=C:/Program Files/Tesseract-OCR/tesseract.exe
POPPLER_PATH=C:/poppler/Library/bin
```

Run the server:

```bash
uvicorn main:app --reload
```

The API docs open at `http://localhost:8000/docs`.

### 2. Frontend

```bash
cd frontend/chatapp
flutter pub get
```

Create `frontend/chatapp/.env`:

```env
BASE_URL=http://10.0.2.2:8000     # Android emulator; use http://localhost:8000 for web
GOOGLE_SERVER_CLIENT_ID=your_google_server_client_id
GITHUB_CLIENT_ID=your_github_client_id
```

Run the app:

```bash
flutter run
```

---

## 🔌 Main API endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | `/auth/signup` | Sign up with email and password |
| POST | `/auth/login` | Log in with email and password |
| POST | `/auth/google/login` | Log in with Google |
| POST | `/auth/github/login` | Log in with GitHub |
| POST | `/auth/refresh` | Get a new access token |
| POST | `/auth/forgot-password` | Send a password reset code |
| POST | `/chat/sessions/create_session` | Start a new chat |
| GET | `/chat/sessions/get_sessions` | List your chats |
| GET | `/chat/sessions/{id}/messages` | Get the messages in a chat |
| POST | `/rag/upload` | Upload and index a PDF |
| POST | `/rag/query` | Ask a question about your document |

---

## 🛠️ Tech stack

**Frontend:** Flutter, Dio, Provider, flutter_secure_storage, flutter_markdown_plus, google_sign_in, flutter_web_auth_2

**Backend:** FastAPI, SQLAlchemy, PostgreSQL, python-jose (JWT), passlib (bcrypt), aiosmtplib

**AI / RAG:** LangChain, Google Gemini, ChromaDB, pypdf, pdfplumber, pytesseract, pdf2image

---

## 🔮 What's next
- More features coming soon 👀

---

## 👤 Author

**NotProGenus**. Feedback and suggestions are welcome!
