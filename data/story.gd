class_name Story
extends RefCounted
## 이야기 대사 모음 (GDD 2장). 기준은 사용자의 「월하단풍 스토리 기획서」(2026-12-15)이고, 기획서에 있는 대사는 그대로,
## 없는 대사는 기획서의 줄거리와 말투에 맞춰 채웠다. 대사를 바꿀 때는 이 파일만 고치면 된다.
## 한 줄은 [말하는 이, 대사]이고, 말하는 이가 ""이면 해설이다.
##
## 말투: 단풍은 하늬에게 반말, 설송에게 존댓말. 하늬는 단풍을 "형"이라 부르며 반말("바람이 그러는데…").
## 설송은 해라체이고 단풍을 "덜렁아"라 부른다. 보스는 저마다 놓지 못한 것을 말한다.
## 컨셉별 고유 대사는 보스를 쓰러뜨린 뒤 장면(혈월은 끊고, 청룡은 달래거나 잇는다)과 쉼터 한 줄이다.

const DANPUNG: String = "단풍"
const HANUI: String = "하늬"
const MASTER: String = "설송"
const STONE: String = "비석"
const NARRATION: String = ""
const HANBAEK: String = "한백"
const SORANG: String = "소랑"
const CHEONGYEON: String = "청연"
const YEOMMU: String = "염무"
const MUKSEOL: String = "묵설"
const CHEONGWAN: String = "천관"
const CHEONGONG: String = "천공"
const SOLDIER: String = "병사"
const SON: String = "종지기의 아들"

const HYEOLWOL: StringName = &"hyeolwol"
const CHEONGRYONG: StringName = &"cheongryong"

## 최종 보스 천공의 번호 (구역 보스 1~6 뒤). GameState.FINAL_ID와 같다.
const FINAL_ID: int = 7

## 세이브에 남기는 본 장면 이름
const SEEN_PROLOGUE: String = "prologue"
const SEEN_MEET: String = "meet_%d"
const SEEN_ENDING: String = "ending"
const SEEN_ZONE: String = "zone_%d"
const SEEN_BOSS_INTRO: String = "boss_intro_%d"
const SEEN_AFTER_BOSS: String = "after_boss_%d"
## 보스를 쓰러뜨려 막간 장면을 볼 차례가 되었다는 표시. 보기 전에 쓰러지면 싸움터를 다시 지날 때 보여 준다.
const DUE_AFTER_BOSS: String = "after_boss_due_%d"
## 프롤로그의 장면, 필드에서 한 번 나오는 대화, 다시 찾았을 때의 장면
const SEEN_BEAT: String = "beat_%s"
const SEEN_TALK: String = "talk_%s"
const SEEN_REVISIT: String = "revisit_%s"

# --- 프롤로그 「낙엽이 지는 날」: 설송암에서 직접 하는 튜토리얼 (GDD 2.6) ---
const BEATS: Dictionary = {
	# 설송암 앞마당에서 깨어날 때
	&"dawn": [
		[NARRATION, "변방의 산, 설송암. 늦가을 새벽."],
		[DANPUNG, "하나, 둘! …봤죠, 사부님? 떨어지는 낙엽을 하나도 안 놓쳤어요."],
		[MASTER, "놓친 건 세지 않았겠지, 덜렁아."],
		[DANPUNG, "저는 일류 검사가 될 사람이에요. 마물쯤이야 하룻밤이면 다 베죠."],
		[NARRATION, "설송이 기침을 삼켰다. 그 순간 하늘 한구석이 아주 잠깐 어두워졌다."],
		[MASTER, "말은 일류로구나. 검으로도 보여 봐라. 마당 끝 허수아비까지."],
	],
	# 마당 끝: 하늘의 금과 풍령촌의 종소리
	&"crack": [
		[NARRATION, "해가 떠오르는데, 하늘 한쪽에 금빛 실금이 보였다. 처음 보는 하늘이었다."],
		[NARRATION, "멀리 아래 풍령촌에서 종이 급하게 울렸다."],
		[DANPUNG, "사부님, 하늘이… 갈라졌어요."],
		[MASTER, "…왔구나. 산길로 내려가 보거라. 칼은 뽑아 두고."],
	],
	# 산길에서 첫 마물을 벤 뒤
	&"first_kill": [
		[NARRATION, "벤 자리에서 금빛 가루가 흩어졌다."],
		[DANPUNG, "봤지? 일류는 첫 칼부터 다르다고. …손은 왜 떨리는 거야."],
		[MASTER, "덜렁아. 위로 올라오너라. 바람집으로."],
		[DANPUNG, "바람집이요? 거긴 들어가면 안 된다고 하셨잖아요."],
	],
	# 바람집 문이 열릴 때: 하늬와의 만남
	&"wind_house": [
		[NARRATION, "문이 열리는 순간 바람이 쏟아졌다. 그 안에 맨발의 소년이 서 있었다."],
		[NARRATION, "바람이 없는데도 소년의 머리카락이 흩날렸다."],
		[HANUI, "…형이 나를 데리러 온 사람이야?"],
		[DANPUNG, "데리러? 나는 그냥… 사부님, 이 꼬맹이는 누구예요?"],
		[HANUI, "꼬맹이 아니고 하늬야. 바람이 그러는데, 오늘 하늘이 많이 아프대."],
	],
	# 설송의 부탁: 끝나면 비급을 고르는 화면이 열린다
	&"request": [
		[MASTER, "단풍아. 이 아이를 천문까지 데려가 다오. 마물들로부터 지켜 다오."],
		[DANPUNG, "천문이요? 하늘 끝에 있다는 그 문이요?"],
		[MASTER, "여기 비급 두 권이 있다. 붉은 달의 혈월, 푸른 용의 청룡."],
		[MASTER, "이 한 권만 새겨라. 둘은 상극이다. 어느 길을 가든 같은 곳에 닿는다. 다만 닿은 뒤에 네가 치를 값이 다를 뿐이다."],
		[DANPUNG, "값이요? 사부님, 저 일류 될 사람이에요. 값 같은 건 제가 알아서 치르죠."],
		[MASTER, "그래. 그 말이 맞기를 바란다. …그리고 하나 더. 이 아이에게 세상을 보여 주거라. 가능한 한 많이."],
	],
}

## 비급을 고른 뒤 바람집에서 이어지는 장면
const CHOSEN: Dictionary = {
	HYEOLWOL: [
		[NARRATION, "비급이 붉게 타오르며 단풍의 오른팔에 검은 문양이 번졌다. 하늬가 한 걸음 물러섰다. 설송은 눈을 감았다."],
		[NARRATION, "고르지 않은 비급은 낙엽으로 부서져 바람에 흩어졌다."],
		[HANUI, "다른 한 권은 바람이 가져갔어. 바람이 그러는데, 그쪽도 언젠가 형을 찾아올 거래."],
		[MASTER, "가거라. 풍령촌의 종이 아직 울고 있다."],
	],
	CHEONGRYONG: [
		[NARRATION, "비급이 푸른 물처럼 풀려 단풍의 왼팔을 감았다. 하늬가 손을 내밀어 그 빛을 만졌다. 설송은 작게 웃었다."],
		[NARRATION, "고르지 않은 비급은 낙엽으로 부서져 바람에 흩어졌다."],
		[HANUI, "다른 한 권은 바람이 가져갔어. 바람이 그러는데, 그쪽도 언젠가 형을 찾아올 거래."],
		[MASTER, "가거라. 풍령촌의 종이 아직 울고 있다."],
	],
}

## 튜토리얼 안내판: [글, 입력 액션]. %s 자리에 그 액션의 키 이름이 들어간다.
const TUTORIAL: Dictionary = {
	&"move": ["%s 걷기", &"move_left"],
	&"jump": ["%s 뛰기, 공중에서 한 번 더", &"jump"],
	&"attack": ["%s 베기", &"attack"],
	&"dash": ["%s 내달리기", &"dash"],
	&"guard": ["%s 누르고 있으면 막기, 맞기 직전이면 튕겨 낸다", &"guard"],
	&"interact": ["%s 말 걸기, 문 열기", &"interact"],
}

# --- 구역마다 첫 쉼터에서 나누는 이야기 ---
const MEET_COMMON: Dictionary = {
	1: [
		[HANUI, "형, 마을에 사람이 하나도 없어. 풍경만 혼자 울어."],
		[DANPUNG, "피난 갔겠지. 그런데 종은 누가 치는 거야?"],
		[HANUI, "바람이 그러는데, 저 소리는 바람을 부르고 있대."],
	],
	2: [
		[HANUI, "여기 길은 검로래. 일류가 되고 싶은 사람들이 걷는 길."],
		[DANPUNG, "그럼 내 길이네. 앞장서라, 꼬맹이."],
		[HANUI, "꼬맹이 아니고 하늬야. …형, 안개 속에 누가 있어. 칼이 울고 있어."],
	],
	3: [
		[HANUI, "호수에 비친 하늘에도 금이 가 있어. 하늘이 위아래로 갈라진 것 같아."],
		[DANPUNG, "건너려면 물속 사원을 지나야 한다던데."],
		[HANUI, "난 물 하나도 안 무서워! 바람이 그러는데, 물 밑에도 바람이 숨어 있대."],
	],
	4: [
		[HANUI, "노을이 안 져. 여기는 해가 멈춰 있어."],
		[DANPUNG, "성벽 위에 서 있는 것들… 사람이 아니야."],
		[HANUI, "응. 아직 경계를 서고 있대. 누가 그만 서도 된다고 말해 주길 기다린대."],
	],
	5: [
		[DANPUNG, "여기가… 천수문. 사부님이 말한 적 한 번도 없는 곳이야."],
		[HANUI, "비석이 엄청 많아. 이름이 빼곡해."],
		[DANPUNG, "…연무장 바닥의 발자국이 내 수련 걸음이랑 똑같아. 어떻게 된 거지."],
	],
	6: [
		[HANUI, "형, 이상해. 몸이 자꾸 가벼워져. 바람이 나한테 모여."],
		[DANPUNG, "손 줘. 놓치지 않게."],
		[HANUI, "…응. 꽉 잡아."],
	],
}

const MEET_CONCEPT: Dictionary = {
	HYEOLWOL: {
		1: [[HANUI, "형 팔의 검은 무늬, 아까보다 더 붉어. 아프지 않아?"]],
		2: [[DANPUNG, "벤 만큼 빨라진다. 빨라야 일류지."]],
		3: [[HANUI, "형은 베고 나면 꼭 뒤를 안 돌아보더라."]],
		4: [[DANPUNG, "끊어 내는 길이야. 망설이면 늦어."]],
		5: [[HANUI, "형 무늬가 손끝까지 왔어. 무서운 꿈 꾸는 것 같아."]],
		6: [[DANPUNG, "끝까지 벤다. 그다음은 그다음에 생각하자."]],
	},
	CHEONGRYONG: {
		1: [[HANUI, "형 팔의 푸른 물결, 만지면 시원해."]],
		2: [[DANPUNG, "흐름을 이어야 가라앉는다. 서두르면 끊겨."]],
		3: [[HANUI, "형 기운이 물이랑 닮았어. 그래서 물이 형을 안 미워해."]],
		4: [[DANPUNG, "잇는 길이야. 이어 붙이면 그만큼 묶이겠지만."]],
		5: [[HANUI, "형 물결이 차가워졌어. 걱정 있지?"]],
		6: [[DANPUNG, "갈라진 건 이으면 돼. 하늘도, 사람도."]],
	},
}

# --- 쉼터에서 하늬에게 다시 말을 걸 때 (한 줄씩 돌아가며) ---
const SHELTER_COMMON: Dictionary = {
	0: [
		"바람이 그러는데, 사부님 기침은 하늘이 아플 때마다 심해진대.",
		"형, 산 아래 가 본 적 있어? 나는 처음이야.",
	],
	1: [
		"쉬어 가, 형. 풍경이 지켜 줄 거야.",
		"낙엽이 바람을 타고 다 같은 쪽으로 날아가. 서쪽으로.",
		"너무 높아서 못 가는 데는 기억해 둬. 나중에 바람이 길을 알려 줄 거야.",
		"형은 왜 일류가 되고 싶어? …그냥? 그냥은 이유가 아니잖아.",
	],
	2: [
		"안개가 길을 먹어 버렸어. 바람한테 물어보면 알 텐데.",
		"돌무덤마다 칼이 꽂혀 있어. 다 누군가의 꿈이었대.",
		"달빛이 파래. 대나무가 울 때마다 길이 바뀌는 것 같아.",
		"형, 일류가 되면 뭐 할 거야? 그 다음엔?",
	],
	3: [
		"물속에서 바람 방울을 만들면 오래 숨 쉴 수 있어. 보여 줄까?",
		"벽화 속 용들이 다 하늘을 보고 있어. 다들 올라가고 싶었나 봐.",
		"새벽이 너무 길어. 해가 뜨다 말고 멈춘 것 같아.",
		"형이 아까 나 잡아 줬지. …고마워.",
	],
	4: [
		"병사 아저씨들이 나한테 경례했어. 왜 그런지 모르겠어.",
		"성벽은 높으면 타고 넘으면 돼. 형이라면 할 수 있어.",
		"노을이 멈춰 있으니까 그림자도 안 움직여.",
		"바람이 그러는데, 여기 사람들은 설송이라는 이름을 기다렸대. 사부님 이름이잖아.",
	],
	5: [
		"눈이 소리를 다 먹어. 형 숨소리만 들려.",
		"형, 나 무서워? …아니야, 그냥 물어본 거야.",
		"비석에 적힌 이름들, 다 사부님 제자였을까?",
		"바람이 그러는데, 하늘이 점점 더 아프대. 나 때문일까?",
	],
	6: [
		"구름이 발밑에 있어. 바람만 남았어, 형.",
		"끝나면 우리 어디 가? …형이 가는 데 갈래.",
		"하늘이 숨을 쉬어. 아주 느리게, 힘들게.",
		"형 손, 따뜻하다.",
	],
}

const SHELTER_CONCEPT: Dictionary = {
	HYEOLWOL: {
		1: ["형 칼은 빨라서 바람도 못 따라가."],
		2: ["형, 베고 나서 잠깐 멈춰 봐. 숨 쉬는 거 잊지 말고."],
		3: ["붉은 무늬가 물에 비치면 달 같아."],
		4: ["끊어 낸 건 다시 안 돌아온대. 그게 무서워, 나는."],
		5: ["형 눈이 가끔 붉어져. 그래도 형은 형이야."],
		6: ["다 베고 나면, 형은 뭐가 남아?"],
	},
	CHEONGRYONG: {
		1: ["형 숨소리 들으면 바람도 느려져."],
		2: ["형 물결이 지나간 데는 안개가 얌전해져."],
		3: ["물이 형을 따라와. 강아지 같아."],
		4: ["이어 붙인 건 안 떨어진대. 그럼 우리도?"],
		5: ["형, 이어 붙이면 그 자리에 묶인대. 괜찮아?"],
		6: ["갈라진 하늘도 형이 꿰매 줄 거지?"],
	},
}

# --- 필드에서 한 번 나오는 대화 (방의 StoryTalk가 연다) ---
const TALKS: Dictionary = {
	&"z1_bell": [
		[HANUI, "형, 바람이 그러는데 저 종은 누군가를 부르는 소리래. 아직 안 온 사람을."],
	],
	&"z1_mural": [
		[NARRATION, "사당 벽에 오래된 그림이 있다. 바람의 아이가 두 팔로 하늘을 떠받드는 그림이다."],
		[HANUI, "이 아이, 나랑 닮았다! 맨발인 것도 똑같아."],
		[DANPUNG, "그냥 그림이야. 가자."],
	],
	&"z2_graves": [
		[NARRATION, "검로 곳곳에 이름 없는 돌무덤이 서 있다. 무덤마다 녹슨 칼이 꽂혀 있다."],
		[HANUI, "형, 이 사람들도 일류가 되고 싶었대."],
		[DANPUNG, "……"],
	],
	&"z3_dive": [
		[HANUI, "먼저 간다! 물 하나도 안 무서워!"],
		[DANPUNG, "야, 꼬맹이! …바람의 아이라더니 물에서도 날아다니네."],
	],
	&"z4_gate": [
		[SOLDIER, "멈춰라. 이 길은 닫혔다. …어?"],
		[NARRATION, "병사들이 하늬를 보더니 일제히 창을 내렸다."],
		[SOLDIER, "바람의 아이시다. 길을… 길을 열어 드려야 하는데, 장군의 명이 아직…"],
	],
	&"z4_thanks": [
		[DANPUNG, "아까 바람으로 길 알려 준 거. …고맙다."],
		[HANUI, "형이 고맙다고 했다! 처음이야, 처음!"],
		[DANPUNG, "시끄러. 한 번만 말한 거야."],
	],
	&"z5_records": [
		[NARRATION, "서고의 기록. '천수문 마지막 문주 설송. 한때 천하제일검이라 불렸다.'"],
		[NARRATION, "'천개의 두 비전, 혈월과 청룡을 두고 문파가 둘로 갈렸다.'"],
		[DANPUNG, "…사부님이 문주? 천하제일검? 맨날 기침하던 그 노인이?"],
	],
	&"z6_voice": [
		[NARRATION, "계단 위에서 낯익은 목소리가 들렸다. 바람이 그 목소리를 실어 날랐다."],
		[MASTER, "…덜렁아. 거기까지 왔느냐."],
		[DANPUNG, "사부님? 사부님이 왜 여기에…!"],
	],
}

# --- 구역에 처음 들어설 때의 제목과 한 줄 ---
const ZONE_TITLES: Dictionary = {
	0: ["프롤로그", "설송암", "낙엽이 지는 날."],
	1: ["첫째 구역", "풍령촌과 낙엽 고개", "바람을 달래던 마을."],
	2: ["둘째 구역", "월죽림", "일류를 꿈꾸던 이들의 길."],
	3: ["셋째 구역", "경호 수몰 사원", "하늘이 받아 주지 않은 소원."],
	4: ["넷째 구역", "적월성", "지지 않는 노을 아래의 명령."],
	5: ["다섯째 구역", "천수문 옛터", "눈 아래 묻힌 진실."],
	6: ["마지막 구역", "천문", "계절이 사라지고 바람만 남은 곳."],
}

# --- 보스와 마주칠 때 (처음 한 번) ---
const BOSS_INTRO: Dictionary = {
	1: [
		[NARRATION, "사당 앞. 거대한 청동 종이 노인의 몸에 박혀 있었다."],
		[HANBAEK, "…거기 누구냐. 돌아온 게냐, 아가. 종을 들었구나. 길을 찾았구나."],
		[HANUI, "형, 저 할아버지 아들을 기다리고 있어. 열한 해 동안."],
		[HANBAEK, "아니로구나… 아니야. 그럼 비켜라. 종을 쳐야 한다. 그 애가 길을 잃지 않게."],
	],
	2: [
		[NARRATION, "푸른 기운을 두른 여검객이 대나무 끝에 서 있었다."],
		[DANPUNG, "…소랑 누나? 일류가 되어 오겠다던 누나가 왜…"],
		[SORANG, "단풍이구나. 너도 이 길을 걷는구나. 일류가 뭔지는 알고 쫓는 거야?"],
		[SORANG, "나는 몰랐어. 알았을 땐 이미 검이 나를 쥐고 있더라."],
	],
	3: [
		[NARRATION, "호수 밑바닥에서 반쯤 찢긴 몸의 이무기가 눈을 떴다."],
		[CHEONGYEON, "하늘의 아이여… 나를 데려가 다오. 천 년을 올랐다. 하늘은 내게 문을 열지 않았다."],
		[CHEONGYEON, "그러니 이제 하늘이 문을 열 사람을 데려오라. 그 아이를 내놓아라!"],
	],
	4: [
		[YEOMMU, "설송은 어디 있나. 그가 돌아와 이 자리를 풀어 줄 때까지 아무도 지나갈 수 없다."],
		[DANPUNG, "설송은 제 사부님입니다. 사부님은 안 오세요."],
		[YEOMMU, "물러서라는 말을 해 줄 사람이 오지 않았다. 그래서 선 채로 열한 해다."],
		[YEOMMU, "이상하지. 서 있는 건 힘들지 않은데, 기다리는 건 이렇게도 힘들다. 군기를 세워라!"],
	],
	5: [
		[NARRATION, "비석 한가운데서 한 사람이 걸어 나왔다. 몸의 왼쪽은 검고 붉었고, 오른쪽은 푸르고 초록이었다."],
		[MUKSEOL, "선택하지 못한 자의 꼴이 이거다, 사제. 너는 골랐으니 값을 치를 일만 남았지."],
		[MUKSEOL, "…네 사부는 네게 그 아이를 지키라고 했겠지. 아니다. 너는 그 아이를 하늘에 바치러 가는 중이다."],
		[DANPUNG, "거짓말…!"],
		[MUKSEOL, "고르지 못하면 이렇게 갈라진다. 고르면 이렇게 값을 치른다. 어느 쪽이 나은지는 나도 모른다."],
	],
	6: [
		[NARRATION, "부서진 문 앞에 빈 갑주가 서 있었다. 하늘에서 늘어진 금빛 사슬이 갑주를 붙들고 있었다."],
		[CHEONGWAN, "천개를… 지킨다. 지나가는 자는… 없다."],
		[HANUI, "형, 저 갑옷 안에는 아무도 없어. 임무만 남았어."],
	],
	# 최종: 천문 꼭대기, 설송의 고백 뒤에 천공이 깨어난다
	7: [
		[NARRATION, "천문 맨 꼭대기. 금에 반쯤 묻힌 설송이 두 사람을 맞았다. 몸에는 금빛 균열이 번져 있었다."],
		[MASTER, "열한 해 전, 하늘이 갓 태어난 이 아이를 삼키려 했다. 천개는 낡았고, 새 하늘의 씨앗인 이 아이를 품어 제 수명을 이으려 했지."],
		[MASTER, "아이가 하늘에 빨려 올라가는 걸 보고… 나는 칼을 뽑았다."],
		[MASTER, "하늘에 금을 낸 사람이 나다. 마물이 쏟아지고 사람이 죽은 건 모두 아이 하나를 놓지 못한 늙은이 때문이다. 변명하지 않겠다."],
		[MASTER, "그래서 너를 보냈다. 내가 깬 세상의 값은 아직 깨끗한 네 손이 치러야 한다고 생각했다. …비겁했다. 미안하다, 덜렁아."],
		[DANPUNG, "그걸… 그걸 이제야 말해요? 저한테 세상을 보여 주라면서! 다 알고 보낸 거잖아요!"],
		[NARRATION, "그러나 설송의 손을 먼저 잡은 건 하늬였다."],
		[HANUI, "바람이 그러는데, 나 때문에 하늘이 아픈 거라면, 내가 하고 싶어."],
		[MASTER, "덜렁아, 내가 가르친 검 중에 가장 못 가르친 건 이거다. 지켜야 할 것을 지키려다 지킬 것을 놓치는 법."],
		[NARRATION, "하늘의 금빛 균열이 눈동자처럼 열렸다. 사방의 구름이 얼굴 없는 손이 되어 내려왔다."],
		[CHEONGONG, "나는 그 아이를 삼키려 한 적이 없다. 품으려 했을 뿐이다. 나는 곧 사라진다."],
		[CHEONGONG, "그러니 마지막으로 내 안에서 새 하늘이 자라게 해 다오. 그러면 세상도 사라지지 않는다."],
		[DANPUNG, "일류가 뭔지 이제 알겠어요. 가장 센 사람이 아니라, 끝까지 뭘 위해 베는지 아는 사람이에요."],
	],
}

## 최종전 2페이즈가 시작될 때: 설송이 마지막 힘으로 길을 연다
const FINAL_PHASE2: Array = [
	[MASTER, "덜렁아, 가거라! 이 손들은 내가 붙든다!"],
]
## 최종전 3페이즈: 천공이 하늬를 끌어당긴다
const FINAL_PHASE3: Array = [
	[HANUI, "형, 하늘이 나를 불러…! 손 놓지 마!"],
]

# --- 보스를 쓰러뜨린 뒤의 장면 (GDD 2.5: 컨셉마다 다르다) ---
## "before"(공통) → 컨셉 대사 → "after"(공통, 하늬의 새 바람과 다음 길) 순서로 흐른다.
const AFTER_BOSS: Dictionary = {
	1: {
		"before": [],
		HYEOLWOL: [
			[NARRATION, "종이 둘로 갈라지며 소리가 멎었다."],
			[HANBAEK, "이제야 조용하군. 고맙네."],
			[NARRATION, "정적 속에서 풍경 하나가 울렸다."],
		],
		CHEONGRYONG: [
			[NARRATION, "단풍의 기운이 종소리의 박자를 따라 흘렀다. 마지막으로 종이 한 번 울렸다."],
			[HANBAEK, "…돌아왔구나."],
			[NARRATION, "한백이 눈을 감았다."],
		],
		"after": [
			[HANUI, "형, 이상해. 바람 소리가 들려. 벽 너머에서도, 땅 밑에서도."],
			[HANUI, "바람이 그러는데, 숨은 길이 있대. 내가 알려 줄게!"],
		],
	},
	2: {
		"before": [],
		HYEOLWOL: [
			[SORANG, "네 검이 나보다 빠르구나. 부끄럽지 않게 가라."],
			[NARRATION, "소랑은 안개가 되었다."],
		],
		CHEONGRYONG: [
			[NARRATION, "소랑이 검을 내려놓았다."],
			[SORANG, "…쉬어도 되는구나."],
			[NARRATION, "소랑은 대나무 바람 속에 누웠다."],
		],
		"after": [
			[NARRATION, "소랑의 검 손잡이 끝에 '설(雪)' 자가 새겨져 있었다."],
			[DANPUNG, "사부님이 준 검이잖아. …사부님이 왜?"],
			[HANUI, "형, 안개가 말을 해. 어느 쪽이 길인지 바람이 알려 줘. 이제 안개도 무섭지 않아."],
		],
	},
	3: {
		"before": [],
		HYEOLWOL: [
			[NARRATION, "이무기의 몸이 물이 되어 흩어졌다. 마지막 눈빛은 하늘을 향해 있었다."],
			[DANPUNG, "…베어서라도 끝내 주길 바랐던 거야."],
		],
		CHEONGRYONG: [
			[NARRATION, "청룡의 기운이 이무기의 몸과 울렸다. 이무기는 푸른 빛줄기가 되어 하늘로 오르다 금 앞에서 멈췄다."],
			[CHEONGYEON, "그때… 다시 오겠다."],
			[NARRATION, "이무기는 잠들었다."],
		],
		"after": [
			[HANUI, "형, 봐! 물속에서 바람 방울을 만들었어. 이거 머금으면 오래 숨 쉴 수 있어!"],
			[DANPUNG, "승천은 하늘이 열려야 한다고 했지. 하늘이… 닫혀 있어서 못 오른 거였어."],
		],
	},
	4: {
		"before": [
			[YEOMMU, "설송이 돌아올 줄 알았다. 그날 그가 하늘에 칼을 댔을 때…"],
			[NARRATION, "그 말은 금빛 기운에 끊겼다."],
		],
		HYEOLWOL: [
			[NARRATION, "단풍이 군기를 베어 냈다. 명령이 끊기자 염무가 웃었다."],
			[YEOMMU, "설송에게 전하게. 내 몫은 끝냈다고."],
		],
		CHEONGRYONG: [
			[NARRATION, "단풍이 설송의 매듭 노리개를 들어 보였다. 병사들이 한 명씩 푸른 불꽃이 되어 바람을 타고 올라갔다."],
			[NARRATION, "염무가 마지막으로 경례했다."],
		],
		"after": [
			[HANUI, "병사 아저씨들이 내 곁에 바람으로 남았어. 높은 데로 올라가는 계단을 놓아 준대!"],
			[DANPUNG, "…사부님이 하늘에 칼을 댔다고? 무슨 소리야."],
		],
	},
	5: {
		"before": [],
		HYEOLWOL: [
			[NARRATION, "단풍의 검이 묵설의 푸른 반쪽을 끊었다."],
			[MUKSEOL, "…그래, 끊는 길이 더 쉬웠을지도 모르지."],
		],
		CHEONGRYONG: [
			[NARRATION, "단풍의 물결이 묵설의 붉은 반쪽을 가라앉혔다."],
			[MUKSEOL, "…이어 붙이는 길이 더 쉬웠을지도 모르지."],
		],
		"after": [
			[NARRATION, "단풍은 하늬를 돌아보지 못했다. 하늬는 그 시선을 알아챘다."],
			[HANUI, "형, 나 무서운 사람이야?"],
			[DANPUNG, "…아니."],
			[NARRATION, "대답까지 잠깐 걸렸다는 걸, 둘 다 알았다."],
			[HANUI, "…괜찮아. 형이 망설인 건, 형이 나를 싫어해서가 아니라 내가 소중해서잖아."],
			[NARRATION, "문주실 벽에 낡은 그림이 있었다. 아기를 안은 사람이 하늘을 향해 칼을 들고 있었다. 얼굴은 지워져 있었다."],
			[NARRATION, "탁자 위에는 천문으로 가는 마지막 길의 지도와 설송의 매듭 하나가 놓여 있었다."],
		],
	},
	6: {
		"before": [],
		HYEOLWOL: [
			[NARRATION, "사슬이 끊어지고 갑주가 무너졌다."],
			[CHEONGWAN, "천 년을… 지켰다."],
			[NARRATION, "빈 갑주 안에서 오래된 바람이 빠져나갔다."],
		],
		CHEONGRYONG: [
			[CHEONGWAN, "…그래, 이어도 되는 것이었나."],
			[NARRATION, "갑주가 가라앉고, 사슬은 푸른 실이 되어 문까지 이어지는 길이 되었다."],
		],
		"after": [
			[HANUI, "형, 위에서 누가 하늘을 붙들고 있어. 아주 오래, 혼자서."],
		],
	},
}

# --- 보스와 싸우는 동안 하늬의 신호 (GDD 3.5) ---
const CUES: PackedStringArray = ["지금!", "형, 지금이야!", "바람이 멎었어!"]
## 보스마다 하늬가 처음에 한 번 일러 주는 말
const BOSS_HINTS: Dictionary = {
	1: "종이 울린 다음에 틈이 있어! 박자를 세!",
	2: "저 누나 칼, 울고 있어! 우는 쪽이 진짜야!",
	3: "머리야! 머리를 노려!",
	4: "깃발이야! 장군님 말고 깃발!",
	5: "빛나는 쪽을 봐! 지금 쓰는 검이 바뀌어!",
	6: "사슬! 하늘에 매달린 사슬을 쳐!",
	7: "번개가 떨어질 자리, 바람이 먼저 알려 줘!",
}
## 싸우는 동안 보스의 규칙이 드러날 때 하늬가 외치는 말 (Boss.hint)
const MECHANIC_CUES: Dictionary = {
	&"beat": "파동이야! 뛰어서 넘어!",
	&"mirage": "칼이 우는 쪽이 진짜야!",
	&"pull": "물살이 당겨! 버텨!",
	&"flag": "칼이 튕겨! 깃발을 쳐!",
	&"stance_red": "붉은 쪽이 빛나! 빠르게 파고들 거야!",
	&"stance_blue": "푸른 쪽이 빛나! 크게 휘두를 거야!",
	&"chains": "사슬이야! 사슬을 쳐!",
	&"exposed": "갑주가 열렸어! 지금!",
	&"lightning": "번개가 떨어질 자리야, 피해!",
}

# --- 구역마다 선 옛 비석과 기록 ---
## 길을 막는 것들의 안내 (block_lines)
const BLOCK_BOSS: Array = [[NARRATION, "붉은 봉인이 붙은 쇠살 문이다. 이 구역의 보스를 쓰러뜨리면 봉인이 풀려 열린다."]]
const BLOCK_LEVER: Array = [[NARRATION, "쇠살 문이 닫혀 있다. 가까운 곳의 지렛대를 당기면 열린다. 지렛대 앞에서 W를 누르면 당긴다."]]
const BLOCK_NEVER: Array = [[NARRATION, "이쪽에서는 열리지 않는 문이다. 길을 돌아 반대편에서 열어야 한다."]]
const BLOCK_FOG: Array = [[NARRATION, "짙은 안개가 길을 삼켰다. 2구역 월죽림의 보스를 쓰러뜨리면 하늬가 안개 길을 열어 준다."]]
const BLOCK_CHOSEN: Array = [[NARRATION, "설송암을 떠나는 문이다. 설송이 내민 비급을 한 권 골라야 열린다. 설송 곁에서 부탁을 듣자."]]
const BLOCK_CHOSEN_EARLY: Array = [[NARRATION, "설송암을 떠나는 문이다. 비급을 골라야 열린다. 먼저 안쪽으로 걸어가 하늬와 설송을 만나자."]]

const LORE: Dictionary = {
	0: [
		[STONE, "설송암. 늙은 소나무 한 그루와 낡은 암자. 위쪽 바람집에는 아무도 들어가지 못한다."],
	],
	1: [
		[STONE, "풍령촌. 대대로 바람을 달래는 마을. 처마마다 풍경을 달아 바람이 쉬어 가게 했다."],
		[STONE, "종지기는 아침저녁으로 종을 쳐 바람에게 길을 알렸다."],
		[STONE, "바람의 아이가 하늘을 떠받든다. 아이가 웃으면 하늘이 맑고, 아이가 울면 하늘이 운다."],
	],
	2: [
		[STONE, "검로(劍路). 일류를 꿈꾸는 자는 이 길을 걷는다."],
		[STONE, "끝까지 걸은 자는 이름을 얻고, 걷다 쓰러진 자는 이름 없는 돌 아래 눕는다."],
		[STONE, "묻노니, 그대는 무엇을 위해 검을 드는가."],
	],
	3: [
		[STONE, "승천사(昇天寺). 용의 승천을 빌던 절이다."],
		[STONE, "청룡이 되려는 이무기는 하늘이 받아 줄 때에만 오른다."],
		[STONE, "하늘이 닫힌 날에는 아무것도 오르지 못한다. 천 년의 소원이라 해도."],
	],
	4: [
		[STONE, "적월성 군령. 설송이 올 때까지 누구도 지나가게 하지 마라. — 장군 염무"],
		[STONE, "그날 마물의 대군이 성을 덮었다. 성문은 끝내 열리지 않았고, 성 안에 산 사람은 남지 않았다."],
	],
	5: [
		[STONE, "천수문(天守門). 천개를 지키는 검문. 대대로 문주가 하늘의 상태를 살폈다."],
		[STONE, "천개의 두 비전, 혈월과 청룡. 끊는 기와 잇는 기는 한 몸에서 서로를 밀어낸다. 둘을 모두 새긴 자는 몸이 둘로 갈라진다."],
		[STONE, "마지막 문주 설송, 첫 제자 묵설과 갈라서다. 그해 문파가 무너졌다."],
	],
	6: [
		[STONE, "천 년 전, 선인들이 세상을 지키려 하늘을 덮었다. 사람들은 그 뚜껑을 하늘이라 불렀다."],
		[STONE, "뚜껑은 낡는다. 낡은 하늘은 새 하늘의 씨앗을 품어 숨을 잇는다."],
		[STONE, "씨앗은 바람의 심장. 바람이 모이는 곳에 씨앗이 있다."],
	],
}

# --- 다시 찾았을 때 (GDD 2.6) ---
## 그 보스를 쓰러뜨린 뒤에만 나타난다. son은 5구역 보스 뒤 풍령촌에 돌아온 한백의 아들이다.
const REVISIT: Dictionary = {
	&"stele": {
		"boss": 2,
		"lines": [
			[NARRATION, "소랑이 쓰러진 자리에 작은 석비가 서 있다. 누군가 '일류 검사 소랑'이라 새겨 두었다."],
			[HANUI, "형 이름도 옆에 새길래?"],
			[DANPUNG, "…아니. 아직은."],
			[NARRATION, "단풍은 그 옆에 자기 이름을 새기지 않고 돌아섰다."],
		],
	},
	&"scale": {
		"boss": 3,
		"lines": [
			[NARRATION, "호수 위에 푸른 비늘 한 장이 떠 있다. 하늬가 그것을 주워 단풍에게 건넸다."],
			[HANUI, "이무기 아저씨가 길 열어 줘서 고맙대."],
		],
	},
	&"flag": {
		"boss": 4,
		"lines": [
			[NARRATION, "성벽 위에는 더 이상 병사가 없다. 깃발 하나만 노을 없는 하늘 아래 조용히 흔들린다."],
		],
	},
	&"son": {
		"boss": 5,
		"lines": [
			[NARRATION, "종탑 앞에 낯선 사내가 서 있었다. 열한 해 만에 피난길에서 돌아온 종지기의 아들이었다."],
			[SON, "아버지는… 끝까지 종을 치셨다고요."],
			[DANPUNG, "네. 마지막에 하신 말씀을 전해 드릴게요."],
		],
		HYEOLWOL: [
			[DANPUNG, "\"이제야 조용하군. 고맙네.\" …그렇게 말씀하셨어요."],
			[SON, "조용해지셨다니, 다행입니다. 아버지는 평생 시끄러운 종 곁에 계셨으니까요."],
		],
		CHEONGRYONG: [
			[DANPUNG, "\"돌아왔구나.\" …그렇게 말씀하셨어요."],
			[SON, "…늦었지만, 돌아왔다고 말씀드릴 수 있어서 다행입니다."],
		],
	},
}

# --- 결말 (최종 보스 뒤, GDD 2.8) ---
const ENDING_RIFT: Array = [
	[NARRATION, "천공의 눈동자가 하늬를 향해 열렸다. 하늘 전체가 한 아이를 끌어당겼다."],
	[HANUI, "형…!"],
]

const ENDING: Dictionary = {
	HYEOLWOL: {
		"title": "단천(斷天) — 끊어진 하늘",
		"before": [
			[NARRATION, "단풍의 몸에 새겨진 검은 문양이 붉게 달아올랐다. 하늘이 붉은 달빛으로 물들었다."],
			[DANPUNG, "벤 것은 돌아오지 않는다. …그래도, 벤다."],
		],
		"prompt": "%s  월단(月斷)",
		"after": [
			[NARRATION, "하늘 전체를 가로지르는 단 한 번의 검. 열한 해 전 설송이 낸 상처가 이번에는 끝까지 깨끗하게 갈라졌다."],
			[CHEONGONG, "…그래. 끊는 자도 하늘을 이을 수 있었다면."],
			[NARRATION, "낡은 천개가 금빛 가루가 되어 눈처럼 내렸다. 그 아래로 뚜껑 없는, 끝을 알 수 없는 푸른 하늘이 열렸다."],
			[NARRATION, "멀리 호수 쪽에서 푸른 빛줄기 하나가 새 하늘로 곧게 올라갔다."],
			[MASTER, "잘 베었구나. 내 칼이 못 끝낸 걸…"],
			[NARRATION, "설송은 단풍의 손에 낡은 열쇠 하나를 쥐여 주었다. 바람집의 열쇠였다. 그리고 눈을 감았다."],
			[NARRATION, "바람의 심장이 세상 전체로 흩어졌다. 하늬는 쓰러지지 않았다. 다만 눈을 깜빡이며 단풍을 올려다보았다."],
			[HANUI, "…아저씨는 누구예요?"],
		],
		"epilogue": [
			[NARRATION, "하늬는 살아 있었다. 바람을 읽던 힘도, 여정의 기억도, 단풍의 이름도 남지 않았다."],
			[DANPUNG, "벤 것은 돌아오지 않는다. …이런 뜻이었구나."],
			[NARRATION, "단풍은 하늬를 풍령촌으로 데려갔다. 돌아온 종지기의 아들이 아이를 맡겠다고 했다."],
			[HANUI, "안녕하세요. …처음 뵙겠습니다."],
			[NARRATION, "단풍의 팔에 새겨진 문양은 끝내 지워지지 않았다. 곁에 오래 머물면 아이가 자꾸 자신을 보게 된다는 걸 알기에, 단풍은 마을을 떠났다."],
			[NARRATION, "세상은 그를 하늘을 벤 검사라 불렀다. 천하제일의 이름이었다. 그 이름을 듣는 그의 얼굴은 하나도 기쁘지 않았다."],
			[NARRATION, "몇 해가 지났다. 새 하늘 아래 풍령촌의 풍경이 다시 우는 가을."],
			[NARRATION, "단풍나무 아래에서 한 소년이 웃으며 뛰논다. 멀리 붉은 달 아래, 낡은 검 한 자루를 멘 검객이 그 모습을 바라보다 돌아선다."],
			[NARRATION, "소년의 손바닥에 낙엽 한 장이 내려앉는다. 이유도 모른 채, 소년은 한참 동안 그 자리에 서 있다."],
		],
		"closing": "— 단풍은 일류 검사가 되었다. 일류가 무엇인지는 끝내 말하지 않았다. —",
	},
	CHEONGRYONG: {
		"title": "보천(補天) — 이어 붙인 하늘",
		"before": [
			[NARRATION, "단풍의 몸에 새겨진 푸른 문양이 물결처럼 번졌다. 하늘이 청록의 빛으로 물들었다."],
			[DANPUNG, "흐름은 이어야 가라앉는다. …이어 보자, 하늘아."],
		],
		"prompt": "%s  길게 눌러 용봉(龍縫)",
		"after": [
			[NARRATION, "벌어진 금을 용의 비늘 같은 푸른 실로 한 땀씩 꿰어 갔다. 천공은 마지막 순간 거부하지 않고 조용히 몸을 맡겼다."],
			[CHEONGONG, "…이어도 되겠느냐."],
			[NARRATION, "실을 꿰려면 바늘귀가 필요했다. 하늬가 단풍의 손을 놓고 금 앞으로 나섰다."],
			[HANUI, "무서워. 근데 바람이 되면 어디든 갈 수 있대. 형 어깨에도."],
			[NARRATION, "하늬의 몸이 바람으로 풀려 금 사이를 지나며 하늘을 이어 붙였다. 하늘은 닫혔고, 마물은 기운을 잃고 잠들었다."],
			[NARRATION, "설송은 마지막 숨으로 첫 번째 매듭이 되었다. 그는 하늬를 한 번 안아 주고, 단풍을 보았다."],
			[MASTER, "하늘이… 참 조용하구나."],
			[NARRATION, "설송은 눈 속의 소나무처럼 선 채로 흰 빛이 되어 사라졌다."],
		],
		"epilogue": [
			[NARRATION, "이어 붙인 것에 묶인다. 하늘의 매듭은 꿰어 준 이의 기운으로 이어진다."],
			[NARRATION, "단풍은 천문 아래의 작은 암자 봉천암에 남아 하늘을 지키는 이가 되었다. 더는 먼 길을 떠날 수 없었다."],
			[NARRATION, "이어 붙은 하늘이 숨을 쉬기 시작하자, 하늬바람이 푸른 비늘 한 장을 감싸 천천히 위로 실어 올렸다."],
			[NARRATION, "하늬는 사라지지 않았다. 바람이 불 때마다 풍경이 울리고 대숲이 소리를 냈다. 세상 어디에나 있고, 그럼에도 만질 수 없었다."],
			[NARRATION, "몇 해가 지났다. 단풍 든 가을, 암자 앞마당에서 한 사내가 검을 닦는다."],
			[NARRATION, "하늬바람이 불어와 붉은 잎 한 장이 그의 어깨에 내려앉는다. 사내는 돌아보지 않고 웃는다."],
			[DANPUNG, "왔냐."],
			[NARRATION, "바람이 한 번 더 지나가며, 풍경이 작게 울렸다."],
		],
		"closing": "— 단풍은 일류 검사가 되지 못했다. 다만 하늘을 지키는 사람이 되었다. —",
	},
}

const CREDITS: PackedStringArray = [
	"월하단풍",
	"",
	"기획 · 설계 · 개발",
	"월하단풍 제작팀",
	"",
	"이야기",
	"월하단풍 스토리 기획서",
	"",
	"엔진",
	"Godot Engine",
	"",
	"글꼴",
	"Noto Serif KR (SIL Open Font License)",
	"",
	"그림과 소리",
	"코드로 그리고 합성한 그림, 음악, 효과음",
	"",
	"",
	"끝까지 함께해 주셔서 고맙습니다.",
]


## 구역 첫 만남: 공통 대사 뒤에 컨셉 대사가 이어진다.
static func meeting(zone: int, concept: StringName) -> Array:
	var lines: Array = []
	lines.append_array(MEET_COMMON.get(zone, []))
	lines.append_array(MEET_CONCEPT.get(concept, {}).get(zone, []))
	return lines


## 쉼터에서 다시 말을 걸면 공통 대사와 컨셉 대사를 돌아가며 한 줄씩 한다.
static func shelter_line(zone: int, concept: StringName, turn: int) -> Array:
	var pool: Array = []
	pool.append_array(SHELTER_COMMON.get(zone, []))
	pool.append_array(SHELTER_CONCEPT.get(concept, {}).get(zone, []))
	if pool.is_empty():
		return []
	return [[HANUI, pool[posmod(turn, pool.size())]]]


static func ending(concept: StringName) -> Dictionary:
	return ENDING.get(concept, ENDING[HYEOLWOL])


static func boss_intro(zone: int) -> Array:
	return BOSS_INTRO.get(zone, [])


## 보스 뒤 장면: 공통 앞 대사, 컨셉 대사, 공통 뒤 대사 순서. 최종 보스 뒤에는 결말이 이어지므로 없다.
static func after_boss(zone: int, concept: StringName) -> Array:
	if not AFTER_BOSS.has(zone):
		return []
	var scene: Dictionary = AFTER_BOSS[zone]
	var lines: Array = []
	lines.append_array(scene.get("before", []))
	lines.append_array(scene.get(concept, scene.get(HYEOLWOL, [])))
	lines.append_array(scene.get("after", []))
	return lines


static func lore(zone: int) -> Array:
	return LORE.get(zone, [])


## 길을 막는 것 앞에서 W를 누르면 나오는 안내 (GDD 3.3). 지금 막고 있지 않으면 빈 목록이다.
## blocker는 Gate나 FogWall이다. 글은 지금 상태(비급을 골랐는지, 하늬를 만났는지)에 맞춘다.
static func block_lines(blocker: Node) -> Array:
	if blocker is FogWall:
		return [] if GameState.has_ability(GameState.ABILITY_FOG_PATH) else BLOCK_FOG
	if not blocker is Gate or (blocker as Gate).is_open:
		return []
	match (blocker as Gate).opens:
		Gate.Opens.BOSS:
			return BLOCK_BOSS
		Gate.Opens.LEVER:
			return BLOCK_LEVER
		Gate.Opens.NEVER:
			return BLOCK_NEVER
		Gate.Opens.CHOSEN:
			var met: bool = SaveManager.data != null and SaveManager.data.has_seen(SEEN_BEAT % "wind_house")
			return BLOCK_CHOSEN if met else BLOCK_CHOSEN_EARLY
	return []


## 비급을 고른 뒤 장면
static func chosen(concept: StringName) -> Array:
	return CHOSEN.get(concept, CHOSEN[HYEOLWOL])


## 다시 찾았을 때 장면: 공통 대사 뒤에 컨셉 대사가 있으면 잇는다.
static func revisit(key: StringName, concept: StringName) -> Array:
	var scene: Dictionary = REVISIT.get(key, {})
	var lines: Array = []
	lines.append_array(scene.get("lines", []))
	lines.append_array(scene.get(concept, []))
	return lines


## 다시 찾았을 때 장면이 나타나려면 쓰러뜨려야 하는 보스
static func revisit_boss(key: StringName) -> int:
	return int(REVISIT.get(key, {}).get("boss", 0))


static func talk(key: StringName) -> Array:
	return TALKS.get(key, [])


static func beat(key: StringName) -> Array:
	return BEATS.get(key, [])
