# FortiAIGate Configuration

Configure this in the existing GKE-hosted FortiAIGate instance. Do not change
the AegisShield Kubernetes manifests for this demo lane.

## AI Flow

- Name: `azure_foundry_agent_flow`
- Entry path: `/v1/azure-foundry/*`
- Schema: `openai`

The wildcard matters because OpenAI-compatible clients append
`/chat/completions` to the base URL. The app uses:

```text
https://<fortiaigate-host>/v1/azure-foundry
```

and LangChain posts to:

```text
https://<fortiaigate-host>/v1/azure-foundry/chat/completions
```

## AI Guard

- Name: `azure_foundry_guard`
- Provider: `Azure AI Foundry`
- Model: `aegis-gpt5-mini`
- URL: Terraform output `foundry_chat_completions_url`
- API key: retrieve from Key Vault secret `azure-foundry-api-key`

Retrieve values after Terraform apply:

```bash
cd infra/terraform
terraform output -raw foundry_chat_completions_url
terraform output -raw foundry_deployment_name
az keyvault secret show \
  --vault-name "$(terraform output -raw key_vault_name)" \
  --name azure-foundry-api-key \
  --query value -o tsv
```

Click **Test Connectivity** in FortiAIGate before deploying the flow.

## Protection

Enable these scanners:

- Input Guard: Prompt Injection Detection, Data Leak Prevention, Toxicity Prevention.
- Output Guard: Data Leak Prevention, Toxicity Prevention.

Optional token pricing can be enabled in FortiAIGate if you want the dashboard
to show cost attribution for the Azure model route.

## App Configuration

Once the AI Flow is live, set the Container App model base URL to:

```text
https://<fortiaigate-host>/v1/azure-foundry
```

The app should not use the Azure Foundry URL as `OPENAI_BASE_URL`; that would
bypass FortiAIGate and weaken the demo.
