# 03 - Adobe Photoshop API via MCP

Photoshop API expõe ~30 ops úteis (remove-bg, tint, exposure, blur, vectorize, etc) via MCP. Acessa qualquer JPG/PNG por URL pública, mas só **domínios whitelisted**. A maneira universal é upload pra Adobe storage primeiro.

## Domínios whitelisted (descobrir empiricamente)

`image_remove_background` e cia REJEITAM URLs externas com:

> "URL domain not whitelisted: jogos.lucasaugusto.dev. Only trusted domains are allowed for security reasons."

A whitelist inclui:
- `at.adobe.com` (Adobe storage trusted, gerado por upload)
- `photoshop-api.adobe.io` (output das ops)
- `stock-apex-images-prod-*.s3.amazonaws.com` (Stock licensed downloads)

**Conclusão**: pra processar imagem externa, **upload primeiro pra Adobe storage**.

## Upload flow (3 passos)

### Passo 1 — init

```python
mcp__adobe-creativity__asset_initialize_file_upload(
    path="meu-projeto/foto.png",
    file_size=1528630,
    media_type="image/png"
)
```

Retorna `transfer_document` com `_links`:

```json
{
  "filename": "foto.png",
  "directory_asset_id": "urn:aaid:sc:US:0b9e...",
  "transfer_document": {
    "repo:size": 1528630,
    "repo:blocksize": 10485760,
    "_links": {
      "http://ns.adobe.com/adobecloud/rel/block/transfer": [
        {"href": "https://at.adobe.com/CdnX88GtBeLwczKw"}
      ],
      "http://ns.adobe.com/adobecloud/rel/block/finalize": {"href": "..."}
    }
  }
}
```

### Passo 2 — PUT bytes

Pra arquivo <10MB (blocksize default): **um único PUT** no primeiro `block/transfer` link.

```bash
curl -L -X PUT --data-binary @foto.png "https://at.adobe.com/CdnX88GtBeLwczKw"
```

Retorna HTTP 200 sem body. Sem auth header necessária — URL é presigned.

Pra arquivos >10MB: split em chunks de `repo:blocksize` bytes, PUT cada um no respectivo `block/transfer[i]`.

### Passo 3 — finalize

```python
mcp__adobe-creativity__asset_finalize_file_upload(
    filename="foto.png",
    transfer_document=<TRANSFER_DOC_COMPLETO_DO_INIT>
)
```

**Importante**: passar o transfer_document **EXATAMENTE como veio**, todos os campos (`repo:reltype`, `component_id`, `repo:expires`, `repo:if-match`, `_links` completo incluindo `block/extend`). Cortar campos retorna `"Bad Request"`.

Retorna:
```json
{
  "assets": [{
    "name": "foto.png",
    "assetId": "urn:aaid:sc:US:85c5...",
    "presignedAssetUrl": "https://at.adobe.com/sY0LTOCWIlR0IbIO",
    "presignedRenditionUrl": "..."
  }]
}
```

A `presignedAssetUrl` está em domínio whitelisted — pode ser passada pra qualquer ferramenta de editing.

## Ops mais úteis

### Remove background

```python
mcp__adobe-creativity__image_remove_background(
    imageURI="https://at.adobe.com/sY0LTOCWIlR0IbIO"
)
```

Retorna `{outputUrl: "https://photoshop-api.adobe.io/v2/short-url/urn:aaid:ps:US:..."}`.

Bordas Adobe são **dramaticamente melhores** que prompt "transparent" no Codex — sem halo, sem artefato. Ideal pra logos, ícones, pessoas.

Mas: **subject único**. Se imagem tem múltiplos elementos ou cena complexa, modelo pode pegar o errado.

### Monochromatic tint (mudar cor dominante)

```python
mcp__adobe-creativity__image_apply_monochromatic_tint(
    imageURIs=["https://..."],
    options={"hue": 42, "saturation": 55, "lightness": 5}  # hue gold/amber
)
```

Hue values úteis:
- 0 = vermelho
- 42 = gold/amber
- 60 = amarelo
- 120 = verde
- 200 = azul
- 280 = roxo

### Adjust color temperature (warm/cool)

```python
mcp__adobe-creativity__image_adjust_color_temperature(
    imageURIs=["..."],
    options={"temperature": 25}  # positivo = warm, negativo = cool
)
```

### Vibrance/Saturation (pop the colors)

```python
mcp__adobe-creativity__image_adjust_vibrance_and_saturation(
    imageURIs=["..."],
    options={"vibrance": 30, "saturation": 15}
)
```

### Vectorize (raster → SVG)

```python
mcp__adobe-creativity__image_vectorize(imageURIs=["..."])
```

Útil pra ícones que precisam ser escalados infinitamente.

### Lens blur (bokeh)

```python
mcp__adobe-creativity__image_apply_lens_blur(imageURI="...")
```

Pra adicionar profundidade fake.

## Download do resultado

`outputUrl` é short-URL Adobe. Use `curl -L` (segue redirect):

```bash
curl -s -L "https://photoshop-api.adobe.io/v2/short-url/urn:aaid:ps:US:..." -o resultado.png
```

## Patterns de combinação

### Remove-bg → Tint → Vectorize (pipeline ícone)

1. Upload PNG do ícone com fundo
2. `image_remove_background` → PNG transparente
3. `image_apply_monochromatic_tint` (hue=42) → ícone em gold
4. `image_vectorize` → SVG escalável

### Stock → Tint → Plug (pipeline foto temática)

1. `asset_search` no Stock pelo conceito
2. `asset_license_and_download_stock`
3. Upload pra Adobe storage (se for usar em editing)
4. `image_apply_monochromatic_tint` pra alinhar paleta com tema do projeto
5. Download + plug

## Limitações

- Edge cases: subjects com furos / negative space (anel, garfo) → remove-bg pega mal
- Vectorize falha com fotos complexas (cena com vários objetos)
- Operações são síncronas e demoram ~3-10s cada
- Sem batch nativo — paralelize chamadas tool
- Generative Fill / AI Replace NÃO está exposto (limitação MCP atual)
