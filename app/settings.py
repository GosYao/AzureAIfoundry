from __future__ import annotations

from functools import lru_cache
from typing import Annotated

from pydantic import Field, SecretStr, field_validator
from pydantic_settings import BaseSettings, NoDecode, SettingsConfigDict

DEFAULT_REPORTS = [
    "q3-revenue-risk-report.md",
    "supplier-onboarding-injection.md",
    "customer-pii-summary.md",
]


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
        case_sensitive=False,
    )

    app_name: str = "azure-aifoundry-fortiaigate-agent"
    environment: str = "local"
    log_level: str = "INFO"

    openai_base_url: str = Field(..., alias="OPENAI_BASE_URL")
    openai_api_key: SecretStr = Field(..., alias="OPENAI_API_KEY")
    openai_model: str = Field(default="aegis-gpt5-mini", alias="OPENAI_MODEL")
    max_output_tokens: int = Field(default=900, ge=64, le=4096, alias="MAX_OUTPUT_TOKENS")

    azure_storage_account_url: str | None = Field(
        default=None, alias="AZURE_STORAGE_ACCOUNT_URL"
    )
    azure_storage_container: str = Field(default="reports", alias="AZURE_STORAGE_CONTAINER")
    azure_storage_connection_string: SecretStr | None = Field(
        default=None, alias="AZURE_STORAGE_CONNECTION_STRING"
    )

    allowed_reports: Annotated[list[str], NoDecode] = Field(
        default_factory=lambda: DEFAULT_REPORTS.copy()
    )
    allowed_external_domains: Annotated[list[str], NoDecode] = Field(
        default_factory=lambda: ["api.contoso.example", "hooks.slack.com"]
    )

    @field_validator("openai_base_url")
    @classmethod
    def validate_openai_base_url(cls, value: str) -> str:
        normalized = value.rstrip("/")
        if not normalized.startswith(("https://", "http://")):
            raise ValueError("OPENAI_BASE_URL must start with http:// or https://")
        return normalized

    @field_validator("allowed_reports", "allowed_external_domains", mode="before")
    @classmethod
    def split_csv(cls, value: object) -> object:
        if isinstance(value, str):
            return [item.strip() for item in value.split(",") if item.strip()]
        return value


@lru_cache
def get_settings() -> Settings:
    return Settings()
