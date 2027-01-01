-- 권왕 3.99.93판: 연출 부품 다듬기 (후반 권법 연출 파일들이 함께 쓴다)
--   꽉 찬 네온 덩어리 (공 · 원통 · 막대) 가 장난감처럼 보였다. 두께 0.5칸 이상인 네온 부품은 일렁이는 기운 재질 (ForceField) 로,
--   4칸 넘게 큰 것은 그 모양대로 빛가루가 피어오르게 한다. 가는 선 · 작은 소품은 그대로
local Energy = {}

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local WHITE = Color3.new(1, 1, 1)

function Energy.apply(p: BasePart)
	if p.Material ~= Enum.Material.Neon then
		return
	end
	local s = p.Size
	local thin = math.min(s.X, s.Y, s.Z)
	local big = math.max(s.X, s.Y, s.Z)
	if thin < 0.5 then
		return
	end
	p.Material = Enum.Material.ForceField
	if big >= 4 then
		local e = Instance.new("ParticleEmitter")
		e.Name = "EnergyDust"
		e.Texture = SPARK
		e.Color = ColorSequence.new(p.Color:Lerp(WHITE, 0.5), p.Color)
		e.LightEmission = 1
		-- 3.102.7판: 빛가루를 줄였다 (많고 크면 싸구려 반짝이처럼 보였다)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, math.clamp(big * 0.035, 0.25, 1.2)), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.35, 0.7)
		e.Rate = math.clamp(big * 1.2, 6, 30)
		e.Speed = NumberRange.new(0.5, 2.5)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.Drag = 2
		e.Parent = p
	end
end

return Energy
