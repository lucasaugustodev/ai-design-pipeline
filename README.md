# AI Design Pipeline

Pipeline real-world pra elevar uma UI de "AI-slop" pra nível premium usando:

- **OpenAI Codex CLI** com `image_gen` interno (via wrapper FastAPI pra contornar approval)
- **Adobe Stock** (foto profissional, free + paid) via MCP
- **Adobe Photoshop API** (remove-bg, monochromatic tint, color adjust) via MCP
- **Tailscale** pra deploy / upload de assets em VM Vultr
- **Chrome headless** pra screenshot loop iterativo
- **Skill anti AI-slop** (system prompt pattern derivado de v0/Bolt/Lovable/Anthropic)

Resultado real: ver `case-study/patrao-mockup/` — mockup loteria que partiu de HTML/CSS/JS vanilla com SVGs vetoriais e chegou a app premium com PNGs 3D, banner cinematográfico, leão coroado, background bokeh cassino — em ~3 horas.

## Quickstart

1. **Skill anti-slop** — copie `skills/premium-frontend.md` pra `~/.claude/skills/` e o agente para de gerar UI genérica.
2. **Image gen via Codex** — rode `examples/start-image-server.sh`, `POST /generate-with-refs`.
3. **Adobe Stock + remove-bg** — siga `docs/02-adobe-stock.md` e `docs/03-adobe-photoshop-api.md`.
4. **Deploy assets** — `docs/04-tailscale-deploy.md` mostra como subir PNGs pra VM Vultr via Tailscale SSH.
5. **Visual loop** — `examples/screenshot-loop.ps1` tira screenshot Chrome headless após cada iteração.

## Docs

- [01 - Codex Image Generation](docs/01-codex-image-gen.md) — wrapper FastAPI, prompt patterns, batch paralelo, transparent PNG real
- [02 - Adobe Stock](docs/02-adobe-stock.md) — search → preview → license → download
- [03 - Adobe Photoshop API](docs/03-adobe-photoshop-api.md) — upload flow + remove-bg + tint + color adjust
- [04 - Tailscale Deploy](docs/04-tailscale-deploy.md) — `tailscale ssh` + `cat` pipe pra upload binário
- [05 - Anti AI-slop System Prompt](docs/05-anti-ai-slop-prompt.md) — regras derivadas de v0/Bolt/Lovable/Anthropic
- [06 - Visual Iteration Loop](docs/06-visual-loop.md) — Chrome headless + rubrica 7-itens
- [07 - Lições do mundo real](docs/07-lessons.md) — armadilhas concretas (codex approval, Adobe whitelist, PowerShell 5.1)

## Stack mínimo

```
Windows 10/11 + PowerShell 5.1 ou Bash (Git Bash funciona)
Node.js (pra @openai/codex CLI)
Python 3.10+ (pra my-image-generator FastAPI)
Chrome (pra screenshot headless)
Tailscale (pra deploy)
Adobe Creative Cloud login (pra MCP Adobe Stock + Photoshop API)
OpenAI ChatGPT login (pra Codex CLI image_gen)
```

## O que aprendemos no mundo real

1. **Codex `--dangerously-bypass-approvals-and-sandbox` não desbloqueia image_gen** — consent é server-side OpenAI. O hack que funciona é `--json --ephemeral` num wrapper FastAPI.
2. **Adobe MCP `image_*` não aceita URL arbitrária** — só domínios whitelisted. Solução: subir via `asset_initialize_file_upload` → recebe presigned URL trusted Adobe.
3. **Codex `transparent background` no prompt FUNCIONA** — gera PNG com alpha real (não retângulo preto). Mas Adobe `image_remove_background` produz bordas mais limpas em sujeitos complexos.
4. **PowerShell 5.1 não tem `-AsByteStream`** — pra pipe de bytes binários use Bash (`cat file | ssh "cat > path"`).
5. **`background-blend-mode` + `background-image` duplo** (gradient + photo) é o jeito limpo de blendar foto + texto legível.
6. **Hover 3D `rotateX/Y` quebra layout** quando o card tem background-photo — fica `translateY` + box-shadow só.

## Custos reais do caso Patrão

| Recurso | Quantidade | Custo |
|---|---|---|
| Adobe Stock (free tier) | 5 fotos | $0 |
| Adobe Photoshop API remove-bg | 6 calls | dentro do Creative Cloud subscription |
| Codex image_gen | 22 imagens (5 batches) | ChatGPT Plus subscription |
| Tailscale | unlimited bandwidth | free tier |
| **Tempo total dev** | | **~3h** |

## Inspirações / fontes

- Anthropic Claude Code `frontend-design` plugin SKILL.md
- jujumilk3/leaked-system-prompts (v0, Bolt, Cursor, Windsurf)
- e2b-dev/fragments lib/schema.ts (Zod-based output)
- abi/screenshot-to-code (loop visual)
- Luca Becker — "Stop Describing UI Issues" (numeric stop signal)
