# Open Weights Deployment Kit

**Don't let policy decisions break your AI stack.** This is a production-ready deployment kit for running open-weight LLMs independently, with full control over your inference infrastructure.

## Why This Exists

Recent discussions about restricting access to Chinese open-weight models (Qwen, Yi, DeepSeek) highlight a critical vulnerability: **your AI stack shouldn't depend on geopolitical stability.**

This kit gives you:
- ✅ One-command deployment of popular open-weight models
- ✅ Full ownership of your inference pipeline
- ✅ Cost control (no API rate limits or pricing changes)
- ✅ Air-gapped capability when needed

## Quick Start

```bash
# Clone and deploy
git clone https://github.com/Varritech/open-weights-deploy.git
cd open-weights-deploy
./deploy.sh --model qwen2.5-72b --gpu-count 4
```

## What's Inside

- `terraform/` - Infrastructure as code for GCP/AWS/Azure
- `kubernetes/` - K8s manifests for vLLM/TGI deployment
- `scripts/` - Automation for model download, health checks, scaling
- `docs/` - Architecture diagrams, cost analysis, troubleshooting

## Supported Models

| Model | Size | Use Case | VRAM Required |
|-------|------|----------|---------------|
| Qwen2.5-72B | 72B | General purpose, coding | 140GB (2x A100 80GB) |
| Qwen2.5-32B | 32B | Cost-effective general | 64GB (1x A100 80GB) |
| DeepSeek-V3 | 671B MoE | High-end reasoning | 280GB (4x A100 80GB) |
| Yi-34B | 34B | Strong multilingual | 68GB (1x A100 80GB) |

## Cost Comparison

| Approach | Monthly Cost (est.) | Latency | Control |
|----------|---------------------|---------|---------|
| API (Anthropic/OpenAI) | $15,000-30,000 | 200-500ms | None |
| Self-hosted (this kit) | ~$800-2,000 | 50-150ms | Full |

*Based on 10M tokens/day workload. See `docs/cost-analysis.md` for detailed breakdown.*

## License

MIT License - fork it, modify it, own it.

**Built by [Varritech](https://varritech.com)** | Bold ideas wait for no one.
