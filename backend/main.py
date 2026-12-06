import json
import logging
from urllib.request import urlopen

from fastapi import FastAPI, HTTPException
from database import Base, engine
from fastapi.middleware.cors import CORSMiddleware

# Enable INFO-level application logs
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(name)s | %(message)s"
)

logging.getLogger().setLevel(logging.INFO)
logging.getLogger("routers.ragrouter").setLevel(logging.INFO)

from routers.general import router as general_router
from routers.google_auth import router as google_router
from routers.github_auth import router as github_router
from routers.chat import router as chat_router
from routers.normal_auth import router as normal_router
from routers.ragrouter import router as rag_router
from routers.pass_reset import router as password_reset_router

from models.user import User
from models.chat_session import ChatSession
from models.messages import Message
from models.pass_reset import PasswordResetOTP


app = FastAPI(
    title="NovaChat API",
    version="1.0.0"
)

Base.metadata.create_all(bind=engine)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"]
)


# TEMPORARY: Check Render outbound IP and location
@app.get("/debug/outbound-ip")
def check_outbound_ip():
    try:
        with urlopen(
            "https://ipinfo.io/json",
            timeout=10
        ) as response:
            return json.loads(response.read())

    except Exception as e:
        raise HTTPException(
            status_code=502,
            detail=f"Outbound IP check failed: {str(e)}"
        )


app.include_router(general_router)
app.include_router(google_router)
app.include_router(github_router)
app.include_router(chat_router)
app.include_router(normal_router)
app.include_router(rag_router)
app.include_router(password_reset_router)

