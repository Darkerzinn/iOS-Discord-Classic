# Empacotamento Cydia — proposta

Esta pasta descreve como empacotar um aplicativo **já compilado**. Nenhum `.app`, `.deb` ou índice Cydia é fornecido ou gerado automaticamente. A compilação depende de Xcode e de um SDK iOS capaz de produzir um binário ARMv7 para iOS 9.

## Requisitos

A máquina de empacotamento precisa ter `bash`, `dpkg-deb`, `dpkg-scanpackages` e `gzip`. O script não compila o app nem baixa dependências.

O script também não assina o aplicativo nem cria entitlements. A assinatura adequada ao toolchain e ao método de instalação precisa ser configurada e testada separadamente; o build phase antigo que dependia de caminhos fixos do JailCoder foi removido.

## Gerar um pacote local

Na raiz do repositório, passe o caminho de um `.app` válido e, opcionalmente, a versão:

```sh
./scripts/package-cydia.sh /caminho/para/DiscordClassic.app 0.1.0
```

O script cria o `.deb`, `Packages` e `Packages.gz` em `docs/`, que é a pasta preparada para GitHub Pages. Ele falha se o aplicativo, o `Info.plist` ou as ferramentas necessárias estiverem ausentes. O pacote usa os valores de `packaging/control`; o identificador ainda é provisório.

## Antes de publicar

Confirme o Bundle ID do aplicativo e o identificador do pacote; confirme também o repositório GitHub e o URL final do Pages. Compile, inspecione o conteúdo do `.deb`, valide os índices e teste a instalação em um dispositivo compatível. Só então publique os artefatos em `docs/` e configure o source no Cydia. Atualmente não há URL de source nem release confirmados.
