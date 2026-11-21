extends Node

## Haftalık gelir/gider, kredi taksitleri, yatırım getirileri ve yıllık enflasyon.

const SUPPORTED_STAGES := ["universite", "mezun_hazirlik"]
const WORK_STAGES := ["kariyer", "calisma"]
const INVEST_NAMES := { "altin": "Altın", "doviz": "Döviz", "borsa": "Borsa", "kripto": "Kripto" }

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func weekly(age: int) -> void:
	var s := GameState
	var income := 0
	var salary := int(s.job.get("salary", 0))
	if age < 18:
		var allowance := s.scaled(1 + s.get_value("finans") / 12.0)
		# Plastik kumbara: harçlığın bir kısmı doğrudan kumbaraya gider, harcanamaz
		if s.kumbara_active():
			var dep := int(round(allowance * float(s.kumbara["rate"])))
			s.kumbara["amount"] = int(s.kumbara.get("amount", 0)) + dep
			allowance -= dep
		income += allowance
	elif SUPPORTED_STAGES.has(s.life_stage):
		income += s.scaled(45 + s.get_value("finans") * 1.2)
	income += salary + s.pension

	var work_blocks: int = s.weekly_plan.count("is") if age >= 15 else 0
	if work_blocks > 0:
		income += (int(salary * 0.08) if salary > 0 else s.scaled(45)) * work_blocks

	var expense := s.weekly_expense()
	var loan_pay := _pay_loans()
	s.last_income = income
	s.last_expense = expense + loan_pay
	s.add_money(income - expense - loan_pay)
	_update_investments()

	if s.money < 0 and _rng.randf() < 0.2:
		s.modify_stat("ruh", -1)
	if salary > 0 and _rng.randf() < 0.04:
		s.modify_stat("ruh", -1)
	if salary <= 0 and age >= 18 and WORK_STAGES.has(s.life_stage) and _rng.randf() < 0.1:
		s.modify_stat("ruh", -1)


## Yıllık enflasyonu uygular; maaşlar enflasyonun yalnızca %60'ı kadar artar. Enflasyon oranını döndürür.
func yearly() -> float:
	var s := GameState
	var eco := s.get_value("ekonomi")
	var base := 0.18 if eco < 40 else (0.10 if eco < 55 else 0.05)
	var inflation := base * float(s.diff()["inflation"]) + _rng.randf_range(-0.02, 0.03)
	inflation = maxf(inflation, 0.01)
	s.inflation_rate = inflation
	s.price_index *= 1.0 + inflation
	var salary := int(s.job.get("salary", 0))
	if salary > 0:
		s.job["salary"] = int(salary * (1.0 + inflation * 0.6))
	if s.pension > 0:
		# Emekliye zam yine az (enflasyonun dörtte üçü) ama en düşük aylığın altına inmez
		s.pension = maxi(int(s.pension * (1.0 + inflation * 0.75)), s.scaled(150))
	if eco < 35:
		s.modify_stat("finans", -3)
	return inflation


func _pay_loans() -> int:
	var s := GameState
	var total := 0
	var remaining: Array = []
	for l in s.loans:
		total += int(l["weekly"])
		l["weeks_left"] = int(l["weeks_left"]) - 1
		if int(l["weeks_left"]) > 0:
			remaining.append(l)
		else:
			s.message("%s bitti! Artık taksit yok." % l["name"])
	s.loans = remaining
	return total


## Taksit tutarı alındığı andaki fiyatlarla sabitlenir; enflasyon borçlunun lehine işler.
func add_loan(loan_name: String, weekly_base: int, weeks: int) -> void:
	GameState.loans.append({ "name": loan_name, "weekly": GameState.scaled(weekly_base), "weeks_left": weeks })


func _update_investments() -> void:
	var s := GameState
	var infl_w := s.inflation_rate / 52.0
	var returns := {
		"altin": infl_w * 1.1 + _rng.randfn(0.0, 0.012),
		"doviz": infl_w + _rng.randfn(0.0, 0.01),
		"borsa": infl_w * 0.8 + _rng.randfn(0.0003, 0.025),
		"kripto": _rng.randfn(-0.0015, 0.07),
	}
	if float(s.investments.get("kripto", 0.0)) > 0.0 and _rng.randf() < 0.004:
		returns["kripto"] = -0.6
		s.message("Kripto piyasası çöktü! Portföyün eridi.")
	for k in returns.keys():
		var v := float(s.investments.get(k, 0.0))
		if v > 0.0:
			s.investments[k] = maxf(0.0, v * (1.0 + returns[k]))


func invest(kind: String, amount: int) -> bool:
	var s := GameState
	if amount <= 0 or s.money < amount or not s.investments.has(kind):
		return false
	s.add_money(-amount)
	s.investments[kind] = float(s.investments[kind]) + amount
	return true


func sell_all() -> int:
	var s := GameState
	var total := s.portfolio_value()
	for k in s.investments.keys():
		s.investments[k] = 0.0
	s.add_money(total)
	return total


func portfolio_text() -> String:
	var parts: Array = []
	for k in GameState.investments.keys():
		var v := int(GameState.investments[k])
		if v > 0:
			parts.append("%s %d ZL" % [INVEST_NAMES.get(k, k), v])
	return ", ".join(parts) if not parts.is_empty() else "yok"
