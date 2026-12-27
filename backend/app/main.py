
from fastapi import FastAPI, Depends, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.orm import Session
from sqlalchemy import text
from datetime import datetime, timezone

from app.database import Base, engine, get_db
from app import models
from app.schemas import TaskCreate, TaskUpdate, TaskResponse

models.Base.metadata.create_all(bind=engine)

app = FastAPI(
    title="Smart Task Manager API",
    description="Backend API for MCS4302",
    version="1.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.get("/")
def home():
    return {"message": "Smart Task Manager API is running"}

@app.get("/health")
def health(db: Session = Depends(get_db)):
    db.execute(text("SELECT 1"))
    return {
        "status": "healthy",
        "database": "connected"
    }

@app.post("/tasks", response_model=TaskResponse)
def create_task(task: TaskCreate, db: Session = Depends(get_db)):
    existing = db.get(models.Task, task.id)

    if existing:
        return existing

    new_task = models.Task(**task.model_dump())
    db.add(new_task)
    db.commit()
    db.refresh(new_task)
    return new_task

@app.get("/tasks", response_model=list[TaskResponse])
def get_tasks(db: Session = Depends(get_db)):
    return (
        db.query(models.Task)
        .filter(models.Task.is_deleted.is_(False))
        .order_by(models.Task.updated_at.desc())
        .all()
    )

@app.get("/tasks/{task_id}", response_model=TaskResponse)
def get_task(task_id: str, db: Session = Depends(get_db)):
    task = db.get(models.Task, task_id)

    if not task or task.is_deleted:
        raise HTTPException(status_code=404, detail="Task not found")

    return task

@app.put("/tasks/{task_id}", response_model=TaskResponse)
def update_task(
    task_id: str,
    data: TaskUpdate,
    db: Session = Depends(get_db)
):
    task = db.get(models.Task, task_id)

    if not task or task.is_deleted:
        raise HTTPException(status_code=404, detail="Task not found")

    updates = data.model_dump(exclude_unset=True, exclude_none=True)

    if "title" in updates:
        updates["title"] = updates["title"].strip()
        if not updates["title"]:
            raise HTTPException(status_code=422, detail="Title cannot be empty")

    for key, value in updates.items():
        setattr(task, key, value)

    task.updated_at = datetime.now(timezone.utc)

    db.commit()
    db.refresh(task)
    return task

@app.delete("/tasks/{task_id}")
def delete_task(task_id: str, db: Session = Depends(get_db)):
    task = db.get(models.Task, task_id)

    if not task or task.is_deleted:
        raise HTTPException(status_code=404, detail="Task not found")

    task.is_deleted = True
    task.updated_at = datetime.now(timezone.utc)

    db.commit()

    return {"message": "Task deleted successfully", "task_id": task_id}
