
from datetime import datetime, timezone
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


class TaskCreate(BaseModel):
    id: str = Field(min_length=1, max_length=36)
    title: str = Field(min_length=1, max_length=200)
    description: str = ""
    priority: Literal["Low", "Medium", "High"] = "Medium"
    due_date: str = ""

    is_completed: bool = False

    updated_at: datetime = Field(
    default_factory=lambda: datetime.now(timezone.utc)
    )

    is_deleted: bool = False


class TaskUpdate(BaseModel):
    title: str | None = Field(
        default=None,
        min_length=1,
        max_length=200
    )

    description: str | None = None

    priority: Literal["Low", "Medium", "High"] | None = None

    due_date: str | None = None

    is_completed: bool | None = None

    is_deleted: bool | None = None


class TaskResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: str
    title: str
    description: str
    priority: str
    due_date: str
    is_completed: bool
    updated_at: datetime
    is_deleted: bool
