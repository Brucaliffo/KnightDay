# Avamposti, mercanti, armi e cavallo

Stato: **fatto**, con la sua grafica (piazze, botteghe, mercanti, cavallo). Codice: `scripts/world_sim.gd`
(`GOODS`, avamposti, dadi, voci), `scripts/village.gd` (piazze e botteghe). Armi, scudi e zaino sono in
[zaino-e-armi.md](zaino-e-armi.md). I numeri sono una prima proposta da provare giocando.

Scelte da confermare giocando:
- **I ferri da ghiaccio sono del cavallo**: servono un cavallo per comprarli, e un cavallo abbandonato li porta con sé.
- **Pozione di cura**: si consuma quando inizi a bere; se ti colpiscono in quel mezzo secondo è sprecata.
- **Voci**: se il Sigillo che l'oste sceglie è già addosso a un cavaliere, te lo dice (senza dire chi).
- **Bottino delle tane**: oltre alle pozioni di cura, a volte una di forza o di vigore (più spesso nelle tane alte).

## Avamposti

- **8 avamposti**, 2 per zona. Sono zone sicure.
- A inizio partita, insieme a mostri, tesori e sfondi, il server decide per ogni avamposto:
  - **quali mercanti**: 2 diversi su 4, a caso;
  - **cosa vendono**: merce limitata, che finisce;
  - **i prezzi**: tra -20% e +20% rispetto al prezzo base.
- **Ogni castello ha sempre tutti e quattro i mercanti**, con prezzi base e merce che non finisce.
- **Come si usano**: davanti all'avamposto o al castello premi **E** ed entri nella sua piazza, vista dall'alto:
  cammini fino alla porta di una bottega (forgia, stalla, erborista, taverna; quelle che mancano sono sbarrate)
  e con E entri. Dentro, come nei giochi anni 80, il mercante dietro il banco con la merce esposta e un fumetto.
- **Sulla mappa**: sotto il nome dell'avamposto ci sono i simboli dei suoi mercanti (incudine, ferro di cavallo, mortaio, boccale). Si vede da lontano cosa c'è, ma non la merce.
- **Anche gli altri vedono**: comprare non è nascosto agli altri. Chi ti vede a cavallo sa che ce l'hai, e l'arma e l'armatura si vedono addosso nel duello.

## Mercanti

### Armaiolo (incudine)

- **Armi e scudi**: spada, ascia, mazza, spadone, scudo di legno e di ferro; numeri e prezzi in
  [zaino-e-armi.md](zaino-e-armi.md). Si parte con spada e scudo di legno.
- **Armature**: tre gradi, solo numeri (il disegno del cavaliere non cambia):

  | Armatura | Vita in più | Prezzo |
  |---|---|---|
  | Cuoio | +15 | 60 |
  | Maglia | +30 | 130 |
  | Piastre | +45 | 220 |

- **Cosa si porta**: un'arma, uno scudo e un'armatura indossati; quello che si compra va nello zaino.
- **Quello che indossi non si ruba**: chi ti batte prende dallo zaino (anche armi e armature che ci tieni).
- **Si vende** anche: nei villaggi e nei castelli, trascinando una cosa dallo zaino sul banco, a metà prezzo.

### Maniscalco (ferro di cavallo)

- **Cavallo**: costa 120 e fa andare più veloci sulla mappa (velocità ×1,8).
- **Ferri da ghiaccio**: costano 30 e annullano il rallentamento dei Sigilli che porti.
- **Si combatte a piedi**: entrando in una tana o in un duello si scende da cavallo.
- **Quando muori, il cavallo resta lì**: compare sulla mappa un cavallo sellato senza cavaliere nel punto della sconfitta.
  - **Chiunque ci arrivi** e prema E se lo prende, anche chi ti ha appena battuto, finita la scelta del bottino.
  - **Tu puoi tornare a riprendertelo**, se nessuno è arrivato prima.
  - **Chi ha già un cavallo** non può prenderne un secondo.
  - Il cavallo abbandonato resta lì finché qualcuno non lo prende.

### Pozionista (mortaio)

| Pozione | Effetto | Prezzo |
|---|---|---|
| Cura | +40 vita | 25 |
| Forza | +25% danni nel prossimo combattimento | 45 |
| Vigore | stamina che si ricarica il doppio più in fretta nel prossimo combattimento | 40 |

- **Tutte le pozioni** (cura +40 vita, forza, vigore) si bevono sulla mappa e valgono per il combattimento
  successivo. In combattimento non si beve.
- **Cosa conta come "pozioni" nella refurtiva**: tutte e tre, a 25 punti l'una.

### Taverna (boccale)

- **Dadi contro l'oste** (il Giudizio del Custode, `dice_throw` in `world_sim.gd`):
  - punti 10, 25 o 50 monete;
  - tre dadi a testa con le facce Eternità, Vita, Memoria, Dominio, Custode e Morte; dopo il primo tiro
    ognuno tiene i dadi che vuole e ritira gli altri una volta;
  - chi vince riceve il doppio della posta, il pareggio la restituisce; si gioca quante mani si vuole.
- **Voci**: da 3 a 7 monete per un indizio su un Sigillo, scelto tra quelli che non hai ancora.
  - Gli indizi si fanno sempre più precisi: prima *in quale metà della zona* si trova la tana, poi *di che livello è*, infine *la tana esatta*, segnata sulla tua minimappa.
  - Una voce per taverna a testa.
