# 04 - Tailscale Deploy

Quando precisa subir PNGs / código / assets pra uma VM remota e SSH direto está bloqueado por ACL/firewall, **Tailscale SSH é o caminho mais simples** — autenticação por tag, sem chave.

## Setup (uma vez)

1. `tailscale up` em ambas as máquinas (cliente + servidor)
2. Configurar ACL no Tailscale admin: cliente é `tag:lucas-pessoal`, server é `tag:server`, permitir `ssh tag:lucas-pessoal → tag:server`
3. Habilitar Tailscale SSH no servidor: `tailscale up --ssh`

Documentado em [reference_tailscale_acl_lockdown.md](https://tailscale.com/kb/1018/install-windows/).

## Listar tailnet

```bash
tailscale status
```

Mostra IP tailnet (100.x.x.x), hostname e online/offline de cada peer.

## SSH

```bash
tailscale ssh root@lucas-ambiente -- "comando aqui"
```

Funciona sem chave. Login via OAuth Tailscale na primeira vez (no app desktop).

## Upload de binário (`cat | pipe`)

PowerShell 5.1 NÃO tem `Get-Content -AsByteStream`. Use **Bash** (Git Bash funciona no Windows):

```bash
for f in lion-patrao.png avatar-rei.png nav-icon-home.png; do
  cat "$f" | tailscale ssh root@lucas-ambiente -- "cat > /var/www/jogos/patrao-assets/$f" \
    && echo "$f uploaded ($(stat -c %s $f) bytes)"
done
```

Cada upload via TCP tunnel Tailscale. Velocidade típica: 5-20MB/s.

## Servir HTTPS público

Se a VM remota tem nginx + domínio público:

1. Crie diretório: `mkdir /var/www/<seu-site>/assets/`
2. Adicione location no nginx config:

```nginx
location /assets/ {
    alias /var/www/<seu-site>/assets/;
    autoindex on;
    add_header Cache-Control "public, max-age=3600";
    add_header Access-Control-Allow-Origin "*";
}
```

3. `nginx -s reload`
4. URLs ficam `https://seudominio.com/assets/X.png`

## Padrão prático: upload PNGs locais → URL pública

```bash
# 1. Setup remote dir
tailscale ssh root@meu-vm -- "mkdir -p /var/www/site/uploads && chmod 755 /var/www/site/uploads"

# 2. Upload (paralelo no Bash)
for f in *.png; do
  ( cat "$f" | tailscale ssh root@meu-vm -- "cat > /var/www/site/uploads/$f" && echo "$f ok" ) &
done
wait

# 3. Verificar
curl -sI "https://seudominio.com/uploads/foo.png" | head -3
```

## Por que não SCP direto?

SCP pelo IP público (`scp file root@1.2.3.4:/path`) **dá timeout** se Tailscale ACL fez lockdown da máquina cliente. Solução é via tailscale ssh pipe.

Se quiser SCP via Tailscale, use o IP tailnet:

```bash
scp -i /caminho/chave foo.png root@100.90.152.103:/path
```

Mas autenticação SSH com chave precisa estar configurada do lado do server.

## Limitações

- Tailscale ssh não suporta `scp` puro (sem chave) — use `cat | pipe`
- Pipe `cat` é "all or nothing" — se conexão dropa no meio, arquivo fica truncado. Verifique tamanho com `stat -c %s` depois.
- Pra arquivos grandes (>100MB), prefira SCP via IP tailnet com chave configurada.

## Trick: Tailscale Funnel (porta pública)

Pra expor porta local como URL pública (sem precisar de outra VM):

```bash
tailscale funnel --bg 8100
```

Recebe URL `https://desktop-pc.tailnet-xxxxx.ts.net`.

Útil pra: webhook receivers, demos rápidos, expose dev server. Mas tem que estar habilitado no plano Tailscale (free permite, mas com `tag:funnel` no ACL).
