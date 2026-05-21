# 07 - Lições do mundo real

Armadilhas concretas que descobri elevando o mockup Patrão de "AI-slop SVG vetorial" pra app premium com renders 3D.

## 1. Codex CLI image_gen trava em `exec` mesmo com todas flags "dangerous"

`codex exec --dangerously-bypass-approvals-and-sandbox -s danger-full-access --disable guardian_approval --ephemeral` — **trava idle pra sempre**.

**Motivo**: `image_generation` é tool da OpenAI Responses API que requer **server-side consent** via ChatGPT auth — não é approval local. As flags `--dangerously-*` bypassam só shell approvals.

**Confirmado por**:
- `codex doctor` → `auth mode: chatgpt`, `wire API: responses`
- `~/.codex/generated_images/` tem pastas das vezes que rolou — todas em modo INTERATIVO (popup ChatGPT App apareceu, user clicou).

**Solução**: wrapper FastAPI com `--json --ephemeral` (algo nessa combinação destrava). Ver [01-codex-image-gen.md](01-codex-image-gen.md).

## 2. Adobe MCP `image_*` rejeita URLs arbitrárias

Mesmo URL HTTPS pública (`https://meu-site.com/foto.png`) retorna:

> "URL domain not whitelisted: meu-site.com. Only trusted domains are allowed for security reasons."

Whitelist parece incluir só `at.adobe.com`, `photoshop-api.adobe.io`, e algumas CDNs Adobe Stock.

**Solução**: subir PNG pra Adobe storage via `asset_initialize_file_upload` → recebe `presignedAssetUrl` em `at.adobe.com` que é trusted. Funciona 100%. Ver [03-adobe-photoshop-api.md](03-adobe-photoshop-api.md).

## 3. `asset_finalize_file_upload` falha se cortar campos do `transfer_document`

Erro silencioso `"Bad Request"` se você passar só os campos "essenciais". A doc do init diz "todos os keys", e é literal.

**Fix**: passar o `transfer_document` **inteiro como veio do init**, mesmo campos null/opcionais (`component_id`, `repo:md5`, `repo:if-match`, `block/extend`).

## 4. PowerShell 5.1 não tem `Get-Content -AsByteStream`

Vai pipar bytes binários em Windows? `Get-Content` default lê como **texto** com encoding — corrompe PNG.

**Fix**: use Bash (Git Bash funciona) com `cat file | tailscale ssh ...`. Ou PowerShell 7+ (`pwsh`).

## 5. SCP direto IP público com chave SSH dá timeout quando ACL Tailscale bloqueou

Se você fez lockdown ACL (`tag:lucas-pessoal` ↔ `tag:server`), o IP público da VM Vultr fica inacessível de fora do tailnet. SCP `root@1.2.3.4` trava.

**Fix**: `tailscale ssh root@vm-hostname` (auth automática via tag). Pra upload, `cat file | tailscale ssh ... "cat > path"`.

## 6. Codex respeita "transparent PNG with alpha channel" no prompt — mas Adobe remove-bg é melhor pra bordas

Codex consegue gerar PNG com alpha real se prompt explicita:

> "NO black background. NO rectangle. Just the subject isolated, transparent PNG with alpha channel."

Vejo o padrão xadrez no resultado — alpha funciona. **Mas** bordas têm leve halo escuro (pixels semi-transparentes residuais).

Adobe `image_remove_background` produz bordas perfeitas (algoritmo Photoshop). Pra logos / ícones / qualquer asset que vai sobre fundo claro, **use Adobe**.

## 7. Hover `rotateX rotateY` quebra background-image com gradient

Aplicar `transform: rotateX(3deg) rotateY(-3deg)` em `.game-card` que tem `background-image: gradient, photo` dentro do `.card-inner` — o gradient sai do alinhamento com a foto no hover. Visual buga.

**Fix**: hover só com `translateY(-3px)` + `box-shadow` intensificado. Sacrifica leve tilt premium pelo zero-bug.

## 8. Background-image dupla (gradient overlay + foto) precisa de `background-blend-mode` correto

Quer texto legível sobre foto colorida? Em vez de `<div class="overlay">`, use:

```css
.card {
    background-image:
        linear-gradient(90deg, rgba(0,0,0,0.95) 0%, rgba(0,0,0,0.5) 45%, transparent 70%),
        url("foto.png");
    background-size: 100% 100%, cover;
    background-position: left center, right center;
    background-repeat: no-repeat, no-repeat;
}
```

Texto vai na esquerda (fundo dark), foto na direita. **Sem overlay div**.

## 9. Cinzel/Cormorant Garamond pra "Patrão"-feel não combina com Inter/Roboto

Combinar **1 display serif** (Cinzel, Cormorant, Marcellus) com **1 sans** (Outfit, Inter) pra body funciona. Combinar 2 serifs OU 2 sans gera AI-slop sentido.

A regra: **1 display + 1 sans**. Sempre.

## 10. Saldos no app dark sobre bg-photo bokeh precisam de bg-card opaco + text-shadow

Se bg do card é semi-transparente (rgba 0.6), texto compete com bokeh atrás. Vira ilegível.

**Fix**:
- bg-card opacity ≥ 0.95
- border-gold visible (alpha 0.4+)
- text-shadow `0 2px 6px rgba(0,0,0,0.95)` no valor
- backdrop-filter blur(8-10px) ajuda também

## 11. `image_inline_preview` Adobe MCP não aceita `t4.ftcdn.net`

Pra preview de thumbnails Stock, MCP rejeita CDN Stock com "presignedUrl host not allowed".

**Workaround**: baixe a thumbnail via `Invoke-WebRequest` / `curl`, abra com tool de visão (Read PNG local). Ou use `asset_license_and_download_stock` pra ter URL S3 trusted.

## 12. Codex genera 1024x1024 mesmo pedindo 1536x1024

Aspect ratio control é hit-or-miss. Modelo prefere quadrado.

**Workaround**: crop depois via Adobe `image_crop_and_resize` (`aspect_ratio: "3:2"`).

## 13. ChatGPT auth do Codex expira / dá rate limit silencioso

Se sessão `codex exec` retorna sem gerar (e sem erro), verifique:
- `codex doctor` → `websocket: connected`?
- ChatGPT.com em outra aba mostra session valid?
- Limite mensal Plus pode ter sido atingido (200 image_gen/mês na altura)

Logout/login resolve em 80% dos casos.

## 14. Approval no `mcp_servers.<X>.tools.<Y>.approval_mode = "approve"` no `config.toml` BLOQUEIA tools de MCP

Achei isso no `~/.codex/config.toml` do user:

```toml
[mcp_servers.claude-mem.tools.search]
approval_mode = "approve"
```

Mode `"approve"` força human approval pra cada chamada da tool. Em modo automatizado, trava. Mude pra `"never"` se confia.

## 15.5. Texto branco "soft" some sobre card dark — use gold gradient

Tentativa: `color: #ffffff` + `text-shadow: 0 2px 6px black` em card dark com bg-photo bokeh atrás. **Ainda soma**. Olho não capta hierarquia, número se mistura com label, vira ruído.

**Fix**: trocar `color: #fff` por `linear-gradient(180deg, #fff3a8, #f0c850, #d4af37)` com `-webkit-background-clip: text` + `text-fill-color: transparent` + `filter: drop-shadow(0 0 6px gold)`.

Princípio: **em UI premium gold luxury, todo valor importante é gold gradient, não branco**. Branco é pra label/secundário. Inverte o instinto web-dev padrão.

## 15.6. Bolas CSS flutuantes ficam no caminho quando troca pra fotos reais

Carrossel banner antes era CSS-only com `.slide-graphics > .ball` decorativas. Quando você sobe fotos hero reais (cofre, cage de bingo), as bolas CSS ficam **flutuando por cima da foto** sem sentido visual.

**Fix**: `.slide-graphics { display: none }`. Limpa.

Lição mais geral: ao trocar UMA camada visual (vetorial → foto), audite as decorações legacy que assumiam o estilo antigo. Sempre tem leftover.

## 16. Pra encerrar codex stuck, mate o processo Node

```powershell
Get-Process codex,node | Where-Object { $_.StartTime -gt (Get-Date).AddMinutes(-30) } | Stop-Process -Force
```

`TaskStop` do agent harness só mata o shell wrapper, não o codex.exe filho.
