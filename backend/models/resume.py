from sqlalchemy import Column, Integer, String, Text, ForeignKey, DateTime
from sqlalchemy.sql import func
from database import Base


class Resume(Base):
    """One resume per user, used to match and discuss jobs."""

    __tablename__ = "resumes"

    id         = Column(Integer, primary_key=True, index=True)
    user_id    = Column(
        Integer,
        ForeignKey("users.id"),
        nullable=False,
        unique=True,
        index=True
    )
    filename   = Column(String(255), nullable=False)
    content    = Column(Text, nullable=False)
    # Profile extracted by the AI, stored as JSON text
    profile    = Column(Text, nullable=False)
    updated_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now()
    )
