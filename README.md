# Discord Classic — cliente legado para iOS

Projeto comunitário e não oficial, baseado no [iOS-Discord-Classic original](https://github.com/TorutheRedFox/iOS-Discord-Classic), com foco em uma interface UIKit e mensagens para iPod touch de 5ª geração. Chamadas de voz estão fora do escopo.

Discord e suas marcas pertencem aos respectivos titulares. Este projeto não é afiliado, apoiado ou mantido pelo Discord.

## Status

A versão 1.4 foi compilada com Theos para ARMv7, com alvo mínimo iOS 9.0, e o executável, Bundle ID e metadados do app foram validados. A revisão Debian/Cydia `1.4-1` corrige a compatibilidade do arquivo instalador usando compressão gzip, suportada pelo Cydia legado do iOS 9; os índices APT foram regenerados e inspecionados. **O app ainda não foi testado em um iPod real; portanto, a compatibilidade no dispositivo e com o serviço não está confirmada.**

A interface nativa inclui navegação por servidores e canais, chat, histórico paginado, configurações, membros e visualização de imagens e anexos de vídeo. Chamadas não estão incluídas.

- Site: [Discord Classic](https://darkerzinn.github.io/iOS-Discord-Classic/)
- Repositório: [Darkerzinn/iOS-Discord-Classic](https://github.com/Darkerzinn/iOS-Discord-Classic)
- Fonte Cydia: `https://darkerzinn.github.io/iOS-Discord-Classic/`
- Download direto: [Pacote Cydia 1.4-1 (app 1.4, .deb)](https://darkerzinn.github.io/iOS-Discord-Classic/com.darkerzinn.discordclassic_1.4-1_iphoneos-arm.deb)

Para adicionar a fonte no Cydia, abra **Fontes → Editar → Adicionar** e informe a URL acima.

## Compatibilidade

- Dispositivo pretendido: iPod touch (5ª geração)
- Sistema mínimo declarado pelo app e pacote: iOS 9.0
- Sistema de interesse: iOS 9.3.5
- Arquitetura: ARMv7, dispositivo
- Interface: UIKit nativa; o backend permanece baseado em APIs, sem WebView
- Identificador: `com.darkerzinn.discordclassic`

O build validado usou o SDK iPhoneOS 16.5 do Theos para produzir um binário ARMv7 com alvo mínimo iOS 9.0. Isso comprova a geração e a arquitetura do artefato, mas não substitui o teste no hardware ou a confirmação de que as APIs do serviço continuam compatíveis.

## Segurança e compatibilidade com o serviço

O cliente solicita um token de usuário e o envia como credencial nas requisições ao serviço. O valor salvo é armazenado no Chaveiro do iOS; a migração tenta remover a cópia antiga de `NSUserDefaults` depois de gravar com sucesso. **Nunca compartilhe seu token.**

Este cliente usa interfaces e APIs não oficiais, que podem mudar ou deixar de funcionar. A [documentação oficial do Discord sobre OAuth2](https://docs.discord.com/developers/topics/oauth2) alerta desenvolvedores para não automatizarem contas comuns de usuário (self-bots) fora dos fluxos e APIs permitidos. O uso pode contrariar as regras do serviço ou resultar em bloqueio; não use uma conta importante.

## Build e empacotamento

Requisitos para o build Linux: Theos com SDK iPhoneOS 16.5, toolchain ARMv7, `make` e Python 3. O SDK iOS 9.3 disponível neste ambiente não concluiu o link por referências de simulador e ausência de `liblaunch`; por isso, o build validado usou o SDK 16.5 com deployment target 9.0.

```sh
./scripts/build-theos.sh
./scripts/package-cydia.sh build/DiscordClassic.app 1.4-1
```

O `.app` é produzido em `build/DiscordClassic.app` (ignorado pelo Git). O pacote Debian `1.4-1` é uma revisão de empacotamento da versão do app `1.4`; os arquivos criados em `docs/` são `com.darkerzinn.discordclassic_1.4-1_iphoneos-arm.deb`, `Packages` e `Packages.gz`. O script força gzip, formato que o instalador legado do Cydia consegue ler, e valida a estrutura antes de atualizar os índices. Instruções adicionais estão em [`packaging/README.md`](packaging/README.md).

Instalações antigas identificadas como `com.Trevir.Discord` têm outro Bundle ID e podem exigir nova instalação e login.

## Créditos e licença

Este trabalho preserva os créditos existentes e a licença MIT do projeto original, incluída em [`LICENSE`](LICENSE). O README upstream atribui a base do cliente ao Discord Classic de cellomonster. Código e recursos de terceiros continuam sujeitos aos avisos e licenças respectivos.
