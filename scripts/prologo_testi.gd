extends RefCounted
## Every line of the prologue (scripts/teatro_locanda.gd), in Italian and in English.
##
## To change a line, rewrite the text between the "quotes". Inside a line use « » or “ ” and
## apostrophes, never a plain ". The tale's lines are lists: a line written as ["text", true] is a voice
## from the tavern, heard over the tale (shown in the room's colour). Each line stays on screen for as
## long as it takes to read it, so a longer line simply lasts longer.

const IT := {
	# The tale, one entry per picture.
	"cavaliere": ["C'era una volta un cavaliere senza terra e senza nome.",
		"Voleva che il suo nome fosse ricordato per sempre.",
		["Se bevo ancora un boccale io invece non ricorderò nemmeno il mio di nome!", true]],
	"patto": ["Fuggendo da una battaglia, si rifugiò in un luogo abbandonato.",
		"Noi quel luogo, oggi, lo conosciamo come l'Osservatorio.",
		"Lì trovò qualcosa che non si aspettava, «Qualcosa o Qualcuno», un Custode, che gli offrì quattro Doni. Quattro Sigilli."],
	"doni": ["Eternità. Vita. Memoria. Dominio."],
	"incoronazione": ["Con questi Doni unì Valdombra. Si auto proclamò re.",
		["Un re con quattro regali magici. Che idiozia!", true]],
	"eterno": ["Il Dono dell'Eternità lo rese immortale. I suoi figli invecchiavano. Lui no."],
	"congiura": ["I figli capirono che non avrebbero mai regnato. Congiurarono per prendergli i Sigilli."],
	"richiesta": ["Il re tornò all'Osservatorio e chiese al Custode: impedisci che se ne impadroniscano, devono essere solo MIEI",
		"Il suo desiderio fu esaudito. Ma non come sperava lui."],
	"notte": ["Il Custode separò i Sigilli dal re. Per sette giorni il sole non sorse."],
	"casati": ["I figli sopravvissero. Da loro vengono le casate: Malaspina, De' Ferrai, Valdieri e Roccabruna."],
	"maledizione": ["E da allora sono in guerra, un cavaliere per casato fu maledetto e il suo legame di sangue gli impedisce di morire."],
	# The arrival: the narrator over the first three pictures.
	"intro_1": "Ogni storia di Valdombra comincia allo stesso modo... una notte di pioggia, e una locanda sul ciglio della strada.",
	"intro_2": "In notti come questa le strade sono vuote. Cammina ancora solo chi non ha nessun altro posto dove andare.",
	"intro_3": "E chi cammina... ha sempre una storia da vendere.",
	# The tavern.
	"boccale": "Ehi, vecchio! Una storia per un boccale",        # a drunk
	"accetta": "Non rifiuto mai da bere",                          # the wanderer
	"il_re": "E il re?",                                           # the innkeeper
	"nessuno": "Nessuno lo sa.",                                   # the wanderer
	"addio": "I Sigilli aspettano ancora qualcuno più meritevole.", # the wanderer, leaving
	# The end card.
	"steam": "Coming soon",
	# Valve's legal notice, required with the Steam logo (partner.steamgames.com/doc/marketing/branding).
	"steam_nota": "©2026 Valve Corporation. Steam e il logo Steam sono marchi e/o marchi registrati appartenenti a Valve Corporation negli Stati Uniti e/o in altri paesi.",
}

const EN := {
	"cavaliere": ["Once upon a time there was a knight with no land and no name.",
		"He wanted his name to be remembered forever.",
		["One more tankard and I won't even remember my own name!", true]],
	"patto": ["Fleeing a battle, he took shelter in an abandoned place.",
		"We know that place as the Observatory.",
		"There he found something he did not expect, “Something, or Someone”, a Keeper, who offered him four Gifts. Four Seals."],
	"doni": ["Eternity. Life. Memory. Dominion."],
	"incoronazione": ["With these Gifts he united Valdombra. He proclaimed himself king.",
		["A king with four magic presents. What nonsense!", true]],
	"eterno": ["The Gift of Eternity made him immortal. His children grew old. He did not."],
	"congiura": ["His children understood they would never reign. They plotted to take the Seals from him."],
	"richiesta": ["The king went back to the Observatory and asked the Keeper: never let them take the Seals, they must be MINE alone.",
		"His wish was granted. But not the way he hoped."],
	"notte": ["The Keeper parted the Seals from the king. For seven days the sun did not rise."],
	"casati": ["His children survived. From them came the great houses: Malaspina, De' Ferrai, Valdieri and Roccabruna."],
	"maledizione": ["And they have been at war ever since. One knight of each house was cursed: his bond of blood will not let him die."],
	"intro_1": "Every tale in Valdombra begins the same way... a night of rain, and a tavern at the edge of the road.",
	"intro_2": "On nights like this the roads are empty. Only those with nowhere else to go are still walking.",
	"intro_3": "And those who walk... always have a story to sell.",
	"boccale": "Hey, old man! A story for a tankard.",
	"accetta": "I never turn down a drink.",
	"il_re": "And the king?",
	"nessuno": "No one knows.",
	"addio": "The Seals are still waiting for someone more worthy.",
	"steam": "Coming soon",
	"steam_nota": "©2026 Valve Corporation. Steam and the Steam logo are trademarks and/or registered trademarks of Valve Corporation in the U.S. and/or other countries. All rights reserved.",
}
