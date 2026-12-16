<p align="center"><img src="mobile/assets/icon.png" width="96" alt="passa lá?"></p>

<h1 align="center">passa lá?</h1>

<p align="center">Quais ônibus passam perto de onde você vai, os horários previstos em cada parada e as linhas diretas entre dois lugares, na Região Metropolitana do Recife: num app Android que funciona sem internet e no site, direto no navegador.</p>

<p align="center"><a href="https://github.com/valb-mig/passa-la.app/actions/workflows/ci.yml"><img src="https://github.com/valb-mig/passa-la.app/actions/workflows/ci.yml/badge.svg" alt="CI"></a></p>

Sem servidor: a rede inteira (linhas, paradas, trajetos e as 90 mil viagens com horário) vai dentro do app e do
site, e toda conta roda no aparelho. No app, linhas, horários e favoritas funcionam sem internet.

## Instalar

Baixe o APK em [releases/latest](https://github.com/valb-mig/passa-la.app/releases/latest/download/passa-la.apk) ou leia o
QR code com o celular. O Android pode pedir pra permitir a instalação de fontes desconhecidas.

<img src="docs/apk.png" alt="QR code do APK" width="180">

O app atualiza as linhas sozinho: uma vez por dia ele confere o release `data` e baixa a rede nova quando ela
muda. Versões novas do próprio app saem como releases `v*` e precisam ser instaladas por cima.

Sem Android, ou no computador, a busca roda no site, em `/search`: linhas, trajetos, horários, De → Para,
favoritas e avisos com a aba aberta.

![Busca no navegador: De → Para com o trajeto, onde pegar e o caminho a pé](docs/images/search.png)

## Como funciona

1. O gerador (`core/tools/gtfs`) lê o [GTFS do Grande Recife](https://www.granderecife.pe.gov.br/gtfs/gtfs.zip):
   só ônibus com serviço ativo, o trajeto mais usado de cada sentido e tipo de dia, e todas as viagens agrupadas
   por sequência de paradas, com o horário em cada parada.
2. Tudo vira um arquivo binário compacto (`net.bin`, uns 8 MB, 2,4 MB comprimido) com as linhas e paradas num
   cabeçalho JSON e o resto em arrays (`core/src/data/codec.ts`). O app leva o arquivo cru, porque descomprimir em
   JavaScript no celular leva segundos; `dist/net.bin.gz` e `dist/net.json` são a versão comprimida que vai pro
   release `data`.
3. `core/src/data/net.ts` carrega o arquivo na memória e responde as consultas: paradas num raio, sentidos do
   dia, horários numa parada e linhas diretas. O app e o site usam o mesmo código.
4. As regras ficam em `core/src/domain` (sem React nem Expo) e os casos de uso em `core/src/cases`. Os hooks de
   React que não dependem de plataforma (linha, lugares, caminho a pé, favoritas) ficam em `hooks/`.

## Arquitetura

Uma máquina no Brasil confere o GTFS todo dia e, quando ele muda, sobe o zip no release `data`; o GitHub Actions gera
a rede a partir dele e publica no mesmo release. O app baixa dali; o site embute a rede no build e o navegador faz as
contas.

```mermaid
flowchart LR
  gtfs[GTFS<br/>Grande Recife] -->|HTTP, 1x por dia| pc[Coletor<br/>systemd, no Brasil]
  pc -->|gtfs.zip| rel[(Release data<br/>GitHub)]
  rel -->|gtfs.zip| gen[Gerador<br/>GitHub Actions]
  gen -->|net.bin.gz| rel
  rel -->|HTTP, 1x por dia| app[App Android<br/>Expo]
  rel -->|HTTP, no build| web[Site<br/>Next.js]
  web -->|net.bin.gz| nav[Navegador<br/>motor do core]
  app -->|HTTP| geo[Photon e OSRM<br/>OpenStreetMap]
  nav -->|HTTP| geo
  app -->|tiles| ofm[OpenFreeMap]
  nav -->|tiles| ofm
```

## Desenvolvimento

Precisa de Node 26 e pnpm.

```sh
pnpm install
pnpm data          # baixa o GTFS e gera mobile/assets/net.bin e dist/
pnpm check         # TypeScript e lint de todos os pacotes
pnpm test          # testes do core e do site
pnpm build         # build do site
pnpm --filter web dev      # site em http://localhost:3000
pnpm --filter mobile start # Metro
```

`pnpm data -- --zip arquivo.zip` usa um GTFS já baixado.

O mapa do app usa o MapLibre nativo, que não roda no Expo Go: o app precisa de um build de desenvolvimento.

```sh
cd mobile
npx expo prebuild --platform android
cd android && ./gradlew app:assembleDebug -PreactNativeArchitectures=arm64-v8a
adb install -r app/build/outputs/apk/debug/app-debug.apk
npx expo start --dev-client --localhost   # com o celular no cabo: adb reverse tcp:8081 tcp:8081
```

Em máquina com pouca memória, limite o Gradle com `--max-workers=3`, `-Dorg.gradle.jvmargs=-Xmx3g` e
`-Pkotlin.compiler.execution.strategy=in-process`, e rode o build com `taskset -c 0-3`: a parte em C++ usa o
ninja, que dispara um compilador por núcleo (mais dois) e sem esse limite pode esgotar a memória.

## Publicação

| Action | Quando | O que faz |
| --- | --- | --- |
| `ci.yml` | cada push na main e pull request | TypeScript e lint, testes e build do site |
| `data.yml` | o coletor sobe um GTFS novo (ou na mão) | gera a rede do `gtfs.zip` do release `data` e, se mudou, publica `net.bin.gz` e `net.json` ali |
| `release.yml` | tag `v*` | gera a rede, compila o APK assinado (arm64 e armv7) e publica o release |

O site do Grande Recife não aceita conexão dos runners do GitHub, então quem baixa o GTFS é um timer do systemd numa
máquina no Brasil, com o `gh` autenticado:

```sh
deploy/install.sh                                # instala e liga o timer, todo dia às 13:00
systemctl --user start passa-la-feed.service     # confere agora
journalctl --user -u passa-la-feed               # o que ele fez
```

A chave de assinatura fica nos secrets do repositório (`ANDROID_KEYSTORE`, `ANDROID_KEYSTORE_PASSWORD`,
`ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`). Sem ela não dá pra publicar uma atualização que instale por cima
da versão anterior, então guarde uma cópia fora do GitHub.

## Estrutura

```
core/          @passa-la/core: domain, cases, data, Photon e OSRM, gerador do GTFS e testes
hooks/         @passa-la/hooks: hooks de React que o app e o site dividem
mobile/        app Android (Expo): telas, ui e infra do aparelho
web/           site (Next.js): landing e busca no navegador
deploy/        coletor do GTFS: script, timer do systemd e instalador
```

As decisões de arquitetura estão no [ADR](ADR.md).

## Créditos

Linhas: Grande Recife Consórcio de Transporte.

## License

[MIT](LICENSE). Os ícones em `web/vendor/lucide/` são do [Lucide](https://lucide.dev), ISC.
