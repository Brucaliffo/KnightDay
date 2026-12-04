# Zaino, armi e scudi

Stato: fatto (prima versione). Codice: `scripts/pack.gd` (griglia), `scripts/world_sim.gd`
(regole, negozi, bottino), `scripts/loot_screen.gd` (schermata), `scripts/gear_icons.gd` (icone).

## Lo zaino

La schermata (tasto **I** / Tab / Back sulla mappa, e dopo ogni combattimento vinto) è divisa così:

1. **Indossi**: armatura, arma, scudo.
2. **Sigilli**: i quattro posti, uno per zona.
3. **Scrigno, cavallo, oro**: hanno un posto loro e non entrano mai nello zaino.
4. **Zaino**: una griglia 4×4 (16 posti). Ogni cosa occupa la sua forma:

| Cosa | Forma |
|---|---|
| Armatura (cuoio, maglia, piastre) | 2×2 |
| Scudo (legno, ferro) | 2×2 |
| Spada, ascia, mazza | 1×3 |
| Spadone | 1×4 |
| Pozione (cura, forza, vigore) | 1×1 |

Se non c'è un buco della forma giusta, la cosa non entra (comprarla o prenderla dal bottino viene
rifiutato). Sulla mappa le cose si spostano trascinandole; trascinare o cliccare un'arma,
un'armatura o uno scudo lo indossa (quello di prima torna nello zaino), cliccare una pozione la beve
(cura, forza o vigore): vale per il combattimento successivo.

Un cavaliere nuovo ha spada, scudo di legno e una pozione di cura nello zaino.

## Armi e scudi

| Arma | Danni | Fatica per colpo | Lentezza | Portata | Sfonda parate |
|---|---|---|---|---|---|
| Spada | ×1 | ×1 | ×1 | +0 | ×1 |
| Ascia | ×1,25 | ×1,2 | ×1,06 | +0 | ×1,1 |
| Mazza | ×1,1 | ×1,1 | ×1,05 | −5 | ×1,7 |
| Spadone (due mani, niente scudo) | ×1,35 | ×1,25 | ×1,2 | +25 | ×1,3 |
| A mani nude | ×0,5 | ×0,8 | ×0,9 | −20 | ×0,5 |

| Scudo | Stamina persa parando | Parata perfetta |
|---|---|---|
| Legno | ×1 | normale |
| Ferro | ×0,6 | +0,04 s di margine |
| Nessuno | ×1,5 | normale |

Prezzi all'armaiolo: spada 50, ascia 110, mazza 90, spadone 170, scudo di legno 40, scudo di
ferro 120. Le tane a volte lasciano un pezzo (più spesso quelle di livello alto).

In arena il cavaliere ha il disegno della sua arma (`scripts/sprite_knight_view.gd`): spada, ascia e mazza
con lo scudo, lo spadone a due mani senza scudo, ognuna con la sua esecuzione finale.

## Bottino

Chi vince un duello prende dallo **zaino** del vinto (più oro, scrigno e Sigilli), non quello che
il vinto ha addosso. Punti: Sigillo 100, scrigno 50, armatura 50, arma 40, scudo 40, pozione 25,
moneta 1. Ogni pezzo va nel posto dello zaino dove lo trascini (o nel primo libero se lo clicchi).

Nei villaggi e nei castelli lo zaino si apre accanto al banco: una cosa trascinata sul banco (o
scelta con L1 sul pad) si vende a metà prezzo (`WorldSim.sell`).

## Da decidere

- Gettare via le cose dallo zaino (oggi si possono spostare, indossare o vendere).
- Il cavaliere in arena con l'arma che porta davvero (servono le animazioni).
