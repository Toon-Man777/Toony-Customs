-- Meklord Army Captain Hinzo
-- ID: 346277840
local s, id = GetID()

local SET_MEKLORD = 0x13
local SET_MEKLORD_ARMY = 0x6013 -- Standard Meklord Army setcode (adjust if your .cdb uses a different value)

function s.initial_effect(c)
	c:EnableReviveLimit()
	-- Link Summon procedure: 2 "Meklord" monsters
	Link.AddProcedure(c, aux.FilterBoolFunctionEx(Card.IsSetCard, SET_MEKLORD), 2, 2)

	-- Effect 1: Special Summon up to 2 "Meklord Army" monsters from Deck to zone(s) this card points to
	local e1 = Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id, 0))
	e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCountLimit(1, id)
	e1:SetTarget(s.sptg)
	e1:SetOperation(s.spop)
	c:RegisterEffect(e1)

	-- Effect 2: Destroy 1 card you control, and if you do, add 1 "Meklord" monster from GY to hand
	local e2 = Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id, 1))
	e2:SetCategory(CATEGORY_DESTROY + CATEGORY_TOHAND + CATEGORY_SEARCH)
	e2:SetType(EFFECT_TYPE_IGNITION)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCountLimit(1, id + 100)
	e2:SetTarget(s.thtg)
	e2:SetOperation(s.thop)
	c:RegisterEffect(e2)
end

-- Check available zones on tp's field pointed to by c
function s.get_linked_zone_count(c, tp)
	local zone = c:GetLinkedZone(tp)
	local ct = 0
	for i = 0, 4 do
		if (zone & (1 << i)) ~= 0 and Duel.CheckLocation(tp, LOCATION_MZONE, i) then
			ct = ct + 1
		end
	end
	return ct, zone
end

function s.armyfilter(c, e, tp, zone)
	return c:IsSetCard(SET_MEKLORD_ARMY) and c:IsMonster()
		and c:IsCanBeSpecialSummoned(e, 0, tp, false, false, POS_FACEUP, tp, zone)
end

function s.sptg(e, tp, eg, ep, ev, re, r, rp, chk)
	local ct, zone = s.get_linked_zone_count(e:GetHandler(), tp)
	if chk == 0 then
		return ct > 0 and Duel.IsExistingMatchingCard(s.armyfilter, tp, LOCATION_DECK, 0, 1, nil, e, tp, zone)
	end
	Duel.SetOperationInfo(0, CATEGORY_SPECIAL_SUMMON, nil, 1, tp, LOCATION_DECK)
end

function s.spop(e, tp, eg, ep, ev, re, r, rp)
	local c = e:GetHandler()
	if not c:IsRelateToEffect(e) or c:IsFacedown() then return end
	local ct, zone = s.get_linked_zone_count(c, tp)
	if ct <= 0 or zone == 0 then return end
	local max_ct = math.min(2, ct)
	Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_SPSUMMON)
	local g = Duel.SelectMatchingCard(tp, s.armyfilter, tp, LOCATION_DECK, 0, 1, max_ct, nil, e, tp, zone)
	if #g > 0 then
		for tc in aux.Next(g) do
			local _, cur_zone = s.get_linked_zone_count(c, tp)
			if cur_zone == 0 then break end
			Duel.SpecialSummonStep(tc, 0, tp, tp, false, false, POS_FACEUP, cur_zone)
		end
		Duel.SpecialSummonComplete()
	end
end

function s.thfilter(c)
	return c:IsSetCard(SET_MEKLORD) and c:IsMonster() and c:IsAbleToHand()
end

function s.thtg(e, tp, eg, ep, ev, re, r, rp, chk)
	if chk == 0 then
		return Duel.IsExistingMatchingCard(aux.TRUE, tp, LOCATION_ONFIELD, 0, 1, nil)
			and Duel.IsExistingMatchingCard(s.thfilter, tp, LOCATION_GRAVE, 0, 1, nil)
	end
	Duel.SetOperationInfo(0, CATEGORY_DESTROY, nil, 1, tp, LOCATION_ONFIELD)
	Duel.SetOperationInfo(0, CATEGORY_TOHAND, nil, 1, tp, LOCATION_GRAVE)
end

function s.thop(e, tp, eg, ep, ev, re, r, rp)
	Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_DESTROY)
	local dg = Duel.SelectMatchingCard(tp, aux.TRUE, tp, LOCATION_ONFIELD, 0, 1, 1, nil)
	if #dg == 0 then return end
	if Duel.Destroy(dg, REASON_EFFECT) > 0 then
		Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_ATOHAND)
		local g = Duel.SelectMatchingCard(tp, s.thfilter, tp, LOCATION_GRAVE, 0, 1, 1, nil)
		if #g > 0 then
			Duel.SendtoHand(g, nil, REASON_EFFECT)
			Duel.ConfirmCards(1 - tp, g)
		end
	end
end