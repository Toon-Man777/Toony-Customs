-- Wind-Up Anthropod
-- ID: 19152275
local s, id = GetID()

local SET_WINDUP = 0x58

function s.initial_effect(c)
	-- Effect 1: If you control no monsters or only control "Wind-Up" monsters,
	-- target 1 "Wind-Up" monster and 1 monster your opponent controls; flip both into face-down Defense Position.
	local e1 = Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id, 0))
	e1:SetCategory(CATEGORY_POSITION)
	e1:SetType(EFFECT_TYPE_IGNITION)
	e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e1:SetRange(LOCATION_MZONE)
	e1:SetCondition(s.flipdown_con)
	e1:SetTarget(s.flipdown_tg)
	e1:SetOperation(s.flipdown_op)
	c:RegisterEffect(e1)

	-- Effect 2: (Quick Effect) Target face-down monsters on the field and flip them face-up Defense Position.
	-- Then this card's Level becomes equal to one of those flipped monsters.
	-- Can only be used once while this card is face-up on the field.
	local e2 = Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id, 1))
	e2:SetCategory(CATEGORY_POSITION)
	e2:SetType(EFFECT_TYPE_QUICK_O)
	e2:SetCode(EVENT_FREE_CHAIN)
	e2:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCountLimit(1, EFFECT_COUNT_CODE_SINGLE)
	e2:SetTarget(s.flipup_tg)
	e2:SetOperation(s.flipup_op)
	c:RegisterEffect(e2)
end

-- Helper: true if tp controls 0 monsters or only face-up "Wind-Up" monsters
function s.only_windup_filter(c)
	return c:IsFacedown() or not c:IsSetCard(SET_WINDUP)
end

function s.flipdown_con(e, tp, eg, ep, ev, re, r, rp)
	local g = Duel.GetFieldGroup(tp, LOCATION_MZONE, 0)
	return #g == 0 or not g:IsExists(s.only_windup_filter, 1, nil)
end

function s.wu_target_filter(c)
	return c:IsFaceup() and c:IsSetCard(SET_WINDUP) and c:IsCanTurnSet()
end

function s.opp_target_filter(c)
	return c:IsFaceup() and c:IsCanTurnSet()
end

function s.flipdown_tg(e, tp, eg, ep, ev, re, r, rp, chk, chkc)
	if chkc then return false end
	if chk == 0 then
		return Duel.IsExistingTarget(s.wu_target_filter, tp, LOCATION_MZONE, 0, 1, nil)
			and Duel.IsExistingTarget(s.opp_target_filter, tp, 0, LOCATION_MZONE, 1, nil)
	end
	Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_POSCHANGE)
	local g1 = Duel.SelectTarget(tp, s.wu_target_filter, tp, LOCATION_MZONE, 0, 1, 1, nil)
	Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_POSCHANGE)
	local g2 = Duel.SelectTarget(tp, s.opp_target_filter, tp, 0, LOCATION_MZONE, 1, 1, nil)
	g1:Merge(g2)
	Duel.SetOperationInfo(0, CATEGORY_POSITION, g1, #g1, 0, 0)
end

function s.flipdown_op(e, tp, eg, ep, ev, re, r, rp)
	local g = Duel.GetTargetCards(e):Filter(Card.IsFaceup, nil)
	if #g > 0 then
		Duel.ChangePosition(g, POS_FACEDOWN_DEFENSE)
	end
end

-- Face-down monsters on either field that can be flipped face-up Defense Position
function s.facedown_filter(c)
	return c:IsFacedown() and c:IsCanChangePosition()
end

function s.flipup_tg(e, tp, eg, ep, ev, re, r, rp, chk, chkc)
	if chkc then return chkc:IsLocation(LOCATION_MZONE) and s.facedown_filter(chkc) end
	if chk == 0 then
		return Duel.IsExistingTarget(s.facedown_filter, tp, LOCATION_MZONE, LOCATION_MZONE, 1, nil)
	end
	Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_POSCHANGE)
	local g = Duel.SelectTarget(tp, s.facedown_filter, tp, LOCATION_MZONE, LOCATION_MZONE, 1, 2, nil)
	Duel.SetOperationInfo(0, CATEGORY_POSITION, g, #g, 0, 0)
end

function s.flipup_op(e, tp, eg, ep, ev, re, r, rp)
	local c = e:GetHandler()
	local g = Duel.GetTargetCards(e):Filter(Card.IsFacedown, nil)
	if #g == 0 then return end
	if Duel.ChangePosition(g, POS_FACEUP_DEFENSE) > 0 and c:IsRelateToEffect(e) and c:IsFaceup() then
		local flipped = g:Filter(function(tc) return tc:IsFaceup() and tc:GetLevel() > 0 end, nil)
		if #flipped > 0 then
			local tc = flipped:GetFirst()
			if #flipped > 1 then
				Duel.Hint(HINT_SELECTMSG, tp, aux.Stringid(id, 2))
				tc = flipped:Select(tp, 1, 1, nil):GetFirst()
			end
			if tc and tc:GetLevel() > 0 then
				local e1 = Effect.CreateEffect(c)
				e1:SetType(EFFECT_TYPE_SINGLE)
				e1:SetCode(EFFECT_CHANGE_LEVEL)
				e1:SetValue(tc:GetLevel())
				e1:SetReset(RESET_EVENT + RESETS_STANDARD_DISABLE)
				c:RegisterEffect(e1)
			end
		end
	end
end