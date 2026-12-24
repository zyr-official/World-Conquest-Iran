extends RefCounted
class_name AIDirector

## Resolves one AI country turn. The campaign manager supplies the shared country array.
static func process_country(country: Dictionary, countries: Array, rng: RandomNumberGenerator) -> Dictionary:
	var result := {"action": "wait", "target": ""}
	if int(country.get("owner", -1)) < 0:
		return result
	var treasury := int(country.get("gold", 0)) + int(country.get("income", 0))
	country["gold"] = treasury
	var army := int(country.get("army", 0))
	if treasury >= 50 and army < 250:
		country["gold"] = treasury - 50
		country["army"] = army + 10
		result["action"] = "recruit"
		return result
	var neighbors: Array = country.get("neighbors", [])
	var candidates: Array = []
	for other in countries:
		if str(other.get("id", "")) in neighbors and int(other.get("owner", -1)) != int(country.get("owner", -1)):
			candidates.append(other)
	if candidates.is_empty():
		return result
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("army", 0)) < int(b.get("army", 0))
	)
	var target: Dictionary = candidates[0]
	if army >= int(target.get("army", 0)) + 20 and rng.randf() < 0.35:
		result["action"] = "attack"
		result["target"] = str(target.get("id", ""))
	return result
