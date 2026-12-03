-- Meklord Astro Emperor Granel
-- ID: 346277850
local s, id = GetID()

local GRANEL_ID = 04545683 -- Meklord Emperor Granel passcode

function s.initial_effect(c)
	c:EnableReviveLimit()
	-- Synchro Summon procedure: 1 Tuner + 1+ non-Tuner Machine monsters
	Synchro.AddProcedure(c, s.tuner_filter, 1, 1, Synchro.NonTunerEx(Card.IsRace, RACE_MACHINE), 1, 99)

	-- Grant Tuner status to "Meklord Emperor Granel" you control while this card is in the Extra Deck
	local e0 = Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_FIELD)
	e0:SetCode(EFFECT_ADD_TYPE)
	e0:SetRange(LOCATION_EXTRA)
	e0:SetTargetRange(LOCATION_MZONE, 0)
	e0:SetTarget(s.granel_tuner_tg)
	e0:SetValue(TYPE_TUNER)
	c:RegisterEffect(e0)

	-- Restrict Granel's granted Tuner status so it can only be used for this card's Synchro Summon
	local e0_lim = Effect.CreateEffect(c)
	e0_lim:SetType(EFFECT_TYPE_FIELD)
	e0_lim:SetCode(EFFECT_CANNOT_BE_SYNCHRO_MATERIAL)
	e0_lim:SetRange(LOCATION_EXTRA)
	e0_lim:SetTargetRange(LOCATION_MZONE, 0)
	e0_lim:SetTarget(s.granel_restrict_tg)
	e0_lim:SetValue(s.synval)
	c:RegisterEffect(e0_lim)

	-- Effect 1: Once per turn, target 1 Extra Deck monster opponent controls and equip it to this card
	local e1 = Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id, 0))
	e1:SetCategory(CATEGORY_EQUIP)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCountLimit(1)
	e1:SetTarget(s.eqtg)
	e1:SetOperation(s.eqop)
	c:RegisterEffect(e1)

	-- Effect 2a: Gains ATK equal to half your LP
	local e2a = Effect.CreateEffect(c)
	e2a:SetType(EFFECT_TYPE_SINGLE)
	e2a:SetCode(EFFECT_UPDATE_ATTACK)
	e2a:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e2a:SetRange(LOCATION_MZONE)
	e2a:SetValue(s.lpval)
	c:RegisterEffect(e2a)

	-- Effect 2b: Gains DEF equal to half your LP
	local e2b = e2a:Clone()
	e2b:SetCode(EFFECT_UPDATE_DEFENSE)
	c:RegisterEffect(e2b)

	-- Effect 2c: Gains ATK equal to ATK of monsters equipped by its own effect
	local e2c = Effect.CreateEffect(c)
	e2c:SetType(EFFECT_TYPE_SINGLE)
	e2c:SetCode(EFFECT_UPDATE_ATTACK)
	e2c:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e2c:SetRange(LOCATION_MZONE)
	e2c:SetValue(s.eqatkval)
	c:RegisterEffect(e2c)

	-- Effect 3: If this card attacks a Defense Position monster, inflict piercing battle damage
	local e3 = Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_SINGLE)
	e3:SetCode(EFFECT_PIERCE)
	c:RegisterEffect(e3)

	-- Effect 4: Target 1 monster equipped to this card; Special Summon it
	local e4 = Effect.CreateEffect(c)
	e4:SetDescription(aux.Stringid(id, 1))
	e4:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e4:SetType(EFFECT_TYPE_IGNITION)
	e4:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e4:SetRange(LOCATION_MZONE)
	e4:SetTarget(s.sptg)
	e4:SetOperation(s.spop)
	c:RegisterEffect(e4)
end

-- Any Tuner, or a face-up "Meklord Emperor Granel" you control
function s.tuner_filter(c, sc, sumtype, tp)
	return c:IsTuner(sc, sumtype, tp) or (c:IsFaceup() and c:IsCode(GRANEL_ID))
end

function s.granel_tuner_tg(e, c)
	return c:IsFaceup() and c:IsCode(GRANEL_ID)
end

function s.synval(e, c)
	return c ~= e:GetHandler()
end

function s.granel_restrict_tg(e, c)
	return c:IsFaceup() and c:IsCode(GRANEL_ID) and not c:IsOriginalType(TYPE_TUNER)
end

function s.eqfilter(c)
	return c:IsFaceup() and c:IsSummonLocation(LOCATION_EXTRA) and c:IsAbleToChangeControler()
end

function s.eqtg(e, tp, eg, ep, ev, re, r, rp, chk, chkc)
	if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(1 - tp) and s.eqfilter(chkc) end
	if chk == 0 then
		return Duel.GetLocationCount(tp, LOCATION_SZONE) > 0
			and Duel.IsExistingTarget(s.eqfilter, tp, 0, LOCATION_MZONE, 1, nil)
	end
	Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_EQUIP)
	local g = Duel.SelectTarget(tp, s.eqfilter, tp, 0, LOCATION_MZONE, 1, 1, nil)
	Duel.SetOperationInfo(0, CATEGORY_EQUIP, g, 1, 0, 0)
end

function s.eqlimit(e, c)
	return e:GetOwner() == c
end

function s.eqop(e, tp, eg, ep, ev, re, r, rp)
	local c = e:GetHandler()
	local tc = Duel.GetFirstTarget()
	if not tc or not tc:IsRelateToEffect(e) or not c:IsRelateToEffect(e) or c:IsFacedown() then return end
	if Duel.GetLocationCount(tp, LOCATION_SZONE) <= 0 then
		Duel.SendtoGrave(tc, REASON_EFFECT)
		return
	end
	if not Duel.Equip(tp, tc, c, false) then return end
	local e1 = Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_OWNER_RELATE)
	e1:SetCode(EFFECT_EQUIP_LIMIT)
	e1:SetReset(RESET_EVENT + RESETS_STANDARD)
	e1:SetValue(s.eqlimit)
	tc:RegisterEffect(e1)
	tc:RegisterFlagEffect(id, RESET_EVENT + RESETS_STANDARD, 0, 1)
end

function s.lpval(e, c)
	return math.floor(Duel.GetLP(e:GetHandlerPlayer()) / 2)
end

function s.own_eq_filter(c, handler)
	return c:IsFaceup() and c:GetFlagEffect(id) > 0 and c:GetEquipTarget() == handler
end

function s.eqatkval(e, c)
	local eqg = c:GetEquipGroup():Filter(s.own_eq_filter, nil, c)
	local sum = 0
	for tc in aux.Next(eqg) do
		local atk = tc:GetTextAttack()
		if atk > 0 then
			sum = sum + atk
		end
	end
	return sum
end

function s.sp_eq_filter(c, e, tp)
	return c:IsFaceup() and c:IsMonster() and c:IsCanBeSpecialSummoned(e, 0, tp, false, false)
end

function s.sptg(e, tp, eg, ep, ev, re, r, rp, chk, chkc)
	local c = e:GetHandler()
	if chkc then return chkc:IsLocation(LOCATION_SZONE) and chkc:IsControler(tp) and c:GetEquipGroup():IsContains(chkc) and s.sp_eq_filter(chkc, e, tp) end
	if chk == 0 then
		return Duel.GetLocationCount(tp, LOCATION_MZONE) > 0
			and c:GetEquipGroup():IsExists(s.sp_eq_filter, 1, nil, e, tp)
	end
	Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_SPSUMMON)
	local g = c:GetEquipGroup():FilterSelect(tp, s.sp_eq_filter, 1, 1, nil, e, tp)
	Duel.SetTargetCard(g)
	Duel.SetOperationInfo(0, CATEGORY_SPECIAL_SUMMON, g, 1, 0, 0)
end

function s.spop(e, tp, eg, ep, ev, re, r, rp)
	local tc = Duel.GetFirstTarget()
	if tc and tc:IsRelateToEffect(e) and Duel.GetLocationCount(tp, LOCATION_MZONE) > 0 then
		Duel.SpecialSummon(tc, 0, tp, tp, false, false, POS_FACEUP)
	end
end