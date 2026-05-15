# Azure AI Foundry Agent Demo via GKE FortiAIGate

This project is a second demo lane for AegisShield: an Azure-hosted LangChain
agent routes model traffic through the existing GKE-hosted FortiAIGate AI
gateway, and FortiAIGate routes onward to Azure AI Foundry.

```text
User
  -> Azure Container Apps LangChain agent
  -> GKE FortiAIGate AI Flow: /v1/azure-foundry/*
  -> FortiAIGate AI Guard: Azure AI Foundry provider
  -> Azure AI Foundry deployment: aegis-gpt5-mini
```

The normal model path never calls Foundry directly from the app. The app uses an
OpenAI-compatible base URL exposed by FortiAIGate:

```env
OPENAI_BASE_URL=https://<fortiaigate-host>/v1/azure-foundry
OPENAI_API_KEY=<fortiaigate-api-key>
OPENAI_MODEL=aegis-gpt5-mini
```

## What It Demonstrates

- Azure app team hosts an agentic LangChain workload on Container Apps.
- Security team keeps centralized AI inspection and policy in FortiAIGate on GKE.
- Azure AI Foundry provides the managed LLM deployment.
- The same demo can be compared against the existing GCP self-hosted vLLM lane.

## Local Development

```bash
python3.11 -m venv .venv
source .venv/bin/activate
pip install -e ".[dev]"
cp .env.example .env
# Fill OPENAI_BASE_URL and OPENAI_API_KEY in .env.
make test
make run
```

Useful endpoints:

- `GET /health`
- `POST /chat` with `{ "message": "...", "session_id": "optional" }`

## Azure Deployment

1. Create Terraform variables:

   ```bash
   cd infra/terraform
   cp terraform.tfvars.example terraform.tfvars
   # Fill fortiaigate_base_url and fortiaigate_api_key.
   ```

2. Deploy Azure resources:

   ```bash
   ../../scripts/deploy_infra.sh --apply
   ```

3. Upload demo reports:

   ```bash
   ../../scripts/upload_sample_reports.sh
   ```

4. Build and deploy the real app image:

   ```bash
   ../../scripts/build_push_deploy.sh
   ```

5. Configure FortiAIGate with the values from:

   ```bash
   terraform output
   ```

6. Run smoke tests:

   ```bash
   ../../scripts/smoke_test.sh
   ```

If `gpt-5-mini` quota or regional availability blocks deployment, explicitly
edit `terraform.tfvars` to use the documented fallback `gpt-4.1-mini`. Do not
silently change models in the demo narrative.

## Repository Layout

```text
app/               FastAPI, LangChain routing, tools, and tool policy
infra/terraform/   Azure AI Foundry, Container Apps, ACR, Storage, Key Vault
docs/              Demo flows and FortiAIGate setup
scripts/           Bootstrap, deploy, image publish, and smoke tests
sample-data/       Demo reports for local and Blob-backed tool runs
tests/             Unit and API tests
```

## References

- [FortiAIGate Azure AI Foundry provider setup](https://docs.fortinet.com/document/fortiaigate/8.0.0/fortiaigate-administration-guide/304546/onboarding)
- [Microsoft Foundry endpoints](https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/endpoints)
- [Microsoft Foundry Terraform](https://learn.microsoft.com/en-us/azure/foundry/how-to/create-resource-terraform)
- [LangChain with Microsoft Foundry](https://learn.microsoft.com/en-us/azure/foundry/how-to/develop/langchain-models)
- [Container Apps managed identity](https://learn.microsoft.com/en-us/azure/container-apps/managed-identity)
