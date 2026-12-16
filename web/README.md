<p align="center"><img src="src/ui/assets/icon.png" width="96" alt="passa lá?"></p>

<h1 align="center">passa lá? · site</h1>

<p align="center">O site do <a href="../README.md">passa lá?</a>: a landing que leva quem pega ônibus a baixar o APK e a busca no navegador, pra quem não quer instalar o app ou está no computador.</p>

## O que tem

![Topo da landing](../docs/images/hero.png)

![Busca no navegador: De → Para com o trajeto, onde pegar e o caminho a pé](../docs/images/search.png)

- Hero com o balão "Será que o ___ passa lá?" girando entre linhas reais, o celular com a prévia do app e uma estradinha com ônibus indo e voltando entre abrigos.
- Um dia com o passa lá?: linha do tempo de 06:40 a 23:40, cada hora com uma mini tela do app (rotina, caminho a pé, próximos ônibus, busca de lugar, De → Para, sem internet).
- Por que existe, onde funciona (mapa feito com as paradas reais e pedido de cidade pelo Instagram), como instalar e dúvidas.
- Com `prefers-reduced-motion`, nada se mexe. Sem JavaScript, todo o conteúdo aparece.
- Busca em `/search`: lugar, linha e De → Para, com o trajeto no mapa, onde pegar, próximos ônibus, horários do dia, caminho a pé, favoritas, lugares salvos e avisos com a aba aberta. Roda o motor do `@passa-la/core` no navegador, com a rede que o build embute em `/net`.

## Desenvolvimento

Da raiz do repositório, com Node 26 e pnpm:

```sh
pnpm install
pnpm --filter web dev
```

| Tarefa | O que faz |
| --- | --- |
| `pnpm --filter web dev` | servidor local em `http://localhost:3000` |
| `pnpm --filter web check` | tipos e lint |
| `pnpm --filter web test` | testes de `src/core` com o runner do Node |
| `pnpm --filter web build` | build de produção, com a rede do release `data` embutida |

- `src/core/`: os fatos da landing (links, linhas de exemplo, cidades) e as regras sem React, como a mensagem do pedido de cidade.
- `src/infra/`: o que é do navegador: a rede (`net.ts`, `release.ts`), `localStorage`, notificação e localização.
- `src/ui/`: uma seção da landing por arquivo (`hero.tsx`, `day.tsx`, `where.tsx`...), com as partes na pasta de mesmo nome; `find.tsx` e `find/` são a busca. Os componentes base (`button`, `icon`, `bus`, `section`, `reveal`) ficam na raiz, cada um com o seu CSS Module e só os tokens de `src/app/tokens.css`.
- `vendor/lucide/`: os ícones. As decisões de stack estão no [ADR](../ADR.md).

## License

[MIT](../LICENSE). Os ícones em `vendor/lucide/` são do [Lucide](https://lucide.dev), ISC.
