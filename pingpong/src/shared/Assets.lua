--!strict
-- 직접 올린 3D 모델 · 그림 번호
--   pingpong/assets 폴더의 파일을 Studio 에서 올리고 (보기 → 에셋 관리자 → 한꺼번에 가져오기)
--   각 파일을 오른쪽 클릭 → "에셋 ID 복사" 해서 아래 0 자리에 붙여 넣는다
--   0 이면 그 파일 없이 지금처럼 기본 부품으로 만든다 (게임은 그대로 돌아간다)
return {
	-- 3D 모델 (.obj)
	head = 0, -- head.obj: 날 · 러버 판 모양
	handleFlare = 0, -- handle_flare.obj: 끝이 넓은 손잡이 (FL)
	handleStraight = 0, -- handle_straight.obj: 곧은 손잡이 (ST)
	handleAnatomic = 0, -- handle_anatomic.obj: 가운데 볼록 손잡이 (AN)
	shoeSole = 0, -- shoe_sole.obj: 탁구화 밑창
	shoeLow = 0, -- shoe_low.obj: 탁구화 윗부분 (낮은)
	shoeHigh = 0, -- shoe_high.obj: 탁구화 윗부분 (발목 높은)
	-- 그림 (.png)
	wood = 0, -- wood.png: 나뭇결 (날 색으로 물든다)
	rubber = 0, -- rubber.png: 러버 겉면
	packBlue = 0, -- pack_blue.png: 러버 포장 그림 (평면 러버)
	packRed = 0, -- pack_red.png: 러버 포장 그림 (점착)
	packGreen = 0, -- pack_green.png: 러버 포장 그림 (돌기 · 안티)
	-- 소리 (.ogg)
	squeak = 0, -- squeak.ogg: 스텝 밟을 때 운동화 삐익
}
