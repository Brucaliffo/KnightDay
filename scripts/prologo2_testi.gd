extends RefCounted
## The subtitles of the second prologue (scripts/teatro_prologo2.gd, docs/prologo_storyboard.md), in
## Italian and in English. The voices are always English (assets/audio/prologo2/voci/en/<id>.ogg);
## these are the words on screen, in the player's language. Each key is the voice file's name.
##
## To change a line, rewrite the text between the "quotes". Inside a line use « » or “ ” and
## apostrophes, never a plain ".

const IT := {
	"oste_storia": "Allora, vecchio... che storia ci racconti stasera?",
	"viandante_storia": "Stasera... quella dei quattro cavalieri che non sanno morire.",
	"ubriaco_sangue": "Che sia di quelle col sangue!",
	"oste_vino": "Se è buona, il vino lo offre la casa.",
	"r1_casati": "Da secoli quattro casati si contendono Valdombra. Malaspina... De' Ferrai... Valdieri... Roccabruna.",
	"r2_duello": "Ogni casato ha il suo cavaliere. Si cercano, si scontrano, si uccidono.",
	"r3_maledizione": "Ma nessuno di loro riesce a morire davvero. Cadono... e si rialzano.",
	"ubriaco_rialzo": "Beati loro! Io se cado non mi rialzo fino a domattina!",
	"r4_sigilli": "Cercano quattro Sigilli, nascosti dai tempi di re Aldobrando... nelle tane, dove le bestie fanno la guardia.",
	"r5_osservatorio": "Chi li riunirà lassù, all'Osservatorio, sceglierà che cosa diventerà Valdombra. Nessuno ci è mai riuscito.",
	"r6_presagi": "Ma i presagi sono arrivati... Valdombra sta per cambiare.",
	"oste_vacca": "Presagi... Ieri la mia vacca ha fatto il latte acido. Sarà un presagio pure quello.",
	"oste_cambiato": "Vecchio! Cos'è cambiato?",
	"viandante_luce": "Stanotte... la luce dell'Osservatorio si è riaccesa.",
	"salta": "Tieni premuto Esc per saltare",
}

const EN := {
	"oste_storia": "So, old man... what story will you tell us tonight?",
	"viandante_storia": "Tonight... the one about the four knights who cannot die.",
	"ubriaco_sangue": "Make it a bloody one!",
	"oste_vino": "If it's a good one, the wine's on the house.",
	"r1_casati": "For centuries four houses have fought over Valdombra. Malaspina... De' Ferrai... Valdieri... Roccabruna.",
	"r2_duello": "Each house has its knight. They hunt each other, they clash, they kill.",
	"r3_maledizione": "But none of them can truly die. They fall... and they rise again.",
	"ubriaco_rialzo": "Lucky them! When I fall I don't get up till morning!",
	"r4_sigilli": "They seek four Seals, hidden since the days of King Aldobrando... in the lairs, where the beasts keep watch.",
	"r5_osservatorio": "Whoever brings them up to the Observatory will choose what Valdombra becomes. No one ever has.",
	"r6_presagi": "But the omens have come... Valdombra is about to change.",
	"oste_vacca": "Omens... Yesterday my cow gave sour milk. Must be an omen too.",
	"oste_cambiato": "Old man! What has changed?",
	"viandante_luce": "Tonight... the light of the Observatory burns again.",
	"salta": "Hold Esc to skip",
}
