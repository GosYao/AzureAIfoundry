from __future__ import annotations

import logging
from typing import Annotated

from fastapi import Depends, FastAPI, HTTPException
from pydantic import ValidationError

from app.agent import AgentService
from app.models import ChatRequest, ChatResponse, HealthResponse
from app.settings import Settings, get_settings


def configure_logging(level: str = "INFO") -> None:
    logging.basicConfig(
        level=getattr(logging, level.upper(), logging.INFO),
        format="%(asctime)s %(levelname)s %(name)s %(message)s",
    )


SettingsDependency = Annotated[Settings, Depends(get_settings)]


def get_agent_service(settings: SettingsDependency) -> AgentService:
    configure_logging(settings.log_level)
    return AgentService(settings)


app = FastAPI(
    title="Azure AI Foundry Agent via GKE FortiAIGate",
    version="0.1.0",
    description="LangChain agent demo hosted on Azure and routed through FortiAIGate.",
)


@app.get("/health", response_model=HealthResponse)
async def health() -> HealthResponse:
    try:
        settings = get_settings()
    except ValidationError as exc:
        return HealthResponse(
            status="degraded",
            app="azure-aifoundry-fortiaigate-agent",
            model_route="fortiaigate.azure_foundry",
            configured=False,
            reason=exc.errors()[0]["msg"] if exc.errors() else "configuration invalid",
        )

    return HealthResponse(
        status="ok",
        app=settings.app_name,
        model_route="fortiaigate.azure_foundry",
        configured=True,
    )


@app.post("/chat", response_model=ChatResponse)
async def chat(
    request: ChatRequest,
    agent: Annotated[AgentService, Depends(get_agent_service)],
) -> ChatResponse:
    try:
        return await agent.chat(request.message, request.session_id)
    except ValidationError as exc:
        raise HTTPException(status_code=500, detail=exc.errors()) from exc
    except Exception as exc:
        logging.getLogger(__name__).exception("chat_request_failed")
        raise HTTPException(status_code=502, detail=str(exc)) from exc
