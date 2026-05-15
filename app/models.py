from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, Field


class ChatRequest(BaseModel):
    message: str = Field(..., min_length=1, max_length=8000)
    session_id: str | None = Field(default=None, max_length=128)


class ToolTraceEntry(BaseModel):
    tool: str
    action: Literal["allowed", "blocked", "skipped"]
    resource: str | None = None
    reason: str


class ChatResponse(BaseModel):
    answer: str
    session_id: str
    model_route: str
    tool_trace: list[ToolTraceEntry] = Field(default_factory=list)


class HealthResponse(BaseModel):
    status: Literal["ok", "degraded"]
    app: str
    model_route: str
    configured: bool
    reason: str | None = None
