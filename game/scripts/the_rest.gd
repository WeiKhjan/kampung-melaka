extends RefCounted
## Names every script that others only ask Later for (later.gd), so that boot.gd reads them all behind the loading screen, in one
## go: one by one the engine would read what they share over and over. Nothing in here is ever called.
## Something new in Later.of("...")? Then its class goes on this list; tools/test_start.gd says which one is missing.

static func all() -> Array:
	return [
		ModelsWood, Chars, Terrain, ModelsCloth, ModelsStall, AnimsWork, Cargo, Glyphs, AnimsWood, ModelsMetal, AnimsMetal,
		DaySky, AnimsCloth, ModelsMoving, AnimsMat, AnimsRice, AnimsVariety, ModelsShrine, Agents, AnimsTaboh, AnimsTemple,
		ModelsRice, PotehiDolls, AnimsRaya, AnimsHands, Customs, FestActs, HomeWater, BoatTrips, WaterPlay, DayLife, Says,
		Bonds, EventCam, AnimsArmour, ArmourScene, Rescue, PenBeast, Moving, Kisah, UI, Firsts, SmallLife, AnimsCourt,
		AnimsOuting, Outing, AnimsStall, Market, AnimsBegin, Beginnings, SportDay, Felling, Tutor, MarketRaft, Laying,
		AnimsSights, Notes, PlayCongkak, ModelsRest, PlayWau, AnimsGrill, AnimsMarket, Glimmer, AnimsPen, Ways, Crowd,
		Orders, StillWater, CrowdShade, Soles, TutorWalk, CardPics, CardView, BookCards, CardLines, Heed, Wake, Eaves, EyeSky,
		Woods, FireCart,
	]
