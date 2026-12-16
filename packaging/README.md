# Empacotamento Cydia — proposta

Esta pasta descreve como empacotar um aplicativo **já compilado**. Nenhum `.app`, `.deb` ou índice Cydia é fornecido ou gerado automaticamente. A compilação depende de Xcode e de um SDK iOS capaz de produzir um binário ARMv7 para iOS 9.

## Requisitos

A máquina de empacotamento precisa ter `bash`, `dpkg-deb`, `dpkg-scanpackages` e `gzip`. O script não compila o app nem baixa dependências.

O script também não assina o aplicativo nem cria entitlements. A assinatura adequada ao toolchain e ao método de instalação precisa ser configurada e testada separadamente; o build phase antigo que dependia de caminhos fixos do JailCoder foi removido.

## Gerar um pacote local

Na raiz do repositório, passe o caminho de um `.app` válido e, opcionalmente, a versão:

```sh
./scripts/package-cydia.sh /caminho/para/DiscordClassic.app 1.4
```

O script cria o `.deb`, `Packages` e `Packages.gz` em `docs/`, publicado pelo GitHub Pages. Ele falha se o aplicativo, o `Info.plist` ou as ferramentas necessárias estiverem ausentes. O Bundle ID do app e o campo `Package` são `com.darkerzinn.discordclassic`; por padrão, o pacote usa a versão pública `1.4`, alinhada a `CFBundleShortVersionString`. O número de build do app (`CFBundleVersion`) é mantido separadamente.

## Antes de publicar

O Pages está ativo em https://darkerzinn.github.io/iOS-Discord-Classic/ e já usa `docs/` do branch de desenvolvimento. Esse será o endereço-base do source Cydia depois que o pacote e `Packages.gz` forem gerados e verificados; no momento, não há `.deb`, índices ou feed pronto. Compile o app para ARMv7, inspecione o conteúdo do pacote, valide os índices e teste a instalação em um dispositivo antes de publicar.
