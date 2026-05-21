# 02 - Adobe Stock via MCP

Adobe Stock tem 200M+ fotos/vetores. Via MCP, dá pra `search` → `preview` → `license` → `download` totalmente automatizado. Free tier tem milhares de assets de boa qualidade.

## Fluxo de 4 passos

```
asset_search(entityScope=StockAsset, query=...)
  ↓ retorna thumbnails low-res (240px)
[escolher visualmente baixando thumbnail]
  ↓
asset_license_and_download_stock(assetId)
  ↓ retorna presigned S3 URL full-res (1h validade)
[download via curl/Invoke-WebRequest]
```

## Setup

```python
mcp__adobe-creativity__adobe_mandatory_init(skill_name="meu-projeto", skill_version="1.0")
```

Chamar uma vez por sessão.

## Search

```python
mcp__adobe-creativity__asset_search(
    entityScope="StockAsset",  # CCAsset, DCAsset, LightroomAsset, StockAsset, GenAIAsset
    query="night city street bokeh blurred warm yellow lights",
    filters={
        "contentType": "Photo",  # Photo, Video, Vector, Illustration, Template, Audio, 3D
        "orientation": "portrait",  # landscape, portrait
        "pricing": "free"  # free, core
    },
    limit=10
)
```

Retorna lista de `{id, name, renditionURL, width, height, score, pricing, isGenTech}`.

`renditionURL` é thumbnail 240px. **Não use no editing workflow** — qualidade ruim.

## Preview (escolher visualmente)

`asset_inline_preview` falha com URL do `t4.ftcdn.net` (CDN Stock). Solução: baixe a thumbnail via curl e abra com tool de visão local:

```powershell
Invoke-WebRequest "https://t4.ftcdn.net/jpg/..." -OutFile "tmp/asset1.jpg"
```

Visualize, escolha o melhor por `id`.

## License + Download

```python
mcp__adobe-creativity__asset_license_and_download_stock(assetId="238877836")
```

Retorna `{state: "just_purchased", downloadUrl: "https://stock-apex...s3.eu-west-1.amazonaws.com/..."}`.

URL válida 1 hora. Free assets não consomem licença adicional — você pode re-chamar a tool e receber URL nova.

## Tips de search

- **Quando filtros são restritivos demais → 0 hits**: comece com query ampla, só filtre `contentType` (Photo / Illustration / Video). Evite combinar muitos filtros (`portrait + free + photo + 4K`).
- **Score alto (>30000) costuma indicar relevância semântica boa** — confira top 3-5.
- **`isGenTech: true`** indica imagem AI-generated dentro do próprio Stock. Pode usar igual; check qualidade.
- **Pra ícones específicos**, busque "icon" como `contentType=Illustration` — vetores SVG-equivalent.

## Padrões de query que funcionaram (case Patrão)

| Asset | Query | Resultado |
|---|---|---|
| Background bokeh | `city night street lights blurred bokeh background atmospheric` | "Blurred buildings with bokeh lights at night" — score 40454 |
| Bolas loteria | `bingo balls colorful lotto machine numbers white` | "Colourful lottery balls in a machine" — perfeito |
| Moedas pretas | `stack gold coins isolated black premium luxury 3D` | "Stacking gold coin in treasure sack on black background" |
| Logo leão | `gold lion head logo emblem premium luxury crest royal` | "Lion Gold Logo Design Mascot Template" — score 48589 |

## Limitações

- Stock retorna **240px thumbnails** no search — qualidade ruim só pra escolha visual
- Free tier muda com o tempo, algumas ex-free viram paid
- Pessoas / rostos: cuidar de release de modelo (Stock indica se tem)
- Quality muito variável dentro da mesma query — sempre verifique top 5

## Quando NÃO usar Stock (use Codex image_gen)

- Asset específico do tema do projeto (logo customizado, banner cinematográfico com elementos da marca)
- Quando você precisa de coerência visual entre múltiplos assets (mesmo estilo, paleta, mood)
- Quando o termo de busca não encontra exatamente o que quer
