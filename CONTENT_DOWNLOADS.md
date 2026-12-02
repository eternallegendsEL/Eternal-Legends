# Download de conteúdo por etapas

O jogo agora inicia em `scenes/bootstrap.tscn`. A tela inicial baixa e valida `client-base.pck`, que contém o fundo, fontes e imagens da interface usados pelo login. Depois abre o login normalmente.

Antes de abrir a fazenda, `scripts/main_menu.gd` solicita `farm-base.pck`. Os dois pacotes são guardados em `user://content/`, verificados por SHA-256 e montados com `ProjectSettings.load_resource_pack()`. Depois do primeiro download, podem ser usados sem conexão.

## Publicação

O workflow `.github/workflows/android-build.yml` exporta:
- `EternalLegends-debug.apk`: executável inicial, sem os grandes recursos da fazenda.
- `client-base.pck`: recursos necessários para iniciar e mostrar o login.
- `farm-base.pck`: modelos e recursos da fazenda.
- `manifest.json`: URLs, tamanhos e hashes SHA-256.

Em pushes na branch `main` e em execuções manuais, o workflow publica os três arquivos na Release `game-content`. O repositório precisa permitir que o `GITHUB_TOKEN` crie/atualize releases (workflow permission `contents: write`).

## Observações

- O APK precisa manter a permissão de internet habilitada.
- O endereço do manifesto está em `autoload/content_manager.gd`.
- Os arquivos baixados ficam no armazenamento privado do aplicativo. Desinstalar o aplicativo apaga esses arquivos.
- O manifesto em cache permite usar pacotes já baixados quando o aparelho estiver offline.
- O primeiro acesso exige internet para baixar o pacote do login; a fazenda é baixada ao tocar em **JOGAR**.
