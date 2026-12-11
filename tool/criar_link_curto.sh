#!/usr/bin/env bash
# Cria o endereço curto https://jornada-eteadc.web.app e publica nele o Jornada ETEADC.
# O endereço atual (GitHub Pages) continua funcionando.
#
# Uso, no Cloud Shell (https://shell.cloud.google.com):
#   git clone --depth 1 https://github.com/arthurlima-cmd/jornada-ete.git ~/jornada-ete 2>/dev/null \
#     || git -C ~/jornada-ete pull
#   bash ~/jornada-ete/tool/criar_link_curto.sh
#
# Pode rodar de novo sempre que quiser atualizar o endereço curto com a versão mais nova.
set -euo pipefail

PROJETO=compettec-ui6cbh
SITE=jornada-eteadc
FIREBASE="npx -y firebase-tools@latest"

cd "$(dirname "$0")/.."

# 0) Login (só pede na primeira vez)
$FIREBASE projects:list >/dev/null 2>&1 || $FIREBASE login --no-localhost

# 1) Cria o site só se ele ainda não existir (sem perguntas no terminal)
if $FIREBASE hosting:sites:get "$SITE" --project "$PROJETO" >/dev/null 2>&1; then
  echo "Site $SITE já existe no projeto; vou só publicar."
else
  $FIREBASE hosting:sites:create "$SITE" --project "$PROJETO" --non-interactive \
    || { echo "Não foi possível criar o site $SITE (o nome pode estar em uso por outro projeto)."; exit 1; }
  echo "Site $SITE criado."
fi

# 2) Prepara a pasta: o app já compilado (docs/app), servido na raiz do endereço
rm -rf site-curto
cp -r docs/app site-curto
sed -i 's#<base href="/jornada-ete/app/">#<base href="/">#' site-curto/index.html
grep -q '<base href="/">' site-curto/index.html || { echo "Não achei o base href no index.html"; exit 1; }
cp docs/privacidade.html docs/excluir-conta.html docs/estilo.css site-curto/   # páginas legais

# 3) Configuração só para este site
cat > firebase-curto.json <<EOF
{
  "hosting": {
    "site": "$SITE",
    "public": "site-curto",
    "ignore": ["firebase.json", "**/.*", "**/node_modules/**"],
    "headers": [
      {
        "source": "**/@(index.html|flutter_bootstrap.js|flutter_service_worker.js|version.json|manifest.json)",
        "headers": [{ "key": "Cache-Control", "value": "no-cache" }]
      }
    ],
    "rewrites": [{ "source": "**", "destination": "/index.html" }]
  }
}
EOF

# 4) Publica
$FIREBASE deploy --only hosting --project "$PROJETO" --config firebase-curto.json

echo
echo "Pronto! App:         https://$SITE.web.app"
echo "        Privacidade: https://$SITE.web.app/privacidade.html"
echo
echo "Falta só uma vez: Firebase > Authentication > Configurações > Domínios autorizados"
echo "> Adicionar domínio > $SITE.web.app   (sem isso o login não funciona no endereço novo)"
