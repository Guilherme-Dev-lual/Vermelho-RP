# CONCEITO DO JOGO — Vermelho RP

Este é o conceito **fixo** do projeto. Todos os agentes seguem isto. Não invente outro jogo.

## Pitch

**Vermelho RP** é um jogo de roleplay de cidade brasileira no Roblox. O jogador vive uma vida
normal na cidade — trabalha, compra, dirige — e pode escolher o outro lado: entrar para a
polícia ou para a facção. O conflito entre os dois lados é o motor do jogo.

Uma frase: *"Cidade vermelha, duas escolhas: farda ou máscara."*

## Combinação de gêneros (decidida)

1. **Cidade / vida real** (base) — mapa, casa, carro, emprego, dinheiro.
2. **Facção: polícia x ladrão** (o diferencial) — patente, abordagem, assalto, perseguição.

Nada de escola, nada de fantasia, nada de hospital como sistema principal no MVP.

## Loop central (MVP)

1. Entra na cidade e escolhe um lado no spawn: **Civil**, **Polícia** ou **Facção**.
2. Trabalha (emprego simples de 60 segundos) para ganhar dinheiro.
3. Gasta em carro, roupa ou item na loja.
4. Assalto (facção) ou abordagem (polícia) gera dinheiro e reputação.
5. Reputação sobe a patente, que desbloqueia carro melhor e arma melhor. Volta amanhã para subir.

## Escopo do MVP — o que ENTRA

- Mapa de 1.200 x 1.200 studs: uma avenida principal, 6 quadras, comércio, área residencial,
  delegacia, galpão da facção, posto de gasolina.
- Spawn com escolha de lado em 3 botões.
- Dinheiro e reputação salvos no `DataStore` (com `ProfileStore`-like simples, mas próprio).
- 3 empregos: entregador, mecânico, caixa de loja. Cada um: ir ao ponto, esperar, receber.
- Loja de veículos: 3 carros (popular, esportivo, van) com preço e stat de velocidade.
- Veículo com assento, spawn e desspawn ao sair, bens salvos.
- Sistema de assalto: roubar 3 pontos do mapa, levar dinheiro ao galpão.
- Sistema de polícia: algemar jogador procurado, levar à delegacia, receber bônus.
- Procurado (wanted): estrelas 1 a 5, sobe ao cometer crime, cai com o tempo.
- Chat de comando: `/emprego`, `/carro`, `/ajuda`.
- Leaderboard na tela: dinheiro, reputação, estrelas.

## Escopo do MVP — o que NÃO entra

- Casa própria com construção, móveis, família.
- Armas de fogo com combate complexo (só uma pistola da polícia e um bastão, dano baixo).
- Sistema de celular, amigos, casamento, empregos avançados.
- Anti-cheat elaborado (só validação básica no servidor).

## Regras de arquitetura

- Toda a lógica de dinheiro, reputação, posse de veículo e procurado vive no **servidor**.
- Cliente só pede e desenha. Cliente nunca diz "me dá 500 reais".
- `Remotes.lua` em `src/shared/` cria todos os RemoteEvents/RemoteFunctions com nome fixo.
- `GameConfig.lua` em `src/shared/` guarda TODOS os números (preços, salários, tempo de
  procurado por estrela, velocidade de carro). Nenhum número solto no meio do código.
- `DataStore` com `pcall`, retry, e sessão por jogador. Se falhar, o jogador entra com dado
  padrão e o servidor avisa no log — nunca travar a entrada.

## Paleta e identidade

- Vermelho `#C81E1E` (identidade), cinza asfalto `#3A3A3A`, branco sujo `#EDEDED`,
  verde neon só em sinalização (`#26D07C`).
- UI simples: canto inferior esquerdo o dinheiro, canto superior direito as estrelas.
  Fonte `Gotham`, cantos arredondados 8px, fundo `#111` com 85% de opacidade.
