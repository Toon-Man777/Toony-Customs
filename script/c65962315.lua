-- Firewall Cyberdrive Dragon
-- ID: 65962315
local s, id = GetID()

local COUNTER_TYPE = 0x1088 -- Custom counter ID (adjust if using an existing counter constant)
local CARD_TYPES = {
	TYPE_RITUAL,
	TYPE_FUSION,
	TYPE_SYNCHRO,
	TYPE_XYZ,
	TYPE_PENDULUM,
	TYPE_LINK
}

function s.initial_effect(c)
	c:EnableReviveLimit()
	-- Synchro Summon procedure: 1 Cyberse Tuner + 1+ non-Tuner monster
	Synchro.AddProcedure(c, aux.FilterBoolFunctionEx(Card.IsRace, RACE_CYBERSE), 1, 1, Synchro.NonTuner(nil), 1, 99)

	-- Effect 1: On Synchro Summon, place counters equal to different Cyberse card types (Ritual..Link) in your GY
	local e1 = Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id, 0))
	e1:SetCategory(CATEGORY_COUNTER)
	e1:SetType(EFFECT_TYPE_SINGLE + EFFECT_TYPE_TRIGGER_O)
	e1:SetProperty(EFFECT_FLAG_DELAY)
	e1:SetCode(EVENT_SPSUMMON_SUCCESS)
	e1:SetCountLimit(1, id)
	e1:SetCondition(s.ctcon)
	e1:SetTarget(s.cttg)
	e1:SetOperation(s.ctop)
	c:RegisterEffect(e1)

	-- Effect 2: Gains 2500 ATK for each counter on it during your Battle Phase only
	local e2 = Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE)
	e2:SetCode(EFFECT_UPDATE_ATTACK)
	e2:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCondition(s.atkcon)
	e2:SetValue(s.atkval)
	c:RegisterEffect(e2)

	-- Effect 3: When a card effect targets a face-up monster you control, remove 1 counter to negate (and banish)
	local e3 = Effect.CreateEffect(c)
	e3:SetDescription(aux.Stringid(id, 1))
	e3:SetCategory(CATEGORY_NEGATE + CATEGORY_REMOVE)
	e3:SetType(EFFECT_TYPE_QUICK_O)
	e3:SetCode(EVENT_CHAINING)
	e3:SetProperty(EFFECT_FLAG_DAMAGE_STEP + EFFECT_FLAG_DAMAGE_CAL)
	e3:SetRange(LOCATION_MZONE)
	e3:SetCountLimit(1, id + 100)
	e3:SetCondition(s.negcon)
	e3:SetCost(s.negcost)
	e3:SetTarget(s.negtg)
	e3:SetOperation(s.negop)
	c:RegisterEffect(e3)
end

-- Count how many distinct extra/special card types (Ritual, Fusion, Synchro, Xyz, Pendulum, Link)
-- exist among Cyberse monsters in tp's GY
function s.get_cyberse_type_count(tp)
	local g = Duel.GetMatchingGroup(function(c)
		return c:IsRace(RACE_CYBERSE) and c:IsMonster()
	end, tp, LOCATION_GRAVE, 0, nil)
	local count = 0
	for _, t in ipairs(CARD_TYPES) do
		if g:IsExists(Card.IsType, 1, nil, t) then
			count = count + 1
		end
	end
	return count
end

function s.ctcon(e, tp, eg, ep, ev, re, r, rp)
	return e:GetHandler():IsSummonType(SUMMON_TYPE_SYNCHRO)
end

function s.cttg(e, tp, eg, ep, ev, re, r, rp, chk)
	local ct = s.get_cyberse_type_count(tp)
	if chk == 0 then
		return ct > 0 and e:GetHandler():IsCanAddCounter(COUNTER_TYPE, ct)
	end
	Duel.SetOperationInfo(0, CATEGORY_COUNTER, e:GetHandler(), ct, tp, COUNTER_TYPE)
end

function s.ctop(e, tp, eg, ep, ev, re, r, rp)
	local c = e:GetHandler()
	if not c:IsRelateToEffect(e) or c:IsFacedown() then return end
	local ct = s.get_cyberse_type_count(tp)
	if ct > 0 then
		c:AddCounter(COUNTER_TYPE, ct)
	end
end

function s.atkcon(e)
	local tp = e:GetHandlerPlayer()
	return Duel.GetTurnPlayer() == tp and Duel.IsBattlePhase()
end

function s.atkval(e, c)
	return c:GetCounter(COUNTER_TYPE) * 2500
end

function s.tgfilter(c, tp)
	return c:IsLocation(LOCATION_MZONE) and c:IsControler(tp) and c:IsFaceup()
end

function s.negcon(e, tp, eg, ep, ev, re, r, rp)
	if not Duel.IsChainNegatable(ev) then return false end
	if re:IsHasProperty(EFFECT_FLAG_CARD_TARGET) then
		local tg = Duel.GetChainInfo(ev, CHAININFO_TARGET_CARDS)
		if tg and tg:IsExists(s.tgfilter, 1, nil, tp) then
			return true
		end
	end
	return false
end

function s.negcost(e, tp, eg, ep, ev, re, r, rp, chk)
	local c = e:GetHandler()
	if chk == 0 then return c:IsCanRemoveCounter(tp, COUNTER_TYPE, 1, REASON_COST) end
	c:RemoveCounter(tp, COUNTER_TYPE, 1, REASON_COST)
end

function s.negtg(e, tp, eg, ep, ev, re, r, rp, chk)
	if chk == 0 then return true end
	Duel.SetOperationInfo(0, CATEGORY_NEGATE, eg, 1, 0, 0)
	local rc = re:GetHandler()
	if rc:IsRelateToEffect(re) then
		Duel.SetOperationInfo(0, CATEGORY_REMOVE, eg, 1, 0, 0)
	end
end

function s.negop(e, tp, eg, ep, ev, re, r, rp)
	local rc = re:GetHandler()
	if Duel.NegateActivation(ev) and rc:IsRelateToEffect(re) then
		Duel.Remove(rc, POS_FACEUP, REASON_EFFECT)
	end
end