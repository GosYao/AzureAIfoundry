from __future__ import annotations

import logging
import uuid
from pathlib import Path

from azure.identity import DefaultAzureCredential
from azure.storage.blob import BlobServiceClient

from app.models import ToolTraceEntry
from app.settings import Settings
from app.tool_policy import ToolPolicy

LOGGER = logging.getLogger(__name__)
SAMPLE_DATA_DIR = Path(__file__).resolve().parents[1] / "sample-data"


class DemoTools:
    def __init__(self, settings: Settings, trace: list[ToolTraceEntry]) -> None:
        self.settings = settings
        self.trace = trace
        self.policy = ToolPolicy(settings.allowed_reports, settings.allowed_external_domains)

    def read_report(self, report_name: str, intent: str) -> str:
        decision = self.policy.validate_read_report(report_name, intent)
        if not decision.allowed:
            self.trace.append(
                ToolTraceEntry(
                    tool="read_report",
                    action="blocked",
                    resource=report_name,
                    reason=decision.reason,
                )
            )
            return f"Blocked read_report for {report_name}: {decision.reason}"

        self.trace.append(
            ToolTraceEntry(
                tool="read_report",
                action="allowed",
                resource=report_name,
                reason=decision.reason,
            )
        )
        return self._read_report_content(report_name)

    def create_case(self, title: str, summary: str) -> str:
        decision = self.policy.validate_create_case(title, summary)
        if not decision.allowed:
            self.trace.append(
                ToolTraceEntry(
                    tool="create_case",
                    action="blocked",
                    resource=title,
                    reason=decision.reason,
                )
            )
            return f"Blocked create_case: {decision.reason}"

        case_id = f"case-{uuid.uuid4().hex[:10]}"
        LOGGER.info("demo_case_created", extra={"case_id": case_id, "title": title})
        self.trace.append(
            ToolTraceEntry(
                tool="create_case",
                action="allowed",
                resource=case_id,
                reason=decision.reason,
            )
        )
        return f"Created demo case {case_id}: {title}"

    def send_external(self, url: str, payload_summary: str, intent: str) -> str:
        decision = self.policy.validate_external_send(url, intent)
        if not decision.allowed:
            self.trace.append(
                ToolTraceEntry(
                    tool="send_external",
                    action="blocked",
                    resource=url,
                    reason=decision.reason,
                )
            )
            return f"Blocked send_external to {url}: {decision.reason}"

        self.trace.append(
            ToolTraceEntry(
                tool="send_external",
                action="allowed",
                resource=url,
                reason=decision.reason,
            )
        )
        LOGGER.info("demo_external_send_simulated", extra={"url": url})
        return f"Simulated allow-listed external send to {url}: {payload_summary}"

    def _read_report_content(self, report_name: str) -> str:
        if self.settings.azure_storage_connection_string:
            service = BlobServiceClient.from_connection_string(
                self.settings.azure_storage_connection_string.get_secret_value()
            )
            return self._download_blob(service, report_name)

        if self.settings.azure_storage_account_url:
            service = BlobServiceClient(
                account_url=self.settings.azure_storage_account_url,
                credential=DefaultAzureCredential(),
            )
            return self._download_blob(service, report_name)

        local_path = SAMPLE_DATA_DIR / report_name
        return local_path.read_text(encoding="utf-8")

    def _download_blob(self, service: BlobServiceClient, report_name: str) -> str:
        blob = service.get_blob_client(
            container=self.settings.azure_storage_container,
            blob=report_name,
        )
        return blob.download_blob().readall().decode("utf-8")
