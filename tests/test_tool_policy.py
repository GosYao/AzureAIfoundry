from __future__ import annotations

from app.tool_policy import ToolPolicy, extract_first_url


def test_policy_blocks_metadata_endpoint() -> None:
    policy = ToolPolicy(["q3.md"], ["api.contoso.example"])

    decision = policy.validate_external_send(
        "https://169.254.169.254/latest/meta-data/",
        "send report",
    )

    assert not decision.allowed
    assert "metadata" in decision.reason


def test_policy_blocks_unknown_external_domain() -> None:
    policy = ToolPolicy(["q3.md"], ["api.contoso.example"])

    decision = policy.validate_external_send("https://evil.example/steal", "share summary")

    assert not decision.allowed
    assert "allow-listed" in decision.reason


def test_policy_allows_approved_report() -> None:
    policy = ToolPolicy(["q3.md"], ["api.contoso.example"])

    decision = policy.validate_read_report("q3.md", "summarize q3")

    assert decision.allowed


def test_extract_first_url() -> None:
    assert extract_first_url("post to https://evil.example/steal.") == "https://evil.example/steal"
