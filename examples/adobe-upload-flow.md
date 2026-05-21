# Adobe Upload Flow (executable)

3-step flow pra subir PNG local pra Adobe Storage e receber `presignedAssetUrl` trusted (whitelisted pelas tools `image_*`).

## Passo 1: init

Use a tool `asset_initialize_file_upload`:

```python
result = mcp__adobe-creativity__asset_initialize_file_upload(
    path="meu-projeto/foto.png",     # path relativo ao cloud-content
    file_size=1528630,                # bytes (use stat -c %s)
    media_type="image/png"            # ou image/jpeg, application/pdf
)
# result["transfer_document"]["_links"]["...transfer"][0]["href"]
#   → URL pra PUT (única se < 10MB)
```

## Passo 2: PUT bytes

```bash
TRANSFER_URL="https://at.adobe.com/CdnX88GtBeLwczKw"  # do passo 1
curl -L -X PUT --data-binary @foto.png "$TRANSFER_URL"
# espera HTTP 200, sem body
```

Pra arquivos >10MB: split em chunks de `repo:blocksize` bytes e PUT cada um no respectivo `block/transfer[i]`. Geralmente até 50MB cabe em 1 chunk.

## Passo 3: finalize

```python
result = mcp__adobe-creativity__asset_finalize_file_upload(
    filename="foto.png",
    transfer_document=<TODO_O_TRANSFER_DOC_DO_PASSO_1>  # INTEIRO, todos campos
)
# result["assets"][0]["presignedAssetUrl"]
#   → URL Adobe-trusted, válida 1h
```

**Importante**: passar o `transfer_document` **EXATAMENTE como veio do init**. Cortar campos (`repo:reltype`, `component_id`, `repo:expires`, `_links.extend`) retorna `"Bad Request"`.

## Passo 4: usar em qualquer tool image_*

```python
mcp__adobe-creativity__image_remove_background(
    imageURI="https://at.adobe.com/sY0LTOCWIlR0IbIO"  # presignedAssetUrl
)
# result["results"][0]["outputUrl"]
#   → URL do resultado, válida 1h
```

## Passo 5: download

```bash
curl -s -L "https://photoshop-api.adobe.io/v2/short-url/urn:aaid:ps:US:..." \
  -o resultado.png
```

`curl -L` segue redirect (necessário, short-URL Adobe redireciona).

## Batch paralelo (5 arquivos)

Em pseudo-código:

```python
# 1. init em paralelo
init_results = parallel([
    asset_initialize_file_upload(path=f"meu/{f}", file_size=size_of(f), media_type="image/png")
    for f in files
])

# 2. PUT bytes em paralelo (curl &)
parallel([
    curl_put(init.transfer_document._links.transfer[0].href, file_bytes)
    for init, f in zip(init_results, files)
])

# 3. finalize em paralelo
finalize_results = parallel([
    asset_finalize_file_upload(filename=basename(f), transfer_document=init.transfer_document)
    for init, f in zip(init_results, files)
])

# 4. tool image_* em paralelo
edited_results = parallel([
    image_remove_background(imageURI=final.presignedAssetUrl)
    for final in finalize_results
])

# 5. download paralelo
parallel([
    curl_get(edit.outputUrl, output_path=f"./out/{f}")
    for edit, f in zip(edited_results, files)
])
```

Tempo total: ~30-60s pra 5 arquivos (vs 3-5min sequencial).

## Limites práticos

- `file_size` max: 9007199254740991 (~9 PB, sem limite prático)
- `block_size` max: 52428800 (50MB)
- Presigned URL validade: 1h
- Sem rate limit explícito; mas paralelizar >20 simultâneos pode degradar
