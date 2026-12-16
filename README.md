# Discord Classic — cliente legado para iOS

Projeto comunitário e não oficial, baseado no [iOS-Discord-Classic original](https://github.com/TorutheRedFox/iOS-Discord-Classic), com foco em uma interface UIKit e mensagens para iPod touch de 5ª geração. A proposta de compatibilidade é iOS 9.3.5 e ARMv7. Chamadas de voz estão fora do escopo.

Discord e suas marcas pertencem aos respectivos titulares. Este projeto não é afiliado, apoiado ou mantido pelo Discord.

## Estado atual

A branch de desenvolvimento contém uma atualização de interface escura, navegação de servidores e canais, melhorias no envio e na atualização de mensagens, carregamento paginado do histórico e armazenamento do token no Chaveiro do iOS. O código ainda precisa de compilação com Xcode/SDK compatíveis e de testes em um dispositivo ARMv7. **Não há build `.app`, pacote `.deb` ou source Cydia publicado.**

O repositório público de desenvolvimento é [Darkerzinn/iOS-Discord-Classic](https://github.com/Darkerzinn/iOS-Discord-Classic). O [site do projeto](https://darkerzinn.github.io/iOS-Discord-Classic/) é publicado pelo GitHub Pages a partir de `docs/` no branch de desenvolvimento.

## Compatibilidade pretendida

- Dispositivo: iPod touch (5ª geração)
- Sistema mínimo configurado: iOS 9.0; alvo de teste: iOS 9.3.5
- Arquitetura: ARMv7, somente dispositivo
- Interface: UIKit nativa

Esses valores são alvos de configuração, não um resultado de build ou teste. O ambiente em que estas alterações foram preparadas não inclui Xcode nem o SDK iOS. As configurações do projeto aceitam builds para iPhoneOS, não para simulador; será necessário um toolchain Apple que ainda compile para ARMv7/iOS 9 e um teste em dispositivo real.

## Segurança e compatibilidade com o serviço

O cliente solicita um token de usuário e o envia como credencial nas requisições ao serviço. O valor salvo é armazenado no Chaveiro do dispositivo; a migração tenta remover a cópia antiga de `NSUserDefaults` depois de gravar com sucesso. Isso protege o armazenamento local, mas não transforma um token de usuário em um método oficial de autenticação nem torna o cliente oficial.

**Nunca compartilhe seu token.** O projeto usa interfaces e APIs não oficiais que podem mudar ou deixar de funcionar. A [documentação oficial do Discord sobre OAuth2](https://docs.discord.com/developers/topics/oauth2) alerta desenvolvedores para não automatizarem contas comuns de usuário (self-bots) fora dos fluxos e APIs permitidos. O uso deste cliente pode contrariar as regras do serviço ou resultar em bloqueio; não use uma conta importante.

## Build e distribuição

Abra `Discord Classic.xcodeproj` em um Xcode/toolchain compatível e compile o alvo de dispositivo ARMv7. Depois de obter um `.app` válido, as instruções e o script-base para gerar um pacote Debian/Cydia estão em [`packaging/README.md`](packaging/README.md) e [`scripts/package-cydia.sh`](scripts/package-cydia.sh). O script não compila o aplicativo e não cria um app de demonstração.

O Bundle ID do app e o identificador do pacote Cydia foram definidos como `com.darkerzinn.discordclassic`. A versão pública do app e do pacote é `1.4`; `CFBundleVersion` permanece `1.0` como número de build. Instalações antigas identificadas como `com.Trevir.Discord` não serão atualizadas por esse app e podem exigir nova instalação e login.

Não há build `.app`, pacote `.deb` ou source Cydia publicado. Antes de publicar, compile e teste em dispositivo ARMv7, gere e inspecione o pacote e valide os índices.

## Créditos e licença

Este trabalho preserva os créditos existentes e a licença MIT do projeto original, incluída em [`LICENSE`](LICENSE). O README upstream atribui a base do cliente ao Discord Classic de cellomonster. Código e recursos de terceiros continuam sujeitos aos avisos e licenças respectivos.
