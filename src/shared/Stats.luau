--!nocheck
-- Berechnet die Kampfwerte aus den Spielerdaten.
-- Wird von Server (Kampf) und Client (Anzeige) gleich benutzt.

local Config = require(script.Parent.Config)

local Stats = {}

function Stats.WeaponBonuses(data)
	local equipBonus = 0
	local ownBonus = 0
	for id, copies in pairs(data.Weapons) do
		local w = Config.Weapons[id]
		if w and copies > 0 then
			local mult = Config.WeaponMult(copies)
			ownBonus += w.Own * mult
			if id == data.Equipped then
				equipBonus = w.Equip * mult
			end
		end
	end
	return equipBonus, ownBonus
end

-- heroKey = angelegter mythischer Held (oder nil)
function Stats.Compute(data, heroKey)
	local hero = Config.Heroes[heroKey or ""]
	local up = data.Upgrades
	local class = Config.Classes[data.Class] or Config.Classes[1]
	local equipBonus, ownBonus = Stats.WeaponBonuses(data)
	local weapon = Config.Weapons[data.Equipped]
	local buffs = weapon and weapon.Buffs or {}

	local baseAtk = (10 + up.Atk * 4) * Config.UpgradePower ^ up.Atk
	local levelMult = 1 + (data.Level - 1) * 0.1
	local atk = baseAtk * levelMult * class.AtkMult * (1 + equipBonus / 100) * (1 + ownBonus / 100) * (hero and hero.Atk or 1)

	local baseHp = (120 + up.Hp * 25) * Config.UpgradePower ^ up.Hp
	local hp = baseHp * (1 + (data.Level - 1) * 0.08) * class.HpMult * (hero and hero.Hp or 1) * (1 + (buffs.Hp or 0) / 100)

	local critChance = math.min(0.05 + up.CritChance * 0.005, 0.75) + (buffs.Crit or 0) / 100
	local critDmg = 1.5 + up.CritDmg * 0.1 + (buffs.CritDmg or 0) / 100
	local interval = math.max(0.8 / (1 + up.AtkSpeed * 0.03), 0.2)

	return {
		Atk = atk,
		MaxHp = hp,
		CritChance = critChance,
		CritDmg = critDmg,
		AtkInterval = interval,
		SkillCd = hero and hero.SkillCd or 1,
		Range = Config.AttackRange,
		EquipBonus = equipBonus,
		OwnBonus = ownBonus,
		SkillDmg = 1 + (buffs.Skill or 0) / 100,
		BossDmg = 1 + (buffs.Boss or 0) / 100,
		Passive = weapon and weapon.Passive,
		-- Macht: Schaden pro Sekunde plus ein Zehntel der HP
		Power = atk * (1 + critChance * (critDmg - 1)) / interval + hp / 10,
	}
end

return Stats
