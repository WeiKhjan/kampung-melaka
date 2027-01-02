extends RefCounted
## What a phone reads before the game itself, in one piece (boot.gd, Later.BEFORE): the drawing, the movements, the texts and the sounds that
## do not name a script of the game. It reads on the thread that draws, so the picture stands still for as long as a piece is; without
## this the longest was nearly three quarters of it all. Nothing in here is ever called.
## Something big and new that the game needs, and that stands on its own feet? Then it may go on this list. Never one that names the game
## (Game, Agents, UI, Festival ...): all of that would be read right here. tools/test_start.gd looks at how long the pieces are.

static func all() -> Array:
	return [
		SaysLife, AnimsStage, AnimsBurial, Pentas, Flight, Bengoh, Trails, LifeSpots, Life, Cat, DockCrew, ModelsCloth, AnimsWork, AnimsCloth, ModelsStall,
		AnimsHomeWater, ModelsMat, AnimsMat, AnimsRice, ModelsRice, RoyalThings, Elephant, PotehiDolls, LionDance, ModelsRaya, AnimsRaya, ModelsShrine, Taboh,
		ModelsTaboh, AnimsTaboh, Sfx, ModelsRite, SmallArt, ModelsTemple, AnimsTemple, Fireworks, Cards, ModelsHands, AnimsHands, AnimsRite, ModelsSite, Negeri,
		SaveFile, Cloud, SiteMap, Tours, Piala, AnimsArmour, ModelsMoving, Glyphs, FindArt, TavernSign, Thumbs, ModelsBoats, SaysWork, SaysFest, SaysWhy, SoftLabel,
		ModelsMetal, AnimsMetal, Shelf, SeeParts, AnimsVariety, AnimsWood, ModelsKampung, AnimsCore, AnimsHurt, AnimsRescue, AnimsHome, AnimsFest, AnimsPentas,
		AnimsLife, AnimsSport, AnimsTour, AnimsWater, AnimsTavern, AnimsFight, AnimsCustoms, AnimsMoving, AnimsDay, AnimsBoats, AnimsGhost, AnimsTamil,
	]
