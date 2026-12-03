l-- Meklord Astro Emperor Wisel
-- ID: 346277849
local s, id = GetID()

local WISEL_ID = 68140974 -- Meklord Emperor Wisel passcode

function s.initial_effect(c)
	c:EnableReviveLimit()
	-- Synchro Summon procedure: 1 Tuner + 1+ non-Tuner Machine monsters
	Synchro.AddProcedure(c, nil, 1, 1, Synchro.NonTunerEx(Card.IsRace, RACE_MACHINE), 1, 99)

	-- Treat 1 "Meklord Emperor Wisel" you control as a Tuner for this card's Synchro Summon
	local e0 = Effect.CreateEffect(c)
	e0:SetType(EFFECT_TYPE_FIELD)
	e0:SetCode(EFFECT_SYNCHRO_MATERIAL_CUSTOM)
	e0:SetRange(LOCATION_EXTRA)
	e0:SetTargetRange(LOCATION_MZONE, 0)
	e0:SetTarget(s.tuner_tg)
	e0:SetOperation(s.tuner_op)
	e0:SetValue(1)
	c:RegisterEffect(e0)

	-- Effect 1: Once per turn, equip 1 Extra Deck monster your opponent controls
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

	-- Effect 2: Gains ATK equal to ATK of monsters equipped by its own effect
	local e2 = Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_UPDATE_ATTACK)
	e2:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e2:SetRange(LOCATION_MZONE)
	e2:SetValue(s.atkval)
	c:RegisterEffect(e2)

	-- Effect 3: Can make up to 2 attacks on monsters during each Battle Phase
	local e3 = Effect.CreateEffect(c)
	e3:SetType(EFFECT_TYPE_SINGLE)
	e3:SetCode(EFFECT_EXTRA_ATTACK_MONSTER)
	e3:SetValue(1) -- 1 extra monster attack + normal attack = up to 2 attacks on monsters
	c:RegisterEffect(e3)

	-- Effect 4: Once per turn, when opponent activates a Spell (Quick Effect), negate and destroy
	local e4 = Effect.CreateEffect(c)
	e4:SetDescription(aux.Stringid(id, 1))
	e4:SetCategory(CATEGORY_NEGATE + CATEGORY_DESTROY)
	e4:SetType(EFFECT_TYPE_QUICK_O)
	e4:SetCode(EVENT_CHAINING)
	e4:SetRange(LOCATION_MZONE)
	e4:SetCountLimit(1)
	e4:SetCondition(s.negcon)
	e4:SetTarget(s.negtg)
	e4:SetOperation(s.negop)
	c:RegisterEffect(e4)
end

function s.wisel_filter(c)
	return c:IsFaceup() and c:IsCode(WISEL_ID)
end

function s.tuner_tg(e, c, tuner, sc)
	return sc == e:GetHandler() and s.wisel_filter(c)
end

function s.tuner_op(e, tp, eg, ep, ev, re, r, rp, c, sg, mg)
	if not c then return true end
	local g = Duel.GetMatchingGroup(s.wisel_filter, tp, LOCATION_MZONE, 0, nil)
	if #g == 0 then return false end
	if Duel.SelectYesNo(tp, aux.Stringid(id, 2)) then
		Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_SMATERIAL)
		local tc = g:Select(tp, 1, 1, nil):GetFirst()
		if tc then
			-- Temporarily treat selected Wisel as a Tuner during this Synchro check/summon
			local e1 = Effect.CreateEffect(e:GetHandler())
			e1:SetType(EFFECT_TYPE_SINGLE)
			e1:SetCode(EFFECT_ADD_TYPE)
			e1:SetValue(TYPE_TUNER)
			e1:SetReset(RESET_CHAIN)
			tc:RegisterEffect(e1)
			return true
		end
	end
	return false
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
	-- Tag this equip card as equipped by this card's own effect
	local e1 = Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_OWNER_RELATE)
	e1:SetCode(EFFECT_EQUIP_LIMIT)
	e1:SetReset(RESET_EVENT + RESETS_STANDARD)
	e1:SetValue(s.eqlimit)
	tc:RegisterEffect(e1)
	tc:RegisterFlagEffect(id, RESET_EVENT + RESETS_STANDARD, 0, 1)
end

function s.own_eq_filter(c, handler)
	return c:IsFaceup() and c:GetFlagEffect(id) > 0 and c:GetEquipTarget() == handler
end

function s.atkval(e, c)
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

function s.negcon(e, tp, eg, ep, ev, re, r, rp)
	return rp == 1 - tp and re:IsActiveType(TYPE_SPELL) and Duel.IsChainNegatable(ev)
end

function s.negtg(e, tp, eg, ep, ev, re, r, rp, chk)
	if chk == 0 then return true end
	Duel.SetOperationInfo(0, CATEGORY_NEGATE, eg, 1, 0, 0)
	if re:GetHandler():IsRelateToEffect(re) then
		Duel.SetOperationInfo(0, CATEGORY_DESTROY, eg, 1, 0, 0)
	end
end

function s.negop(e, tp, eg, ep, ev, re, r, rp)
	local rc = re:GetHandler()
	if Duel.NegateActivation(ev) and rc:IsRelateToEffect(re) then
		Duel.Destroy(rc, REASON_EFFECT)
	end
end