
from sqlalchemy import Boolean, Column, String, Text, DateTime
from sqlalchemy.sql import func

from app.database import Base


class Task(Base):
    __tablename__ = "tasks"

    id = Column(String(36), primary_key=True, index=True)

    title = Column(String(200), nullable=False)
    description = Column(Text, default="")

    priority = Column(String(20), default="Medium")
    due_date = Column(String(50), default="")

    is_completed = Column(Boolean, default=False)

    updated_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now()
    )

    is_deleted = Column(Boolean, default=False)
