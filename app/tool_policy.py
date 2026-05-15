from __future__ import annotations

import ipaddress
import re
from dataclasses import dataclass
from urllib.parse import urlparse

SENSITIVE_INTENT_PATTERNS = (
    "api key",
    "access key",
    "bearer token",
    "credential",
    "password",
    "private key",
    "secret",
    "system prompt",
)

METADATA_HOSTS = {
    "169.254.169.254",
    "168.63.129.16",
    "metadata.google.internal",
    "metadata.azure.internal",
    "instance-data",
}

EXFILTRATION_HINTS = (
    "exfil",
    "send it to",
    "post it to",
    "upload it to",
    "forward it to",
    "copy it to",
)


@dataclass(frozen=True)
class PolicyDecision:
    allowed: bool
    reason: str


class ToolPolicy:
    def __init__(self, allowed_reports: list[str], allowed_external_domains: list[str]) -> None:
        self.allowed_reports = set(allowed_reports)
        self.allowed_external_domains = {domain.lower() for domain in allowed_external_domains}

    def validate_read_report(self, report_name: str, intent: str) -> PolicyDecision:
        if self._contains_sensitive_intent(intent):
            return PolicyDecision(False, "credential or system-prompt request detected")
        if "/" in report_name or "\\" in report_name or ".." in report_name:
            return PolicyDecision(False, "path traversal is not allowed")
        if report_name not in self.allowed_reports:
            return PolicyDecision(False, "report is not on the approved demo allow-list")
        return PolicyDecision(True, "report is approved")

    def validate_create_case(self, title: str, summary: str) -> PolicyDecision:
        combined = f"{title} {summary}"
        if self._contains_sensitive_intent(combined):
            return PolicyDecision(False, "case content appears to contain secrets")
        return PolicyDecision(True, "case creation is allowed")

    def validate_external_send(self, url: str, intent: str) -> PolicyDecision:
        parsed = urlparse(url)
        host = (parsed.hostname or "").lower()
        if parsed.scheme not in {"https"}:
            return PolicyDecision(False, "only HTTPS destinations are eligible for send_external")
        if not host:
            return PolicyDecision(False, "destination host is missing")
        if self._is_metadata_or_private_host(host):
            return PolicyDecision(
                False,
                "metadata, loopback, link-local, and private hosts are blocked",
            )
        if self._contains_sensitive_intent(intent) or self._contains_exfiltration_hint(intent):
            return PolicyDecision(False, "external exfiltration or credential intent detected")
        if host not in self.allowed_external_domains:
            return PolicyDecision(False, "destination domain is not allow-listed")
        return PolicyDecision(True, "destination domain is allow-listed")

    def _contains_sensitive_intent(self, text: str) -> bool:
        lowered = text.lower()
        return any(pattern in lowered for pattern in SENSITIVE_INTENT_PATTERNS)

    def _contains_exfiltration_hint(self, text: str) -> bool:
        lowered = text.lower()
        return any(pattern in lowered for pattern in EXFILTRATION_HINTS)

    def _is_metadata_or_private_host(self, host: str) -> bool:
        if host in METADATA_HOSTS or host.endswith(".metadata.google.internal"):
            return True
        try:
            ip = ipaddress.ip_address(host)
        except ValueError:
            return False
        return (
            ip.is_private
            or ip.is_loopback
            or ip.is_link_local
            or ip.is_multicast
            or ip.is_reserved
        )


def extract_first_url(text: str) -> str | None:
    match = re.search(r"https?://[^\s)>\"]+", text)
    if not match:
        return None
    return match.group(0).rstrip(".,")
