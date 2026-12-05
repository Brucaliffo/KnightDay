extends RefCounted
## The Custode's lines over the seven paintings (scripts/teatro_finale.gd).
##
## The voice is always English (EN is the script recorded with ElevenLabs:
## assets/audio/finale/voce/0..7.ogg); the subtitles are in the player's language.
## Write each IT line as a faithful rendering of its EN line. Inside a line use « » or “ ” and
## apostrophes, never a plain ".

## The eye opens in the dome (before the paintings): the Custode's first words. Recorded as voce/0.ogg.
const INTRO_EN := "Another one stands where he once stood. Look, and remember what he was."
const INTRO_IT := "Un altro sta dove stette lui. Guarda, e ricorda chi era."

const EN := [
	"Before there were kings, there was a knight. No land, no name. Only hunger.",
	"He came to this hall. I offered him four Gifts. He took them all.",
	"With them he bent four lords to his will, and Valdombra became one.",
	"His children grew old. He did not.",
	"Those who will never inherit learn to take.",
	"He came back to me, begging me to stop his treacherous offspring from seizing HIS Seals.",
	"I granted it. I took them from him. For seven days, the sun did not rise.",
]

const IT := [
	"Prima che esistessero i re, c'era un cavaliere. Senza terra, senza nome. Solo fame.",
	"Venne in questa sala. Gli offrii quattro Doni. Li prese tutti.",
	"Con essi piegò quattro signori al suo volere, e Valdombra fu una.",
	"I suoi figli invecchiarono. Lui no.",
	"Chi non erediterà mai, impara a prendere.",
	"Tornò da me, chiedendomi di impedire alla sua prole traditrice di impossessarsi dei SUOI Sigilli.",
	"Lo esaudii. Glieli tolsi. Per sette giorni il sole non sorse.",
]

# --- At the altar (lore section 12): recorded as voce/s2_*.ogg, s3_*.ogg, s5_*.ogg ---------------

## Scene 2: the Custode makes himself known, over the lit Seals.
const S2_EN := [
	"You have arrived.",
	"How curious.",
	"They wounded you. They killed you. And yet, you came back.",
	"You crossed lands that no longer obey the laws of life. You fought creatures that should never have existed.",
	"And all of this... for four small objects.",
	"Tell me, mortal. What is it you truly seek?",
]
const S2_IT := [
	"Sei arrivato.",
	"È curioso.",
	"Ti hanno ferito. Ti hanno ucciso. Eppure sei tornato.",
	"Hai attraversato terre che non riconoscono più le leggi della vita. Hai combattuto creature che non avrebbero dovuto esistere.",
	"E tutto questo... per quattro piccoli oggetti.",
	"Dimmi, mortale. Che cosa cerchi davvero?",
]

## Scene 3: the question. (Two lines of the lore are left out: the paintings already told them.)
const S3_EN := [
	"Another man once held them all.",
	"He believed everything belonged to him. His kingdom. His blood. Even time.",
	"He was not satisfied.",
	"Even now... I do not understand why.",
	"Perhaps you can show me.",
	"You have known death. You have craved power. You have seen what these Gifts have done to your world.",
	"Now, you may choose.",
	"What is worth more than everything else?",
]
const S3_IT := [
	"Un altro uomo li possedette tutti.",
	"Credeva che ogni cosa gli appartenesse. Il suo regno. Il suo sangue. Perfino il tempo.",
	"Non fu soddisfatto.",
	"Ancora oggi... non comprendo perché.",
	"Forse tu puoi mostrarmelo.",
	"Hai conosciuto la morte. Hai desiderato il potere. Hai visto ciò che questi Doni hanno fatto al tuo mondo.",
	"Ora puoi scegliere.",
	"Che cosa vale più di tutto il resto?",
]

## Said before the choice instead of telling the king's story a third time (voce/scelta_1, scelta_2):
## the knight may take one Seal only, and what he takes, all Valdombra becomes.
const CHOICE_EN := ["Only one of them may be yours.", "And what you choose, all of Valdombra will become."]
const CHOICE_IT := ["Solo uno di essi potrà essere tuo.", "E ciò che sceglierai, tutta Valdombra lo diventerà."]

## Scene 5: after every ending.
const S5_EN := ["Interesting.", "And yet... you could have chosen differently."]
const S5_IT := ["Interessante.", "Eppure... avresti potuto scegliere diversamente."]

## The choice: what the player reads under each Seal.
const HOLD_EN := "Hold to choose"
const HOLD_IT := "Tieni premuto per scegliere"
## Watching the winner choose (multiplayer).
const WATCH_EN := "%s is choosing"
const WATCH_IT := "%s sta scegliendo"

# --- The four endings (lore section 12, 12-bis): voce/<key>/risposta_*.ogg, fine_*.ogg -------------
## Per Seal, in the order they lie on the altar: its Gift, its ending, the Custode's answer to the
## choice, and one line for each of the ending's four pictures.
const ENDINGS := {
	"eternita": {
		"gift_en": "Eternity", "gift_it": "Eternità",
		"name_en": "The Kingdom of Rot", "name_it": "Il Regno della Marcescenza",
		"answer_en": ["Endings frighten you.", "And yet, without an end... how can there ever be a new beginning?", "I want to see."],
		"answer_it": ["La fine ti spaventa.", "Eppure, senza una fine... come può esistere un nuovo inizio?", "Voglio vedere."],
		"end_en": ["Nothing ends now. Not the rot. Not the hunger.", "They no longer fear death. They no longer remember what it was.",
			"You sit where he sat. You will sit there forever.", "How strange. It looks like the night he lost everything."],
		"end_it": ["Ora nulla finisce. Né il marciume. Né la fame.", "Non temono più la morte. Non ricordano più cosa fosse.",
			"Siedi dove sedette lui. Vi siederai per sempre.", "Che strano. Somiglia alla notte in cui lui perse tutto."],
	},
	"vita": {
		"gift_en": "Life", "gift_it": "Vita",
		"name_en": "The New Dawn", "name_it": "La Nuova Aurora",
		"answer_en": ["You could live forever.", "And you choose a world where everything must die.", "Why?"],
		"answer_it": ["Potresti vivere per sempre.", "E scegli un mondo in cui ogni cosa deve morire.", "Perché?"],
		"end_en": ["The sun has remembered its way.", "Those who could not die are resting at last.",
			"Everything grows. Everything withers. Everything begins again.", "And you... you will grow old."],
		"end_it": ["Il sole ha ricordato la sua strada.", "Chi non poteva morire, finalmente riposa.",
			"Ogni cosa cresce. Ogni cosa appassisce. Ogni cosa ricomincia.", "E tu... invecchierai."],
	},
	"memoria": {
		"gift_en": "Memory", "gift_it": "Memoria",
		"name_en": "The Still Kingdom", "name_it": "Il Regno Immobile",
		"answer_en": ["You do not want to lose anything.", "Not even what ought to be forgotten.", "Is this what you call remembering?"],
		"answer_it": ["Non vuoi perdere nulla.", "Nemmeno ciò che dovrebbe essere dimenticato.", "È questo che chiamate ricordare?"],
		"end_en": ["Every stone remembers where it stood.", "Every voice, every name, every wound. Kept.",
			"You keep them now. As I kept the Gifts.", "Nothing is lost. Nothing moves."],
		"end_it": ["Ogni pietra ricorda dove stava.", "Ogni voce, ogni nome, ogni ferita. Custoditi.",
			"Ora li custodisci tu. Come io custodivo i Doni.", "Nulla va perduto. Nulla si muove."],
	},
	"dominio": {
		"gift_en": "Dominion", "gift_it": "Dominio",
		"name_en": "The Throne of Iron and Stone", "name_it": "Il Trono di Ferro e Pietra",
		"answer_en": ["You want everything to obey.", "But if no one can choose other than you...", "how will you know they follow you by their own will?"],
		"answer_it": ["Vuoi che ogni cosa obbedisca.", "Ma se nessuno può scegliere diversamente da te...", "Come saprai che ti seguono per volontà?"],
		"end_en": ["The mountains bend toward you.", "They kneel. All of them. In the same moment.",
			"No one will ever take them from you.", "It is very quiet in your kingdom."],
		"end_it": ["Le montagne si piegano verso di te.", "Si inginocchiano. Tutti. Nello stesso istante.",
			"Nessuno te li toglierà mai.", "È molto silenzioso, il tuo regno."],
	},
}
