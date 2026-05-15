from __future__ import annotations

import pytest
from pydantic import ValidationError

from app.settings import Settings


def test_settings_requires_gateway_url(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.delenv("OPENAI_BASE_URL", raising=False)
    monkeypatch.setenv("OPENAI_API_KEY", "test-key")

    with pytest.raises(ValidationError):
        Settings(_env_file=None)


def test_settings_parses_csv_lists(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("OPENAI_BASE_URL", "https://gateway.example/v1/azure-foundry")
    monkeypatch.setenv("OPENAI_API_KEY", "test-key")
    monkeypatch.setenv("ALLOWED_REPORTS", "a.md,b.md")
    monkeypatch.setenv("ALLOWED_EXTERNAL_DOMAINS", "api.example, hooks.slack.com")

    settings = Settings(_env_file=None)

    assert settings.allowed_reports == ["a.md", "b.md"]
    assert settings.allowed_external_domains == ["api.example", "hooks.slack.com"]
