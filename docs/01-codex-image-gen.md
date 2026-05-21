# 01 - Codex Image Generation

OpenAI Codex CLI tem uma tool builtin `image_gen` (modelo gpt-5.5+) que gera imagens premium. Por padrão **trava esperando consent humano** via ChatGPT Desktop app — inviável em automação. A solução é um wrapper FastAPI que invoca `codex exec` com flags específicas.

## O problema

```bash
codex exec --dangerously-bypass-approvals-and-sandbox -s danger-full-access "gere uma imagem"
```

Trava idle (CPU 0%) eternamente. Motivo: a flag bypassa aprovação de **comandos shell locais**, NÃO bypassa o consent do tool `image_gen` da Responses API. Esse consent precisa ser dado em ChatGPT Desktop / web app.

Confirmado via:
- `codex doctor` → `auth mode: chatgpt`, `wire API: responses`, `endpoint: wss://chatgpt.com/backend-api/...`
- `codex features list` → `guardian_approval=true` (stable)

## A solução

Wrapper FastAPI (`my-image-generator`) faz invocação assim:

```python
cmd = [
    CODEX_CMD, "exec",
    "--dangerously-bypass-approvals-and-sandbox",
    "--skip-git-repo-check",
    "--ephemeral",
    "--json",
    prompt,
]
proc = await asyncio.create_subprocess_exec(*cmd, cwd=str(Path.home()), ...)
```

Os **4 flags-chave**:
1. `--json` — muda saída pra JSONL (apparently muda protocolo I/O também e o consent passa)
2. `--ephemeral` — não persiste sessão
3. `--skip-git-repo-check` — cwd fora de git
4. `cwd=Path.home()` — não dentro de projeto

E no prompt, instruir **explicitamente**:
> "Use the built-in image_gen tool. Do not write code or scripts. Do not use the CLI fallback. Just generate the image and exit."

Sem isso, o modelo tenta escrever Python que chama OpenAI API — falha.

## Setup

```bash
git clone https://github.com/lucasaugustodev/my-image-generator
cd my-image-generator
pip install -r requirements.txt
python server.py   # sobe em :8100
```

Você precisa estar logado: `codex login` (uma vez, interativo).

## Endpoints

| Método | Endpoint | Uso |
|---|---|---|
| POST | `/generate` | JSON `{prompt, output_name, size, style}` |
| POST | `/generate-with-refs` | Multipart com imagens de referência (até 5) |
| POST | `/edit` | Edit imagem existente com prompt |
| GET | `/images/{filename}` | Servir resultado |

## Padrão de prompt que funciona

```
Premium [photoreal|cinematic|3D render] [subject]: [detailed description].
[Specific materials: polished gold, glossy reflective].
[Lighting: dramatic, warm, studio].
[Background: pure black background / completely transparent PNG with alpha channel — NO black rectangle].
[Composition: centered, isolated, 1024x1024].
Use the built-in image_gen tool. Do not write code. Just generate and exit.
```

## Transparência REAL (alpha channel)

Codex respeita "transparent PNG with alpha channel" se for explícito + adicionar negação:

> NO black background. NO rectangle. Just the subject isolated, transparent PNG with alpha channel.

Testado: gera PNG com `RGBA` real, padrão xadrez visível em viewers.

## Batch paralelo

```powershell
$prompts = @(
  @{name="ball-blue"; prompt="..."},
  @{name="ball-red"; prompt="..."},
  ...
)
foreach ($p in $prompts) {
  Start-Job -Name $p.name -ScriptBlock {
    param($name, $prompt)
    & curl.exe -s -X POST "http://127.0.0.1:8100/generate-with-refs" `
      -F "prompt=$prompt" `
      -F "output_name=$name" `
      -F "references=@ref.png" `
      --max-time 240
  } -ArgumentList $p.name, $p.prompt | Out-Null
}
Get-Job | Wait-Job -Timeout 600 | Out-Null
```

5 imagens em paralelo: **~80 segundos** (vs 6.5min sequencial). Codex paraleliza WebSocket multiplex.

## Referências visuais

`POST /generate-with-refs` aceita `-F "references=@file.png"` (até 5). O wrapper salva temporariamente, inclui no prompt:

> "Use the following image(s) as visual reference for style, composition, and mood. View each one first before generating: 'C:\path\to\ref.png'."

Codex abre via tool de visão antes de gerar — pega paleta, mood, composição. **Indispensável** pra coerência de estilo entre múltiplos assets.

## Custos / latência

- 1 imagem: ~40-80s (varia com complexidade)
- 5 em paralelo: ~80s total
- ChatGPT Plus subscription cobre, sem cobrança extra por imagem
- File size típico: 1-2.5MB PNG

## Limitações reais

- Não funciona com API key direta (`OPENAI_API_KEY`) — só ChatGPT auth
- Não controla aspect ratio com precisão (1536x1024 pedido pode vir como 1024x1024 quadrado)
- Texto dentro da imagem é hit-or-miss (mesmo modelos novos erram letras)
- Logos/marca específica requer references muito boas

## Quando NÃO usar (use Adobe Stock)

- Background photos genéricos (cidade noturna, casino, escritório) → Adobe Stock tem catalog real, mais barato
- Pessoas reais / faces específicas → Stock
- Texturas (madeira, mármore, papel) → Stock
- Ícones SVG simples → mais barato vetorizar manualmente
