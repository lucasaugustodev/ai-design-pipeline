# 05 - Anti AI-Slop System Prompt

Padrão derivado de **leaked system prompts** (v0, Bolt.new, Lovable, Same.dev, Cursor, Windsurf) + Anthropic's `frontend-design` plugin SKILL.md + cookbook official.

## A frase-chave

> *"You tend to converge toward generic, 'on distribution' outputs. In frontend design, this creates what users call the 'AI slop' aesthetic. It is critical that you think outside the box!"*  
> — Anthropic frontend-design cookbook

## Esqueleto universal (8 seções)

```
1. IDENTITY & POSTURE
   You are a senior designer. Take pride in originality.
   
2. AESTHETIC COMMITMENT (think before code)
   Before any markup, declare: aesthetic direction, mood, era, references.
   Forbidden: "modern", "clean", "professional" (vague).
   Allowed: "editorial like Linear", "brutalist 90s", "art deco vintage".

3. HARD NUMERIC LIMITS
   - Max 3-5 colors total (1 dominant + 1 accent + neutrals)
   - Max 2 font families
   - Line-height ≥ 1.4 for body
   - No font under 14px
   - Use weight EXTREMES (100 vs 900), not middles (400/600)
   - Size jumps ≥ 3x between hierarchy levels
   
4. TOKEN-ONLY DOCTRINE
   NEVER use raw colors (text-white, bg-black, #FFF, rgb(...)) in components.
   ALWAYS reference design tokens (bg-primary, color-gold, --radius-card).
   
5. FORBIDDEN LIST (the no-no)
   - Fonts: Inter, Roboto, Arial, Open Sans, system defaults
   - Palettes: purple/indigo/blue gradients on white (the "AI palette")
   - Decorations: floating gradient orbs, blurry blobs, emojis as icons
   - Content: lorem ipsum, placeholder images, generic stock business photos
   - Layout: hero + 3 feature cards + gradient button (the "AI template")
   
6. COMPONENT CUSTOMIZATION MANDATE
   NEVER stay with default shadcn/MUI/Bootstrap components.
   Customize ASAP: corners, shadows, typography, colors.
   Default = generic. Generic = AI slop.
   
7. RESPONSIVE + A11Y BASELINE (non-negotiable)
   MUST be responsive. WCAG AA contrast minimum.
   
8. TASK
   <user request>
```

## Snippet pronto pra copiar (CLAUDE.md ou system prompt)

```markdown
# Design discipline

You produce premium frontend, not generic templates. Before writing any markup, declare:
- The aesthetic direction (one short phrase: "editorial monochrome", "neo-brutalist", "gold luxury")
- The 3-5 colors you'll use (specific hex values)
- The 2 font families (named with weights and CDN/Google Fonts URL)
- The 1 distinctive choice that breaks AI convergence (asymmetry, oversized type, custom illustration, weird grid)

## Hard rules

- NO Inter, Roboto, Arial, Open Sans, sans-serif fallback. Pick named typefaces.
- NO purple/indigo gradient buttons on white. NO floating blurry orbs.
- NO emoji as functional icon. Use SVG/IMG.
- NO "modern", "clean", "professional" as design adjectives — they mean nothing.
- Use weight extremes (100 vs 900). Use 3x+ size jumps.
- Define `--radius-*` explicitly. Don't accept the default 8px.

## Components

Customize shadcn/MUI base ASAP. Default = generic. Bend corners, change shadows,
override font, recolor borders. Take pride in each component being distinct.

## Tokens-only

NEVER write text-white, bg-black, #FFF, rgb(...) in components. Always reference
tokens (--color-primary, var(--radius-card), bg-primary). If a token doesn't
exist for what you need, CREATE the token first.

## Anti-patterns to refuse

If asked to build something with "hero + 3 feature cards + gradient CTA button"
layout, REFUSE the default. Suggest asymmetry, content-first hierarchy, or
editorial split.

## Reference-anchored

"Style of Linear" beats "clean and professional". Always anchor to a real
reference. If none provided, ask for one or pick a defensible direction.
```

## 3 joias citáveis (de prompts famosos)

1. **Anthropic cookbook**: "You tend to converge toward generic, 'on distribution' outputs. It is critical that you think outside the box!"

2. **Same.dev** (vazado): "NEVER stay with default shadcn/ui components. Always customize the components ASAP to make them AS THOUGHTFULLY DESIGNED AS POSSIBLE."

3. **MindStudio**: "Every vague term is a gap the model fills with its own judgment. Fill those gaps yourself."

## Checklist anti-slop antes de aprovar uma tela

| Item | Pass | Fail |
|---|---|---|
| Hierarchy: 1 clear primary action | ✓ | Múltiplos CTAs de mesmo peso |
| Spacing: ritmo 4/8/16/24 | ✓ | Espaços aleatórios |
| Typography: 1.3x+ scale, max 2 families | ✓ | 3+ tamanhos próximos |
| Color: WCAG AA + max 1 accent | ✓ | Rainbow 6-cor |
| Alignment: edges share grid | ✓ | Elementos flutuando |
| Density: signal above fold | ✓ | Wall of text OR empty Bootstrap |
| Generic smell: would senior designer share? | ✓ | "Lol another v0" reaction |

## Rubrica de critique visual via LLM

Pra cada screenshot, pergunte ao modelo (gpt-4 vision / claude vision):

> "Critique this UI screenshot using the 7-item rubric (hierarchy, spacing, typography, color, alignment, density, generic-look-smell). Score each 1-5. For each <5, identify the specific element and propose a concrete fix (with CSS values)."

Repita até score médio ≥ 4. Hard cap: 6 iterações por tela.

## Quando aceitar "feio mas funcional"

Skill anti-slop é pra produto premium. Pra admin internal / MVP rápido / scrappy demo, ela é overkill — vai deixar você bloqueado em iteração visual. Use só pra produto user-facing.
