# 06 - Visual Iteration Loop

Pra elevar UI até nível premium sem perder horas refrescando o browser manualmente: **Chrome headless + screenshot + LLM critique + patch CSS + repeat**.

## O loop

```
1. write CSS/HTML change
2. chrome --headless --screenshot → iterN.png
3. Read iterN.png (LLM vision)
4. Critique vs rubrica 7-itens
5. Score ≥4 OR iter ≥ 6 → STOP
6. else → patch CSS → goto 1
```

Hard cap **6 iterações** por tela. Mais que isso vira yak shaving.

## Chrome headless one-liner (Windows)

```powershell
$chrome = "C:\Program Files\Google\Chrome\Application\chrome.exe"
& $chrome --headless=new --disable-gpu --hide-scrollbars `
  --window-size=1300,950 --virtual-time-budget=5000 `
  --screenshot="C:\path\out.png" `
  "http://127.0.0.1:8765/?cb=$(Get-Random)" 2>$null | Out-Null
```

Flags importantes:
- `--headless=new` — modo headless moderno (renderiza igual ao normal)
- `--virtual-time-budget=5000` — acelera setTimeout/RAF (rola animação rápido pra screenshot estável)
- `--hide-scrollbars` — sem scrollbar no print
- `?cb=$(Get-Random)` — cachebust pra recarregar CSS/JS recém-editado

## Linux/Mac

```bash
google-chrome --headless=new --disable-gpu --window-size=1300,950 \
  --screenshot=out.png "http://localhost:8765/?cb=$RANDOM"
```

## Tirar screenshot de telas específicas

Adicione query params no app pra navegar sem clique:

```javascript
// app.js
const initScreen = new URLSearchParams(location.search).get('screen');
if (initScreen && ['home','bets','stats','profile'].includes(initScreen)) {
    switchTab(initScreen);
}
const initOpen = new URLSearchParams(location.search).get('open');
if (initOpen === 'drawer')  document.getElementById('drawer-menu')?.classList.add('active');
if (initOpen === 'notif')   document.getElementById('notif-panel')?.classList.add('active');
if (initOpen === 'modal')   document.getElementById('modal-bet')?.classList.add('active');
```

Aí captura 4 telas + 3 overlays em paralelo:

```powershell
foreach ($s in 'home','bets','stats','profile') {
  & $chrome --headless=new --screenshot="iter-$s.png" "http://...?screen=$s" 2>$null
}
foreach ($o in 'drawer','notif','modal') {
  & $chrome --headless=new --screenshot="iter-$o.png" "http://...?open=$o" 2>$null
}
```

## Rubrica de critique (7 itens)

| Item | Pergunta | Score |
|---|---|---|
| **Hierarchy** | Um claro foco / CTA primário? | 1-5 |
| **Spacing** | Ritmo consistente (4/8/16/24)? | 1-5 |
| **Typography** | 1.3x+ scale entre níveis, max 2 families, line-height ≥1.4 body? | 1-5 |
| **Color contrast** | WCAG AA mínimo, max 1 accent? | 1-5 |
| **Alignment** | Edges compartilham grid, labels alinhados? | 1-5 |
| **Density** | Above-fold com signal, não empty Bootstrap nem wall of text? | 1-5 |
| **Generic-look smell** | "lol another v0" OR "wow, look at this"? | 1-5 |

Tie-breaker: *"would a senior product designer screenshot this to a friend as 'look at this nice thing' or 'lol another v0'?"*

## LLM-judge prompt

```
You are a senior product designer reviewing a mobile app screenshot.
For each of the 7 rubric items below, output:
- score (1-5)
- evidence (1 specific element name + measurable property)
- fix (1 concrete CSS change with values)

Items: hierarchy, spacing, typography, color/contrast, alignment, density, generic-smell

Then output overall score (mean) and stop condition: "DONE" if ≥4, "ITERATE" otherwise.
```

## Sinal numérico mensurável

Sempre que possível, complemente o LLM-judge com **uma métrica numérica boolean** que decide stop:

| Cenário | Sinal |
|---|---|
| Slide content overflowing | `scrollHeight - clientHeight === 0` |
| Hero image legible | text contrast ratio ≥ 4.5 |
| No layout shift | CLS < 0.1 |
| Card grid alignment | top edges within 2px tolerance |

Quando você tem sinal numérico, deixe o LLM-judge só pro subjetivo ("é bonito?"). Faz autonomous loop convergir 2x mais rápido.

## MCPs alternativos (mais sofisticados)

- **playwright-mcp** (microsoft) — screenshot + a11y tree + JS eval + console errors
- **chrome-devtools-mcp** — DevTools protocol full (computed styles, network, perf)
- **lost-pixel / Chromatic / Percy** — visual regression no CI

Pra dev local rápido, `chrome --headless --screenshot` direto é suficiente.

## Custo / latência

- 1 iter completo (screenshot + LLM critique + patch): **15-40s**
- 6 iter por tela: 90s-4min
- Custo: ~$0.05-0.15 por screen vision call (Sonnet/4o)

## Pegadinhas

- Animações CSS infinitas (shimmer, pulse) deixam screenshot inconsistente. `--virtual-time-budget` resolve.
- Modal aberto via JS precisa esperar o `transition` terminar — `--virtual-time-budget=2000+` ajuda.
- Web fonts demoram pra carregar — adicione `?cb=` e use `--virtual-time-budget=4000+`.
- Cache do Chrome headless pode persistir CSS antigo — use cachebust agressivo.
