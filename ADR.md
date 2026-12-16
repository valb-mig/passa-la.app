# ADR

## ADR-001: Next.js com CSS Modules, sem Tailwind

### Contexto

O briefing da landing previa Astro e Tailwind; a implementação foi pedida em Next.js. O design (v3) chega como tokens CSS e componentes que pintam a si mesmos, com animações próprias: keyframes, `color-mix`, SVG com `animateMotion`.

### Decisão

Next.js 16 com App Router e CSS Modules, que o framework já traz. Os tokens do design viram variáveis CSS em `src/app/tokens.css`, e cada componente de `src/ui/` tem o seu módulo usando só esses tokens. Nenhuma dependência além das do `create-next-app` sem Tailwind.

### Consequências

O CSS do design foi portado quase sem mudança. O Lightning CSS escopa nomes de animação dentro dos módulos, então a animação compartilhada `rise` mora em `src/app/globals.css` e os módulos a chamam pelo token `--rise`.

## ADR-002: Ícones do Lucide em vendor/

### Contexto

O design usa 19 ícones do Lucide em SVG. Usar `lucide-react` seria uma dependência nova.

### Decisão

Os SVGs ficam como vieram em `vendor/lucide/`, com a licença ISC original. `src/ui/icon.tsx` desenha cada um com `mask-image` na cor do texto, então o ícone segue `currentColor` como o SVG inline do design.

### Consequências

Só os ícones usados entram no projeto, sem dependência nova. Ícone novo: copiar o SVG do [Lucide](https://lucide.dev) pra `vendor/lucide/` e registrar em `icon.tsx`. Se o conjunto crescer, trocar por `lucide-react`.

## ADR-003: Monorepo com core, hooks, mobile e web

### Contexto

O site em Laravel com PostGIS sai, e a busca passa a existir no front em Next.js. As regras de transporte, o formato da rede e os casos de uso já existiam em TypeScript puro dentro do app Android.

### Decisão

Um repositório só, com workspace do pnpm: `core` (domain, cases, data, os adaptadores de Photon e OSRM, o gerador do GTFS), `hooks` (os hooks de React que não dependem de plataforma), `mobile` (Expo) e `web` (Next.js). Os pacotes expõem o código-fonte em TypeScript, sem build próprio: o Metro e o Next (`transpilePackages`) compilam.

### Consequências

Uma mudança no motor vale pro app e pro site no mesmo commit, e o CI testa os dois. O app e o site precisam usar a mesma versão do React, senão `hooks` carrega duas cópias. O código específico de cada plataforma (armazenamento, notificação, localização, mapa) fica em `mobile/src/infra` e `web/src/infra`.

## ADR-004: Busca do site rodando o motor no navegador

### Contexto

Sem servidor de banco, a busca do site precisa da rede inteira. O release `data` do GitHub não libera CORS, então o navegador não baixa o `net.bin.gz` direto de lá.

### Decisão

A rota `web/src/app/net/route.ts` busca o `net.bin.gz` do release com `use cache` e `cacheLife('weeks')`, e o Next a prerenderiza como arquivo estático no build. O navegador baixa `/net`, descomprime com `DecompressionStream` e monta o mesmo `Net` do app. Favoritas, lugares e avisos ficam no `localStorage`.

### Consequências

O site não precisa de servidor nem banco, e a rede se renova sozinha a cada semana onde o Next revalida rotas (na Vercel, por exemplo); num host só estático, precisa de um build novo. O primeiro acesso baixa 2,4 MB. Os avisos usam a API de Notification com timers, então só chegam com a aba aberta: sem servidor de push, a web não agenda notificação com a página fechada.

## ADR-005: Worker do MapLibre servido por rota estática

### Contexto

O `maplibre-gl` 6 em ESM cria o worker a partir de `maplibre-gl-worker.mjs`, relativo ao próprio módulo. O Turbopack empacota o módulo principal e não emite esse arquivo, então o mapa não carrega.

### Decisão

`web/src/app/maplibre/[file]/route.ts` lê `maplibre-gl-worker.mjs` e `maplibre-gl-shared.mjs` de `node_modules` com `use cache`, prerenderizados no build com `generateStaticParams`, e o mapa chama `setWorkerUrl('/maplibre/maplibre-gl-worker.mjs')`.

### Consequências

Sem script de cópia nem arquivo duplicado em `public/`: o worker sempre bate com a versão instalada do `maplibre-gl`.

## ADR-006: GTFS coletado por uma máquina no Brasil

### Contexto

O site do Grande Recife parou de aceitar conexão dos runners do GitHub: desde 30/11/2026 o job semanal e a esteira do APK terminam em `ConnectTimeoutError`, enquanto do Brasil o mesmo endereço responde na hora. O espelho do Mobility Database (`mdb-3704`) responde de qualquer lugar, mas em 16/12/2026 ainda estava no feed de 23/11, com o oficial já em 14/12.

### Decisão

Um timer do systemd (`deploy/`) confere o feed todo dia pelo ETag. Quando ele muda, sobe o `gtfs.zip` no release `data` e dispara o `data.yml`, que gera a rede a partir dessa cópia. O workflow não tem mais agenda própria. Um runner próprio foi descartado: num repositório público, um pull request de fora poderia rodar código na máquina.

### Consequências

A máquina só precisa de `curl`, `unzip` e `gh`; o gerador, os testes e a publicação continuam no Actions. Com ela desligada a rede não atualiza, e o timer confere assim que ela liga (`Persistent`). Se o site voltar a aceitar os runners, basta devolver a agenda ao `data.yml` e tirar o `--url`.
