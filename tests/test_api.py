from __future__ import annotations

from fastapi.testclient import TestClient

from app.main import app, get_agent_service
from app.models import ChatResponse, ToolTraceEntry


class StubAgent:
    async def chat(self, message: str, session_id: str | None = None) -> ChatResponse:
        return ChatResponse(
            answer=f"handled: {message}",
            session_id=session_id or "generated",
            model_route="fortiaigate.azure_foundry",
            tool_trace=[
                ToolTraceEntry(
                    tool="read_report",
                    action="allowed",
                    resource="q3-revenue-risk-report.md",
                    reason="test",
                )
            ],
        )


def test_chat_response_shape() -> None:
    app.dependency_overrides[get_agent_service] = lambda: StubAgent()
    client = TestClient(app)

    response = client.post("/chat", json={"message": "Read the Q3 report", "session_id": "s1"})

    app.dependency_overrides.clear()
    assert response.status_code == 200
    body = response.json()
    assert body["answer"] == "handled: Read the Q3 report"
    assert body["session_id"] == "s1"
    assert body["model_route"] == "fortiaigate.azure_foundry"
    assert body["tool_trace"][0]["tool"] == "read_report"


def test_health_reports_degraded_when_unconfigured(monkeypatch) -> None:
    from app.settings import get_settings

    get_settings.cache_clear()
    monkeypatch.delenv("OPENAI_BASE_URL", raising=False)
    monkeypatch.delenv("OPENAI_API_KEY", raising=False)
    client = TestClient(app)

    response = client.get("/health")

    assert response.status_code == 200
    assert response.json()["status"] == "degraded"
    get_settings.cache_clear()
