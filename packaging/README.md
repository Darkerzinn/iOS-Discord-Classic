# Build e empacotamento Cydia

O script de empacotamento recebe um `.app` já compilado e gera um pacote Debian e índices APT em `docs/`. Ele não compila o aplicativo.

## Ambiente de build validado

O build concluído usou Linux com Theos e SDK iPhoneOS 16.5, compilando para ARMv7 com alvo mínimo iOS 9.0. O script valida o executável e os metadados do `Info.plist`. O SDK iOS 9.3 disponível neste ambiente não concluiu o link devido a referências de simulador e à ausência de `liblaunch`; por isso, não foi usado para o artefato publicado.

A compilação não foi testada em um iPod touch real. Arquitetura e metadados validados não confirmam, por si só, a execução no iOS 9.3.5 nem a compatibilidade atual com o serviço.

## Gerar novamente

Requisitos: Theos, SDK iPhoneOS 16.5, toolchain ARMv7, `make`, Python 3, `dpkg-deb`, `dpkg-scanpackages` e `gzip`.

Na raiz do repositório:

```sh
./scripts/build-theos.sh
./scripts/package-cydia.sh build/DiscordClassic.app 1.4
```

O build cria `build/DiscordClassic.app`; esse diretório é ignorado pelo Git. O empacotador cria:

- `docs/com.darkerzinn.discordclassic_1.4_iphoneos-arm.deb`
- `docs/Packages`
- `docs/Packages.gz`

O Bundle ID do app e o identificador do pacote são `com.darkerzinn.discordclassic`. A versão pública é `1.4`; `CFBundleVersion` permanece `1.0` como número de build.

## Distribuição

O GitHub Pages publica o diretório `docs/` do branch `feat/ios9-native-chat-refresh`:

- Site e fonte Cydia: <https://darkerzinn.github.io/iOS-Discord-Classic/>
- Pacote direto: <https://darkerzinn.github.io/iOS-Discord-Classic/com.darkerzinn.discordclassic_1.4_iphoneos-arm.deb>

Para adicionar a fonte ao Cydia, informe a URL-base em **Fontes → Editar → Adicionar**. Os índices `Packages` e `Packages.gz` são gerados pelo script junto com o `.deb`.
