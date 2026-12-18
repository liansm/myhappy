extends "res://World/Craft.gd"

const Look=preload("res://Characters/Look.gd")
const HAIR_KEYS=["32365e","30365d","363a67","424574","393b68","454779","414576","67699b","545987"]
const BANG_TIPS=[-.05,.012,.032,.012,-.024,.024,.043,.011,-.037]
var style=Look.read({})
var face
var cheeks=[]
var side_locks=[]
var wisps=[]
var face_shape=[]
var skin_mesh
var beauty_star
var freckles
var eyelid_scale=1.
var eye_slant=.0
var brow_slant=.0

const SKIN="ffe0cd"
const WHITE="fdf1da"
const KNIT="e6d5bf"
const BLUE="465b9c"
const DARK="252445"
const HAIR="32365e"
const GOLD="e9ad56"
var hips
var chest
var head
var legs=[]
var arms=[]
var fringe=[]
var eyes=[]
var resting=false
var lashes=[]
var brows=[]
var ribbons=[]
var clip
var mouth
var lap
var skirt
var spark
var glow
var light
var hair_tail
var phase=0.0
var clock=0.0
var lean=0.0
var movement=0.0
var initialized=false
var outfit = 0
var scarf
var satchel
var rig=preload("res://Characters/HumanoidRig.gd").new()
const WAVE_SECONDS=2.4
const NOD_SECONDS=1.1
var gesture=""
var gesture_time=0.


func _ready():
	hips=joint(self,Vector3(0,.90,0),"Pelvis")
	chest=joint(hips,Vector3.ZERO,"Spine")
	head=joint(chest,Vector3(0,.641,.012),"Head")
	build_costume()
	build_accessories()
	build_head()
	for side in [-1,1]:limbs(side)
	spark=joint(chest,Vector3(0,.215,.36),"WishingStar")
	star(spark,Vector3.ZERO,.079,"*ffad26")
	star(spark,Vector3(0,0,.019),.05,"*fff7ac")
	add_halo(spark)
	glow=lamp(spark,Vector3(0,.055,.03),"ffbd64",.24,.86)
	light=lamp(chest,Vector3(.17,.68,.59),"ffe3c3",.25,1.6)
	for group in [head,chest,skirt,lap,hair_tail]:batch(group)
	apply_look(style)
	add_child(rig)
	rig.build(self)
	initialized=true
	pose(.0,.0,.0,.0,.0)

func build_costume():
	cyl(chest,Vector3(0,.475,0),.21,.068,SKIN,.055)
	form(chest,Vector3.ZERO,[[.283,.131,.094],[.36,.14,.081],[.444,.066,.059]],BLUE)
	lap=joint(hips,Vector3.ZERO,"DrapedSkirt")
	form(lap,Vector3.ZERO,[[-.22,.001,.01,.24],[-.216,.28,.37,.20],[-.191,.292,.37,.20],[-.113,.265,.366,.195],[.043,.23,.344,.194],[.115,.185,.30,.17],[.122,.166,.22,.14],[.124,.12,.15,.12],[.125,.001,.01,.08]],"43569c",80,16,.03)
	form(lap,Vector3.ZERO,[[-.19,.296,.375,.20],[-.179,.293,.375,.20]],"ddd7d1",80,16,.03)
	skirt=joint(hips,Vector3(0,.043,0),"PleatedSkirt")
	form(skirt,Vector3.ZERO,[[-.467,.298,.239],[-.451,.305,.247],[-.32,.271,.217],[-.11,.16,.112],[.018,.136,.095]],"405396",96,16,.037)
	for h in [-.446,-.422]:
		form(skirt,Vector3.ZERO,[[h,.308+(h+.446)*-0.25,.25+(h+.446)*-0.25],[h+.008,.306+(h+.446)*-0.25,.248+(h+.446)*-0.25]],"e2dfdd",96,16,.037)
	form(chest,Vector3.ZERO,[[-.066,.179,.139],[-.056,.195,.142],[.035,.192,.144],[.10,.175,.135],[.203,.162,.113],[.3,.196,.147,.007],[.38,.204,.122],[.418,.151,.096],[.44,.079,.068]],WHITE,60,20,.013)
	form(chest,Vector3.ZERO,[[-.083,.228,.20],[-.035,.206,.168],[.013,.199,.148]],KNIT,88,40,.021)
	for side in [-1,1]:
		var s=float(side)
		stem(chest,Vector3(0,.23,.139),Vector3(.115*s,.417,.064),.023,KNIT,.042)
		ball(chest,Vector3(s*.079,.355,.15),Vector3(.080,.051,.029),"536eb6",20).rotation.z=.28*s
		box(chest,Vector3(s*.043,.276,.162),Vector3(.049,.128,.012),BLUE).rotation.z=s*.35
		for i in 13:
			ball(chest,Vector3((.108+.009*sin(i*1.46))*s,.042+.021*i,.105+.024*maxf(0,i-7)/5),Vector3(.010,.016,.009),"ecdec5",8).rotation.z=s*.4*cos(i*1.4)
	ball(chest,Vector3(0,.352,.168),Vector3(.036,.038,.024),DARK)
	star(chest,Vector3(0,.352,.195),.028,"*ffe194")
	for i in 3:ball(chest,Vector3(0,.036+i*.074,.146-i*.012),Vector3(.014,.014,.006),GOLD,12)

# Reuse the clothing surfaces on the skinned body, including the seated skirt.
const FABRICS = [WHITE, KNIT, BLUE, "536eb6", "405396", "43569c", "673e3d", "83584c"]
const PALETTES = [
	FABRICS,
	["9ac7b0", "6da790", "f8d795", "fbe2a5", "2f6861", "346b64", "623e30", "94694e"],
	["d16a73", "ab4b60", "ffdcb8", "ffe7c3", "633554", "703a56", "523441", "95516a"]
]

func build_accessories():
	scarf=joint(chest,Vector3.ZERO,"Scarf")
	form(scarf,Vector3.ZERO,[[.353,.134,.15,.016],[.38,.148,.168,.019],[.442,.126,.145,.006],[.463,.085,.10,.0]],"ffe1a3",40)
	for i in 2:
		var end=box(scarf,Vector3(.066+i*.034,.257+i*.03,.172),Vector3(.066,.235,.028),"f0b66c" if i==0 else "ffdb91")
		end.rotation.z=.19+i*.19
	satchel=joint(chest,Vector3.ZERO,"Satchel")
	stem(satchel,Vector3(-.144,.382,.062),Vector3(-.064,.302,.185),.013,"854052")
	stem(satchel,Vector3(-.064,.302,.185),Vector3(.143,.046,.157),.013,"854052")
	ball(satchel,Vector3(.128,.035,.164),Vector3(.102,.087,.045),"854052",24)
	ball(satchel,Vector3(.128,.069,.191),Vector3(.097,.056,.025),"b35855",24)
	star(satchel,Vector3(.128,.058,.215),.029,"*ffdc91")
	for item in [scarf,satchel]:batch(item)
	apply_outfit(0)

func apply_outfit(index: int):
	outfit = index
	for i in FABRICS.size():
		mat(FABRICS[i]).albedo_color = Color(PALETTES[index][i])
	scarf.visible = index == 1
	satchel.visible = index == 2

func limbs(s):
	var upper=joint(hips,Vector3(.094*s,0,0),"Thigh")
	var shin=joint(upper,Vector3(0,-.41,0),"Knee")
	var foot=joint(shin,Vector3(0,-.397,0),"Ankle")
	legs.append([upper,shin,foot])
	form(upper,Vector3.ZERO,[[-.423,.061,.064],[-.324,.069,.076],[-.105,.09,.097],[.021,.081,.083]],"353351",20)
	ball(shin,Vector3.ZERO,Vector3(.062,.07,.069),"353351")
	form(shin,Vector3.ZERO,[[-.417,.045,.049],[-.33,.044,.051],[-.15,.069,.071,-.012],[-.052,.060,.062],[.01,.062,.064]],"353351",20)
	cyl(shin,Vector3(0,-.316,0),.084,.055,WHITE,.056)
	cyl(shin,Vector3(0,-.286,0),.02,.057,KNIT)
	form(foot,Vector3.ZERO,[[-.09,.074,.142,.05],[-.069,.076,.144,.05],[-.026,.073,.134,.049],[0,.068,.11,.022],[.055,.060,.064,-.006]],"673e3d",28)
	ball(foot,Vector3(0,-.077,.05),Vector3(.079,.024,.145),"372941")
	cyl(foot,Vector3(0,.045,0),.024,.069,"83584c")
	ball(foot,Vector3(.069*s,.021,0),.013,GOLD)
	var shoulder=joint(chest,Vector3(.192*s,.355,.0),"Shoulder")
	var elbow=joint(shoulder,Vector3(0,-.26,0),"Elbow")
	var hand=joint(elbow,Vector3(0,-.225,0),"Wrist")
	arms.append([shoulder,elbow,hand])
	ball(shoulder,Vector3.ZERO,Vector3(.083,.078,.088),WHITE,20)
	form(shoulder,Vector3.ZERO,[[-.274,.082,.083],[-.225,.09,.089],[-.08,.084,.087],[.018,.079,.084]],WHITE,32,12,.018)
	ball(elbow,Vector3.ZERO,Vector3(.085,.084,.086),WHITE,20)
	form(elbow,Vector3.ZERO,[[-.201,.068,.069],[-.185,.089,.087],[-.149,.097,.093],[-.106,.087,.088],[-.085,.094,.091],[0,.086,.087]],WHITE,36,12,.022)
	form(elbow,Vector3.ZERO,[[-.237,.054,.055],[-.221,.063,.064],[-.184,.072,.074]],KNIT,40,18,.043)
	ball(hand,Vector3(0,-.042,0),Vector3(.036,.065,.05),SKIN)
	for i in 4: ball(hand,Vector3(.009*s,-.086+abs(i-1.5)*.007,(i-1.5)*.020),Vector3(.018,.035,.012),SKIN,10)
	ball(hand,Vector3(-s*.024,-.032,.034),Vector3(.022,.031,.024),SKIN)
	for part in [upper,shin,foot,shoulder,elbow,hand]:batch(part)

func build_head():
	face=joint(head,Vector3.ZERO,"Face")
	freckles=joint(face,Vector3.ZERO,"Freckles")
	beauty_star=joint(face,Vector3(-.123,-.102,.165),"CheekStar")
	beauty_star.rotation=Vector3(.18,-.55,-.12)
	star(beauty_star,Vector3.ZERO,.021,"*ffbd42")
	star(beauty_star,Vector3(.023,.01,.001),.008,"*ffda7b")
	build_skin()
	for side in [-1,1]:
		var s=float(side)
		ball(head,Vector3(.200*s,-.056,-.003),Vector3(.033,.05,.026),SKIN)
		var eye=joint(face,Vector3(.092*s,-.046,.184),"Eye")
		eye.rotation.y=.37*s
		eyes.append(eye)
		# almond-shaped lids and layered, two-tone glass irises
		ball(eye,Vector3.ZERO,Vector3(.063,.046,.012),"!fff4ed",32)
		ball(eye,Vector3(-s*.005,.002,.007),Vector3(.042,.046,.012),"!252247",32)
		ball(eye,Vector3(-s*.005,-.002,.009),Vector3(.036,.04,.012),"!47588f",32)
		ball(eye,Vector3(-s*.005,-.016,.012),Vector3(.033,.026,.011),"!76bddd",28)
		ball(eye,Vector3(-s*.005,.006,.013),Vector3(.022,.032,.012),"!232346",28)
		ball(eye,Vector3(-.018,.020,.024),Vector3(.010,.009,.003),"!ffffff",16)
		ball(eye,Vector3(.011,-.022,.024),.0045,"!fff5c2")
		for i in 13:
			var a=float(i)*PI/13.0
			var b=a+PI/13.0
			stem(eye,Vector3(.064*cos(a)*s,.046*sin(a)+.009*cos(a),.012),Vector3(.064*cos(b)*s,.046*sin(b)+.009*cos(b),.012),.004+.004*sin(a),"!271b37",.004+.004*sin(b),8)
		stem(eye,Vector3(.051*s,.029,.010),Vector3(.081*s,.044,.011),.010,"!271b37",.0002)
		stem(eye,Vector3(.055*s,.019,.01),Vector3(.076*s,.026,.012),.007,"!271b37",.0002)
		var brow=joint(face,Vector3(.093*s,.035,.182),"Brow")
		brows.append(brow)
		brow.rotation.y=.41*s
		ball(brow,Vector3.ZERO,Vector3(.055,.005,.006),"4f3047",24)
		var cheek=joint(face,Vector3(.122*s,-.103,.154),"Blush")
		cheeks.append(cheek)
		for pt in [Vector3(.055,-.09,.188),Vector3(.083,-.097,.18),Vector3(.106,-.087,.177),Vector3(.127,-.100,.16),Vector3(.094,-.111,.169)]:
			ball(freckles,Vector3(pt.x*s,pt.y,pt.z),.004,"a05a45",10)
		cheek.rotation.y=.57*s
		cheek.rotation.x=.24
		for j in 3:
			ball(cheek,Vector3((j-1)*.013,0,.002),Vector3(.002,.008,.002),"ec998d",8).rotation.z=-.52
		batch(eye)
		var lid=joint(face,eye.position,"RestingEye")
		for j in 14:
			var a=j/7.-1.
			var b=a+1./7.
			stem(lid,Vector3(.061*s*a,.016*a*a-.012,.015-.006*a*a),Vector3(.061*s*b,.016*b*b-.012,.015-.006*b*b),.004+.002*a,"!271b37",.004+.002*b,8)
		stem(lid,Vector3(.051*s,0,.012),Vector3(.075*s,.017,.006),.006,"!271b37",.0002)
		batch(lid)
		lid.visible=false
		lashes.append(lid)
	ball(face,Vector3(0,-.092,.187),Vector3(.008,.009,.007),"f4b99e")
	mouth=joint(face,Vector3(0,-.140,.182),"Smile")
	for i in 12:
		var a=(i-6)/6.0;var b=(i-5)/6.0
		stem(mouth,Vector3(a*.034,.012*a*a,-a*a*.0005),Vector3(b*.034,.012*b*b,-b*b*.0005),.0034,"!8c4655",.0034,8)
	batch(mouth)
	ball(head,Vector3(0,.062,-.051),Vector3(.245,.206,.229),HAIR,48)
	hair_tail=joint(head,Vector3.ZERO,"Bob")
	var locks=["30365d","363a67","424574","393b68","454779"]
	for i in 18:
		var a=1.01+(TAU-2.02)*i/17.0
		var lock=joint(hair_tail,Vector3.ZERO,"Lock")
		lock.rotation.y=a
		var length=.26+.053*sin(i*2.4)+.025*cos(i*3.7)
		form(lock,Vector3.ZERO,[[-length,.002,.001,.205,.042],[-length+.067,.053,.029,.223,.01],[-.055,.077,.04,.223],[.067,.078,.039,.207],[.18,.061,.039,.164],[.255,.022,.025,.046],[.267,.001,.001,.002]],locks[i%5],18)
	for s in [-1,1]:
		var lock=joint(head)
		side_locks.append(lock)
		lock.rotation.y=s*.91
		form(lock,Vector3.ZERO,[[-.263,.001,.001,.28,-.029*s],[-.19,.024,.019,.253,.003*s],[-.097,.045,.02,.248],[.045,.055,.034,.231],[.14,.063,.036,.199],[.235,.043,.035,.117],[.266,.003,.005,.011]],"414576",24)
		var bow=joint(head,Vector3(.178*s,-.038,-.177),"Ribbon")
		bow.rotation.z=-.33*s
		ball(bow,Vector3(.065*s,.005,0),Vector3(.101,.063,.045),"4355a1")
		ball(bow,Vector3.ZERO,.044,"26356a")
		ribbons.append(bow)
		form(bow,Vector3.ZERO,[[-.355,.003,.003,-.14,.195*s],[-.31,.035,.008,-.102,.123*s],[-.17,.028,.009,-.083,.095*s],[.003,.026,.01,0]],"556ec0",12)
	for i in 9:
		var a=(i-4)*.225
		var lock=joint(head)
		lock.rotation.y=a
		var end=BANG_TIPS[i]
		var x=.044 if i<4 else -.036
		if i==4:x=-.005
		form(lock,Vector3.ZERO,[[end,.001,.001,.227,x],[end+.05,.032,.014,.228,x*.35],[.119,.053,.027,.209],[.205,.053,.031,.149],[.263,.045,.024,.046],[.273,.005,.006,-.028]],locks[(i+2)%5],24)
		if i%2==0:
			ball(lock,Vector3(.008,.149,.222),Vector3(.017,.006,.004),"67699b").rotation.z=.18
		fringe.append(lock)
	for side in [-1,1]:
		for j in 3:
			var strand=joint(head)
			wisps.append(strand)
			strand.rotation.y=side*(.76+.209*j)
			var w=.013-.003*j
			form(strand,Vector3.ZERO,[[-.236-j*.018,.001,.001,.266,.04*side],[-.152,w,.007,.266,-.018*side],[-.05,w*1.4,.013,.259,-.022*side],[.085,w*1.8,.017,.244],[.16,w,.019,.186],[.219,.001,.001,.144]],"545987",12)
	clip=joint(head,Vector3(.198,.080,.17),"StarPin")
	clip.rotation=Vector3(-.16,.69,-.19)
	star(clip,Vector3.ZERO,.061,"*ffba44")
	star(clip,Vector3(0,0,.014),.035,"*fff0b3")
	star(clip,Vector3(.051,.029,0),.018,"*ffe298")
	# A single loose lock above the crown
	var prev=Vector3(0,.257,-.045)
	for i in range(1,13):
		var q=i/12.0
		var nxt=Vector3(-.154*q,.257+sin(q*PI*.96)*.075,.033*q-.045)
		stem(head,prev,nxt,.009*(1.06-q),HAIR,.009*(1.001-q))
		prev=nxt

func play_gesture(action):
	gesture=action
	gesture_time=0.

func _gesture(dt):
	if gesture=="":return
	gesture_time+=dt
	var duration=WAVE_SECONDS if gesture=="wave" else NOD_SECONDS
	if gesture_time>=duration:
		play_gesture("")
		return
	var t=gesture_time/duration
	var strength=smoothstep(0.,.23,t)*(1.-smoothstep(.73,1.,t))
	var nod=sin(t*PI)
	if gesture=="wave":
		# Lift the elbow out to the character's right, then wave from elbow and wrist.
		var beat=(t-.23)*TAU*4.0
		var arm=arms[0]
		var upper=Basis(Vector3.UP,.47)*Basis(Vector3.BACK,-1.24)
		var lower=Basis(Vector3.BACK,-1.87+.26*sin(beat))*Basis(Vector3.RIGHT,-.22)
		var palm=Basis(Vector3.BACK,.25*sin(beat-.72))*Basis(Vector3.UP,-1.16)
		for j in 3:
			var target=[upper,lower,palm][j]
			arm[j].quaternion=arm[j].quaternion.slerp(target.get_rotation_quaternion(),strength)
		chest.rotation.z+=.05*strength
		head.rotation.z+=.085*strength
		head.rotation.x-=.056*strength
		for i in 2:
			brows[i].position.y+=.009*strength
			eyes[i].scale.y*=1.-.17*strength
		mouth.scale.y+=.53*strength
	else:
		head.rotation.x+=.24*nod*nod-.055*sin(t*TAU)
		chest.rotation.x+=.10*nod*nod
		mouth.scale.y+=.32*strength
		for i in 2:
			eyes[i].scale.y*=1.-.80*pow(nod,6)

func pose(delta,awake,stand,speed,holding):
	clock+=delta
	movement=move_toward(movement,clampf(speed/2.7,0,1),delta*5)
	var run=clampf((speed-2.1)/2.6,0,1)
	phase+=delta*(6.8+speed*1.36)
	var rest=1.0-stand
	var sad=1.0-awake
	var breath=sin(clock*1.94)
	var bounce=movement*(.026+.041*run)*abs(sin(phase))-movement*(.039+.055*run)*abs(cos(phase))
	var raise=smoothstep(0.0,.92,stand)
	hips.position.y=.532+.373*raise+bounce
	hips.position.z=.0
	chest.rotation.x=.055+.125*movement+.16*sad*rest+.23*sin(stand*PI)
	chest.rotation.z=.014*breath+.035*movement*sin(phase)
	chest.rotation.y=movement*.15*cos(phase)
	head.rotation.x=.035+.144*sad*rest-.09*movement+.026*breath-.117*awake*rest
	head.rotation.y=-.28*sad*rest+.038*sin(clock*.83)-.095*movement*cos(phase)
	head.rotation.z=.055*rest+.021*breath
	head.position.y=.635+.006*breath
	hair_tail.rotation.x=-chest.rotation.x*.33-head.rotation.x*.52+.067*movement*sin(phase*2)
	clip.scale=Vector3.ONE*(.88+.13*awake+.05*sin(clock*2))
	var blink=1.0-.965*pow(maxf(0.0,cos(clock*1.86)),245)
	for i in 2:
		var s=i*2.0-1
		eyes[i].scale.y=maxf(.052,blink*(.78+.22*awake)*eyelid_scale*(.99+.01*breath))
		eyes[i].rotation.z=s*(-.13*sad+.045+eye_slant)
		eyes[i].visible=not resting
		lashes[i].visible=resting
		if resting:
			lashes[i].transform=eyes[i].transform
			lashes[i].scale.y=1.
		brows[i].position.y=.035+(style.brow-50)*.00023+.0009*breath
		brows[i].rotation.z=-s*(.30*sad+.025+brow_slant)
		ribbons[i].rotation.x=.1+.69*movement+.09*sin(clock*3+i)+.18*movement*cos(phase*2)
		var wave=s*cos(phase)
		var thigh=legs[i][0];var knee=legs[i][1];var ankle=legs[i][2]
		var bend=.10+movement*(.16+.78*run)*maxf(0,s*sin(phase)+.19)
		thigh.rotation.x=-1.51*rest+stand*(-.062+movement*(wave*(.48+.31*run)-.15))
		knee.rotation.x=1.54*rest+bend*stand
		ankle.rotation.x=-.03-knee.rotation.x*.23*stand
		var arm=arms[i][0];var elbow=arms[i][1]
		arm.rotation.y=0.
		arm.rotation.z=s*(.126+.065*movement-.128*rest)
		arm.rotation.x=-.42*rest+.13*stand-wave*movement*(.55+.35*run)-.24*holding
		elbow.rotation.x=-.25-1.24*rest-.77*movement-.19*holding
		elbow.rotation.z=-.16*s*stand
		elbow.rotation.y=-s*(.13*stand+.46*rest)
		arms[i][2].rotation=Vector3(-.18,0.,0.)
	mouth.rotation.z=.048*breath
	mouth.scale.y=absf(.97*awake-.32)+.016
	if awake<.33:mouth.rotation.z+=PI
	skirt.visible=stand>.48
	lap.visible=stand<=.48
	lap.rotation.x=stand*.9
	skirt.rotation.x=-.6*rest-.08*stand+.053*movement*sin(phase*2)+.008*breath
	skirt.scale.z=1.0+.30*movement+.005*breath
	skirt.scale.x=1.0+.09*movement
	spark.position=Vector3(0,.29+.13*holding+.012*breath,.454)
	spark.rotation.y=.38*sin(clock*1.72)
	spark.scale=Vector3.ONE*(.70+holding*.57+.08*sin(clock*3.2))
	spark.visible=stand<.25
	glow.light_energy=.025+.29*holding
	light.light_energy=.137+awake*.064
	if speed>.08 or resting:play_gesture("")
	_gesture(delta)
	rig.sync(self)

func jump_pose(air,fall,land):
	# Blend from the current stride into a tucked leap, then absorb the
	# landing with both knees. Positive local Z is the character's front.
	var weight=air+land
	hips.position.y=lerpf(hips.position.y,.905,weight)-.087*land
	chest.rotation.x=lerpf(chest.rotation.x,.12-.09*fall,air)+.17*land
	chest.rotation.z*=1.-weight
	chest.rotation.y*=1.-weight
	head.rotation.x+=(-.13+.23*fall)*air-.08*land
	hair_tail.rotation.x+=(.22-.52*fall)*air+.14*land
	skirt.rotation.x=lerpf(skirt.rotation.x,-.20,air)-.24*land
	skirt.scale.z=lerpf(skirt.scale.z,1.43,air)
	for i in 2:
		var side=i*2.-1.
		var lead=i==0
		var thigh=legs[i][0]
		var knee=legs[i][1]
		var ankle=legs[i][2]
		var tuck=lerpf(-.38,-.83 if lead else -.04,movement)
		var bend=lerpf(.93,1.02 if lead else 1.32,movement)
		thigh.rotation.x=lerpf(thigh.rotation.x,tuck+.16*fall,air)
		knee.rotation.x=lerpf(knee.rotation.x,bend-.46*fall,air)
		ankle.rotation.x=lerpf(ankle.rotation.x,.16 if lead else -.25,air)
		thigh.rotation.x=lerpf(thigh.rotation.x,-.48,land)
		knee.rotation.x=lerpf(knee.rotation.x,.95,land)
		ankle.rotation.x=lerpf(ankle.rotation.x,-.47,land)
		var arm=arms[i][0]
		var elbow=arms[i][1]
		arm.rotation.x=lerpf(arm.rotation.x,-.57*side*movement+.23*fall,air)+.32*land
		arm.rotation.z=lerpf(arm.rotation.z,side*(1.12+.25*fall),air)+side*.35*land
		elbow.rotation.x=lerpf(elbow.rotation.x,-.42,air)
		ribbons[i].rotation.x+=.47*air
	rig.sync(self)

func add_halo(p):
	var g=Gradient.new()
	g.colors=PackedColorArray([Color(1,.59,.19,.61),Color(1,.43,.12,.24),Color(1,.53,.14,0)])
	g.offsets=PackedFloat32Array([0,.33,1])
	var tex=GradientTexture2D.new()
	tex.gradient=g
	tex.width=128;tex.height=128
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5);tex.fill_to=Vector2(1,.5)
	var sprite=Sprite3D.new()
	sprite.texture=tex
	sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size=.0033
	sprite.position.z=.048
	var m=StandardMaterial3D.new()
	m.albedo_texture=tex
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	sprite.material_override=m
	p.add_child(sprite)

# Only rebuild the cheek and jaw rings when their two controls change.
func build_skin():
	var j=(style.jaw-50)*.00065
	var v=(style.chin-50)*.00051
	face_shape=[style.jaw,style.chin]
	if is_instance_valid(skin_mesh):skin_mesh.free()
	skin_mesh=form(face,Vector3.ZERO,[
		[-.204-v,.006,.008,.09],[-.193-v*.93,.057+j*.64,.065,.072],
		[-.161-v*.43,.117+j,.116,.057],[-.119,.169+j*.58,.148,.034],
		[-.076,.202,.173,.019],[-.015,.218,.187,.008],[.061,.221,.195],
		[.13,.199,.173],[.195,.14,.128],[.232,.04,.045]],"ffe1d2",64)
	if is_instance_valid(mouth):mouth.position.y=-.140-v*.21

func apply_look(d):
	style=d.duplicate()
	if face_shape!=[style.jaw,style.chin]:build_skin()
	# Scale the entire face rig horizontally so all features stay anchored.
	face.scale.x=1.+(style.width-50)*.00215
	eyelid_scale=1.+(style.size-50)*.0041
	eye_slant=(style.tilt-50)*.0044
	brow_slant=(style.brow-50)*.004
	var gap=(style.distance-50)*.00026
	for i in 2:
		var s=2.*i-1.
		eyes[i].scale.x=1.+(style.size-50)*.0025
		eyes[i].position=Vector3((.092+gap)*s,-.046,.184-gap*.427)
		eyes[i].rotation.y=(.37+gap*4.3)*s
		brows[i].position=Vector3((.093+gap*.79)*s,.035+(style.brow-50)*.00023,.182-gap*.31)
		cheeks[i].visible=style.cheek==0
		cheeks[i].position.z=.157+(style.jaw-50)*.00012
	freckles.visible=style.cheek==1
	beauty_star.visible=style.cheek==2
	mouth.scale.x=1.+(style.smile-50)*.006
	var skin=Color(Look.SKINS[style.skin])
	mat("ffe1d2").albedo_color=skin
	mat(SKIN).albedo_color=Color(SKIN) if style.skin==0 else skin.darkened(.02)
	mat("f4b99e").albedo_color=skin.lerp(Color("af5048"),.31)
	mat("ec998d").albedo_color=skin.lerp(Color("ea6f76"),.6)
	mat("a05a45").albedo_color=skin.darkened(.38)
	mat("!8c4655").albedo_color=Color("8c4655") if style.skin<4 else Color("582535")
	var iris=Color(Look.IRIS[style.iris])
	mat("!76bddd").albedo_color=iris
	mat("!47588f").albedo_color=Color("47588f") if style.iris==0 else iris.darkened(.35)
	var base=Color(Look.HAIR[style.hair])
	for key in HAIR_KEYS:
		var tone=Color(key).v-Color("414576").v
		mat(key).albedo_color=Color(key) if style.hair==0 else (base.lightened(tone*1.35) if tone>0 else base.darkened(-tone*1.9))
	mat("4f3047").albedo_color=Color("4f3047") if style.hair==0 else base.darkened(.38)
	# Length changes pivot near the crown. The tips still sway with the head.
	# Move side strands just beyond the lashes on broad faces.
	var clearance=maxf(0.,face.scale.x*(.092+gap+.065*eyes[0].scale.x)-.154)
	for i in 2:
		var s=i*2.-1.
		side_locks[i].rotation.y=s*(.91+clearance*4.6)
		for j in 3:wisps[3*i+j].rotation.y=s*(.76+.209*j+clearance*5.5)
	hair_tail.scale.x=1.+clearance*1.9
	var stretch=(style.length-50)*.005
	for lock in hair_tail.get_children()+side_locks+wisps:
		lock.scale.y=1.+stretch
		lock.position.y=-stretch*.224
	for i in fringe.size():
		var n=fringe[i]
		n.visible=true
		n.rotation.y=(i-4)*.225
		n.position.y=0.
		n.scale=Vector3.ONE
		if style.bangs==1:
			n.visible=i!=4
			n.rotation.y+=(-.14 if i<4 else .14)
			n.position.y=.026
			n.scale.y=.88
		elif style.bangs==2:
			var tip=BANG_TIPS[i]
			n.scale.y=.180/(.254-tip) if i in [1,2,3,4,5,6,7] else .94
			n.position.y=(1.-n.scale.y)*.254
			n.rotation.y+=.025
