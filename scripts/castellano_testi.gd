extends RefCounted
## What the Castellano says (scripts/village.gd, his alley; scripts/lezione.gd, the lesson in the arena).
## BOZZA: lines drafted to make the tutorial work, to be rewritten by the author; English in
## assets/lingue/en.json. Each line is said aloud, in English only: assets/audio/castellano/en/<id>.ogg
## (ElevenLabs takes, tools/voci_prologo.py). A line without its file is only read.

const Controls = preload("res://scripts/controls.gd")

const LINES := {
	# In his alley (village.gd)
	"offerta": "Mio signore. Il sangue vi tiene in piedi, ma non vi insegna a reggere la spada. Concedetemi qualche istante per mostrarvi alcuni colpi che potrebbe aiutarvi nella vostra impresa.",
	"menu": "Bentrovato, mio signore, come posso servirvi?",
	"rifiuto": "Come volete. Il vicolo dietro l'arco resta aperto, e io non vado da nessuna parte.",
	"dopo_prova": "Allora? Il ferro vi obbedisce? Vi sentite pronto a concludere l'impresa e riportare la pace a Valdombra?",
	# The lesson in the arena (lezione.gd), one step each
	"inizio": "Questo è il cavaliere bianco. Non sanguina e non serba rancore. Colpitelo.",
	"combo": "Un colpo solo lo para chiunque. Non fermate la lama: colpite ancora prima che il colpo precedente finisca, fino a tre di fila. Non lasciatelo respirare.",
	"affondo": "Un passo avanti e la lama tesa: l'affondo arriva dove il braccio non arriva. Ma se manca, restate scoperto.",
	"caricato": "Trattenete il colpo e lasciate salire il peso. Nessuno scudo lo regge: lo spezza e lascia chi para stordito. Solo una schivata di gambe lo evita.",
	"spallata": "Ora si chiude dietro lo scudo. Uno scudo si apre con la spalla, non con la spada.",
	"parata": "Adesso tocca a lui. Alzate lo scudo e tenetelo sollevato.",
	"perfetta": "Non troppo presto. Alzatelo quando la lama è già su di voi: la respingerete, e lui resterà scoperto.",
	"fiato": "Ogni colpo vi costa fiato, ogni colpo parato ancora di più. Il vostro braccio non regge per sempre il peso dello scudo: tenuto su troppo a lungo, alla fine cede, rendendovi vulnerabile.",
	"schivata": "Certi colpi non si parano. Si lasciano passare. Rotolate via.",
	"spalle": "Gli faccio voltare le spalle. Nessuno ha occhi dietro la testa: lì la spada morde di più. E vale anche per voi: quando arretrate, fatelo senza mostrargli la schiena.",
	"fine": "Basta così. Rientriamo: c'è altro che dovete sapere prima di partire.",
	"bene_1": "Bene.",
	"bene_2": "Così.",
	"bene_3": "Giusto.",
	"prova": "Stavolta il cavaliere bianco non vi concederà nulla. Ma qui, il vostro bottino è al sicuro. Non perderete nulla.",
	# Back in the alley after the lesson (village.gd), one page each
	"pozioni": "Gli intrugli del pozionista si bevono dallo zaino, prima di battersi. Durano uno scontro, non di più. E con la spada in mano non si beve.",
	"bottino": "Chi vince fruga nelle sacche di chi cade, e prende quanto riesce a portare. Con uno scrigno, di più.",
	"vendere": "Ciò che non portate in battaglia, vendetelo: c'è sempre un mercante pronto a comprarlo. A prezzi da usuraio, s'intende.",
	"cavallo": "Un buon cavallo dimezza la strada. Ferratelo, e nemmeno il peso dei Sigilli lo rallenterà.",
	"stanza": "Pagate una stanza in taverna. Quando il sangue vi riporterà indietro, vi sveglierete lì e non tra queste mura.",
	"sigilli": "I quattro Sigilli dormono nelle tane, nel buio, protetti dalle bestie più pericolose. La profezia dice che vanno riportati all'Osservatorio: solo così la maledizione che grava su Valdombra si spezzerà.",
	"oste": "Si dice che alcuni osti sappiano dove si trovano. Le loro voci costano, ma valgono il prezzo. E se avete monete da rischiare, ai loro tavoli si gioca a dadi: lo chiamano il Giudizio del Custode.",
	"armi": "Quando trovate un'arma nuova, portatela qui. Meglio che la conosca il cavaliere bianco, prima del nemico.",
}

## What to press, written under a lesson step's line in the arena (hud.gd), with the keys or the pad's
## buttons filled in (Controls.prompt). PAD_HINTS: where the pad does it another way.
const HINTS := {
	"inizio": "{attack}: colpisci",
	"combo": "{attack} di nuovo mentre il colpo finisce",
	"affondo": "avanti + {attack}",
	"caricato": "tieni premuto {attack}, poi lascia",
	"spallata": "tieni {block} e premi {attack}",
	"parata": "tieni premuto {block}",
	"perfetta": "{block} un attimo prima del suo colpo",
	"fiato": "il fiato è la barra ocra sotto la vita",
	"schivata": "{dodge} + una direzione: rotoli da quella parte, anche in su o in giù",
	"spalle": "giragli intorno e colpiscilo alle spalle · {retreat} + {sides}: arretri senza voltarti",
}
const PAD_HINTS := {
	"affondo": "{thrust}: affondo",
	"spallata": "{bash}: spallata (o tieni {block} e premi {attack})",
}


## The hint of a step for what the player plays with now ("" if the step has none).
static func hint(id: String) -> String:
	var t: String = PAD_HINTS.get(id, HINTS.get(id, "")) if Controls.pad else HINTS.get(id, "")
	return Controls.prompt(TranslationServer.translate(t)) if not t.is_empty() else ""

## The pages he says after the lesson, in order.
const AFTER_LESSON := ["sigilli", "oste", "pozioni", "bottino", "vendere", "cavallo", "stanza", "armi"]

## He speaks English only, whatever the language: the Italian is in the subtitles.
const VOICE := "res://assets/audio/castellano/en/%s.ogg"
