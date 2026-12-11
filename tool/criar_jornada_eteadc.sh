#!/usr/bin/env bash
# Cria o endereço https://jornada-eteadc.web.app e publica nele a versão web atual
# do Jornada ETEADC. O endereço antigo (GitHub Pages) continua funcionando.
#
# Uso no Cloud Shell (https://shell.cloud.google.com):
#   cd ~ && git clone --depth 1 https://github.com/arthurlima-cmd/jornada-ete.git
#   bash ~/jornada-ete/tool/criar_jornada_eteadc.sh
#
# Pode rodar de novo sempre que quiser atualizar o endereço com a última versão.
set -euo pipefail

PROJETO=compettec-ui6cbh
SITE=jornada-eteadc

cd "$(dirname "$0")/.."
git pull -q --ff-only || true            # pega a versão mais recente do repositório

# Login (só pede se ainda não estiver logado)
firebase projects:list >/dev/null 2>&1 || firebase login --no-localhost

# 1) Cria o site (se já existir, segue adiante)
firebase hosting:sites:create "$SITE" --project "$PROJETO" \
  || echo "Site $SITE já existe (ou o nome está em uso por outro projeto: veja a mensagem acima)."

# 2) Monta a pasta do site: o app compilado (docs/app) servido na raiz do endereço
rm -rf site-curto
cp -r docs/app site-curto
sed -i 's#<base href="/jornada-ete/app/">#<base href="/">#' site-curto/index.html
for f in docs/privacidade.html docs/excluir-conta.html docs/estilo.css; do
  [ -f "$f" ] && cp "$f" site-curto/
done

# 3) Configuração só deste site, a partir do firebase.json do projeto
jq '{hosting: (.hosting | map(select(.target == "jornada")) | .[0]
               | del(.target) | .site = "'"$SITE"'" | .public = "site-curto")}' \
  firebase.json > firebase-curto.json

# 4) Publica
firebase deploy --only hosting --project "$PROJETO" --config firebase-curto.json

echo
echo "Pronto!  App:         https://$SITE.web.app"
echo "         Privacidade: https://$SITE.web.app/privacidade.html"
echo
echo "Falta um passo no console, para o login funcionar no endereço novo:"
echo "  Firebase -> Authentication -> Configurações -> Domínios autorizados -> adicionar $SITE.web.app"
