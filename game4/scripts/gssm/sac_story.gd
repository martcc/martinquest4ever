extends Node
## Chapter 1, after the courtyard: the gym's caved-in way to the SAC, the tunnel someone dug
## through the rubble, and Dr. Parshall's office on the other side.
##   gym_enter     first time in the gym: Joseph (old face for one line), then Sanjeev spots the rubble
##   rubble        dig, the crack, the argument, "SHOULD WE GO INTO THE TUNNEL?", WHO SHOULD GO IN?,
##                 and that one crawls in; afterwards just "GO IN THE TUNNEL?"
##   rumble        a third of the way down the tunnel the roof shifts: the screen shakes, grit falls
##   office_enter  first time in the office
##   whiteboard    the cat cafe menu close-up
##   office_door   locked until you have Coach O'Connor's key
##   papers_a/b    the diary pages on either side of the door
##   vishnu_body   Vishnu's corpse in the hallway: his close-up, the whine, the sting the first time
## "player" in a line is whoever you play; in the tunnel and the office that's whoever went in.
## Whoever went in is remembered as the flag "gym/tunnel_<id>".

const LINES := {
	"gym_enter": [
		["joseph", "Bro, what happened to the school?", "joseph_old"],
		["sanjeev", "The entrance to the SAC should be right here, but there seems to be some rubble in the way…"],
	],
	"found": [["player", "Wait- it’s small but I think there’s enough room for one of us to squeeze through."]],
	"argue": [
		["sanjeev", "I don’t know if we should take it. The roof could collapse on us if we move things around too much."],
		["ben", "This gap is here for a reason, and whoever made it went through a lot to make sure it was hidden."],
		["sanjeev", "How do we know the person who dug this isn’t in there right now, crushed under the weight of their own tunnel?"],
		["sanjeev", "Or worse, waiting for us at the end."],
		["sanjeev", "That pile of rotting bodies didn’t just appear outside."],
		["ben", "We need answers, Sanjeev."],
		["sanjeev", "We have no guarantee it’s safe."],
		["joseph", "Dr. Parshall’s office is through here."],
		["joseph", "If there’s someone waiting for us in this school with bad intentions, there might be stuff we could use in there."],
	],
	"ask": [["player", "Should we go into the tunnel?"]],
	"yes_ben": [["ben", "We need answers. But the tunnel is a tight fit…"]],
	"yes_sanjeev": [["sanjeev", "You guys are right, we need answers. But the tunnel is a tight fit…"]],
	"yes_joseph": [["joseph", "We need to be ready for anything. But the tunnel is a tight fit…"]],
	"yes_after": [
		["player", "Sending in more than one person would probably make the tunnel cave in."],
		["sanjeev", "I don’t like this plan, but Joseph’s fat ass won’t fit. And I can’t let my little bro put himself in danger…"],
		["sanjeev", "…"],
		["sanjeev", "I guess I’ll have to be the one to go in."],
		["ben", "No, Sanjeev. I’m the one who suggested it, I should be the one to go."],
		["sanjeev", "Benjamin, I’ll be fine. If we need to take this risk, let me be the one to take it."],
		["joseph", "…"],
		["joseph", "Wait, you guys think I’m a fat ass?"],
	],
	# who goes in: [leader's line by leader id], then everyone's lines, then after the crawl
	"go_joseph_lead": {
		"joseph": [["joseph", "I know the layout of Dr. Parshall’s office, I’ll go in there and come back out with any supplies I find."]],
		"sanjeev": [["sanjeev", "Joseph, you know the layout of Dr. Parshall’s office, go in there and come back out with any supplies you find."]],
		"ben": [["ben", "Joseph, you know the layout of Dr. Parshall’s office, go in there and come back out with any supplies you find."]],
	},
	"go_joseph": [["ben", "We can keep guard out here."]],
	"go_joseph_ok": [["joseph", "Alright. I’ll try to be quick."]],
	"gone_joseph": [
		["sanjeev", "…"],
		["sanjeev", "Yeah, his fat ass is NOT coming back."],
	],
	"go_ben_lead": {
		"joseph": [["joseph", "Benjamin is the one who wanted to go in, Sanjeev. I think we should let him."]],
		"ben": [["ben", "I’m the one who said we should go in, I can’t expect you to take that risk on."]],
		"sanjeev": [],
	},
	"go_ben": [
		["sanjeev", "Fine. I’ll keep guard out here and make sure it’s safe."],
		["joseph", "Sanjeev and I got your back, man."],
		["sanjeev", "Joseph, shut your fat ass up."],
		["ben", "Hahaha, I’ll be in and out before you know it."],
		["sanjeev", "Alright, alright. Go."],
	],
	"go_sanjeev_lead": {
		"sanjeev": [["sanjeev", "Benjamin, I’ll be fine. If we need to take this risk, let me be the one to take it."]],
		"joseph": [["joseph", "Sanjeev has a point. If we have to go, let’s at least honor his request."]],
		"ben": [],
	},
	"go_sanjeev": [
		["ben", "Fine. I’ll keep guard with Joseph, go."],
		["sanjeev", "Alright, I’ll try to be quick."],
	],
	"gone_fat": [
		["joseph", "…"],
		["joseph", "Seriously, you guys don’t actually think I’m a fat ass, right?"],
	],
	"office_enter_joseph": [["joseph", "Bro… what happened to the school?", "joseph_old"]],
	"office_enter": [["player", "This seems to be the only place this tunnel leads. I guess the stairs to the SAC (under which Katherine Feng gave Adam head) aren’t an option."]],
	"door_locked": [["player", "I need a key to open this? I don’t remember Dr. Parshall having a lock on this door?"]],
	"hall_dark": [
		["joseph", "This hallway is really dark…"],
		["ben", "I think the gym was being powered by a generator."],
		["sanjeev", "We’re lucky this part of the building was designed with giant windows. But we definitely don’t want to be here when the sun sets."],
	],
	# Just into the dirt tunnel from the main office.
	"dug_tunnel": [
		["ben", "The next part was completely collapsed, but it looks like someone dug up a tunnel here."],
		["ben", "It looks pretty sturdy, let’s keep going."],
		["sanjeev", "Agreed. We need to find something that will [b]get us into the boy’s dorm[/b]."],
	],
	# The caf's back doors. "second" is Joseph, or Sanjeev when Joseph is leading.
	"caf_back_doors": [
		["player", "This door…"],
		["second", "Yeah, it’s covered by rubble."],
		["ben", "But, why is the rubble on the outside?"],
		["ben", "There’s material in here that could fall and block the door from opening, but out there?"],
		["ben", "There’s nothing…"],
		["sanjeev", "The boys’ dorm is right above the cafeteria, [b]the rubble must have come from up there![/b]"],
		["sanjeev", "But what could have caused it?"],
	],
	"caf_back_doors_again": [["player", "The rubble blocking the door must have came from the boys dorm… what happened up there?"]],
	"nurse_enter": [
		["joseph", "It’s so dark in here…"],
		["ben", "Yeah… Sanjeev, why don’t you cast a fireball or something?"],
		["sanjeev", "You want me to cast that giant ass fireball… now?"],
		["sanjeev", "In this enclosed space?"],
		["sanjeev", "There’s a torch RIGHT there."],
		["sanjeev", "Like, I can see it. It’s being illuminated by the light coming through the slit in the door."],
		["sanjeev", "Why don’t we just light that?"],
		["player", "Uhhhhhh…"],
	],
	"nurse_no": [
		["player", "Yeah, I don’t think so."],
		["ben", "The burning fire would get onto our bodies, that is a BAD idea!"],
	],
	"nurse_light": [["sanjeev", "Alright, let me just cast a small fire to light this torch…"]],
	"nurse_yes": [["sanjeev", "I don’t see anything that could possibly go wrong here."]],
	"nurse_after_boom": [
		["sanjeev", "…"],
		["sanjeev", "Well, at least the torch is lit."],
	],
	"nurse_no_mana": [
		["sanjeev", "As great as that idea was, I don’t have enough MANA for that."],
		["sanjeev", "Why don’t I just light this torch."],
	],
	"nurse_rest_ask": [["player", "Should we rest for a little bit?"]],
	"nurse_too_pissed": [["player", "We lost all our shit. I’m too pissed off to sleep."]],
	"nurse_rest_no": [["ben", "We can rest later, we’re on borrowed time."]],
	"nurse_hey": [["player", "HEY!"]],
	"nurse_what": [["other", "What happened?"]],
	"nurse_robbed": [["player", "SOME LITTLE GREMLIN CAME IN WHILE WE WERE SLEEPING AND TOOK ALL OUR SHIT!"]],
	"nurse_robbed_after": [
		["joseph", "…"],
		["ben", "…"],
		["sanjeev", "…"],
		["ben", "I guess it was kinda stupid to let our guard down like that."],
	],
	# The dirt tunnel's goblin when it never robbed them at the nurse's cot: the leader tries talking to
	# it, it bolts, the leader runs after it, and whoever leads now is left with the third.
	"thief_spot": [
		["player", "Wait is that-"],
		["player", "It’s a little Goblin…"],
		["player", "Hey there little guy! We just have a couple of questions for you…"],
	],
	"thief_come_back": [["player", "WAIT, COME BACK!"]],
	"thief_chased": [
		["player", "…"],
		["player", "Should we follow him?"],
	],
	# The blue room, the leader opening the goblins' sack when they were never robbed.
	"sack_empty": [["player", "These little green fuckers didn’t have SHIT."]],
	# The main office, in the torchlight: the first body shows, then they walk up to the pile.
	"office_pile_see": [["sanjeev", "What’s that…"]],
	"office_pile": [
		["joseph", "It’s…"],
		["joseph", "It’s everyone… everyone is here…"],
		["joseph", "Tobin, Varun, Bennett…."],
		["ben", "They didn’t make it…"],
		["ben", "The escape plan didn’t work."],
		["ben", "Vishnu wasn’t the only one. No one got out of this school."],
		["sanjeev", "This is too much. I don’t understand why everyone is here."],
		["sanjeev", "I don’t understand why WE’RE here."],
		["ben", "We need to find the spell to remove the lock on Mabel and Kevius’ memories."],
		["ben", "Whatever did this, I have a feeling it won’t hesitate to do the same thing to us."],
	],
	# Looking at the main office's pile, after the talk (then just the last line).
	"office_pile_look": [
		["player", "These are the people we went to highschool with."],
		["player", "We saw their faces every day, they were all people with dreams and aspirations."],
		["player", "And now they’re not. They’re just human shaped lumps of meat in rotting piles."],
		["player", "The people we knew…"],
		["player", "They’re all gone."],
	],
	"office_pile_again": [["player", "I can’t stand to look at them."]],
	# The window onto the boys' dorm elevator room.
	# Sanjeev's room, the first time in (Martin)
	"white_enter": [
		["sanjeev", "This is it."],
		["ben", "Everything is exactly how I remember it…"],
		["joseph", "Alright, where is your spell collection Sanjeev?"],
		["sanjeev", "I don’t know…"],
		["sanjeev", "In highschool I didn’t HAVE a spell collection."],
		["sanjeev", "So I’m not sure where it would be HERE."],
		["ben", "We’ll just have to keep looking."],
	],
	# The Sanjeev Central Intelligence System (Martin)
	"scis_hello": [
		["joseph", "I don’t think this was here before."],
		["computer", "HELLO."],
		["computer", "I AM THE SANJEEV CENTRAL INTELLIGENCE SYSTEM."],
		["ben", "This must be Sanjeev’s computer."],
		["ben", "Sanjeev, ask if it has the [b]Memory Unlock[/b] spell."],
		["sanjeev", "Uhh… computer?"],
		["sanjeev", "Look up [b]Memory Unlock Spell[/b]."],
		["computer", "COMPUTING! COMPUTING! COMPUTING!"],
		["computer", "COMPUTING COMPLETE!"],
		["computer", "MEMORY UNLOCK SPELL FOUND!"],
		["joseph", "YES!"],
		["joseph", "NOW WE CAN RECOVER MABEL AND KEVIUS’ MEMORIES!"],
		["sanjeev", "LET’S GOOOO!"],
		["ben", "Ok tell it to print it out or something, Sanjeev."],
		["sanjeev", "Oh, right. Yeah."],
		["sanjeev", "AHEM!"],
		["sanjeev", "Computer, print [b]Memory Unlock Spell[/b]."],
		["computer", "PRINTING! PRINTING! PRINTING!"],
		["computer", "WAIT."],
		["computer", "HOW DO I KNOW YOU ARE REALLY SANJEEV?"],
		["sanjeev", "Umm what do you mean, it’s me?"],
		["sanjeev", "I’m Sanjeev."],
		["computer", "INSUFFICIENT!"],
		["computer", "YOU MUST ANSWER THE SECURITY QUESTIONS TO CONTINUE!"],
		["ben", "FUCK!"],
		["ben", "Alright, I mean these are questions to prove Sanjeev is Sanjeev."],
		["ben", "So he should be able to answer them."],
		["joseph", "Ok Sanjeev, you need to lock in."],
		["sanjeev", "Alright…."],
		["computer", "QUESTION ONE!"],
	],
	# question one is on the screen (the cursor sits on YES)
	"scis_q1": [
		["joseph", "…"],
		["ben", "…"],
		["sanjeev", "…"],
		["sanjeev", "Not on my birthday…"],
	],
	"scis_q2": [
		["sanjeev", "BRO COME ON!"],
		["ben", "Sanjeev just answer truthfully."],
		["sanjeev", "ALRIGHT. FINE. YES."],
	],
	"scis_q2_after": [
		["computer", "CORRECT!"],
		["sanjeev", "Just give me the next question."],
		["computer", "LAST QUESTION!"],
	],
	"scis_confirmed": [
		["computer", "CORRECT!"],
		["computer", "YOU HAVE CONFIRMED THAT YOU ARE SANJEEV! PRINTING MEMORY UNLOCK SPELL!"],
		["ben", "Alright! That wasn’t so bad."],
		["joseph", "How were you little spoon though? Like, she’s so tiny and you’re so… long…"],
		["sanjeev", "Why don’t you mind your own business, moron."],
		["ben", "DAMN SANJEEV!"],
		["ben", "YOU ROASTED HIS ASS CHILL!"],
		["sanjeev", "Whatever. Let’s just wait for this spell to print."],
	],
	"scis_printed": [
		["computer", "PRINTING COMPLETE!"],
		["sanjeev", "Finally!"],
		["sanjeev", "Wait, where is the paper?"],
		["computer", "PRINTING FORWARDED TO PRINTER ON THIRD FLOOR LOUNGE!"],
		["sanjeev", "GOD DAMN IT!"],
		["computer", "DEPLOYING LADDER TO THIRD FLOOR!"],
	],
	"scis_ladder": [
		["ben", "Well, I guess we’re going up there."],
	],
	"scis_lights": [
		["joseph", "Yo what the fuck is that?"],
	],
	"scis_again": [
		["computer", "PRINTING FORWARDED TO PRINTER ON THIRD FLOOR LOUNGE!"],
	],
	# Sanjeev's three guardian spirits (Martin): the Boneyard (green), the Magna Carta (white), the Beamer (red)
	"spirits_intro": [
		["spirit_katherine", "Sanjeev… it is us…"],
		["spirit_katherine", "The three great spirits…"],
		["spirit_katherine", "[b]The Spirit of the Boneyard.[/b]"],
		["spirit_magna_carta", "[b]The Spirit of the Magna Carta.[/b]"],
		["spirit_imaan", "and [b]The Spirit of the Beamer.[/b]"],
		["spirit_katherine", "We have waited for your return, so we may bless you with our guidance."],
		["sanjeev", "Ummm… Ok?"],
		["sanjeev", "Welcome to the party guys…"],
		["spirit_imaan", "I’m afraid it’s not that simple… you can only pick one of us to guide you!"],
		["spirit_imaan", "And the companion you pick will grant you a set of specialized spells…"],
		["spirit_katherine", "Pick me, Sanjeev, and you will be granted the [b]healing powers[/b] one can only find at night in the Boneyard with me."],
		["spirit_imaan", "No, Sanjeev! Pick me, and you will receive the [b]destructive power[/b] of long impish nights in the beamer!"],
		["spirit_magna_carta", "If you pick me Sanjeev, I will grant you an [b]army to command[/b] from the steamy bathroom."],
	],
	# Ghost COC comes out after the pick (Martin)
	"coc_spirit": [
		["ghost_coc", "You got yourself a spicy little thang, didn’t you?"],
		["ghost_coc", "Hehehe, Sanjeev Chauhan, you DOG!"],
		["sanjeev", "Alright coach, relax…"],
		["joseph", "Yeah coach!"],
		["joseph", "I’m just gonna say what Sanjeev is thinking-"],
		["joseph", "Whatever Sanjeev is gonna do with {girl} in the {place} is between HIM and the tiny fleshlight sized fairy."],
		["sanjeev", "No, Joseph, that is NOT what I was thinking."],
		["sanjeev", "Like."],
		["sanjeev", "At all."],
		["joseph", "Oh. Ok."],
		["joseph", "Just me then."],
		["ghost_coc", "Ok Joseph…"],
		["ghost_coc", "Anyways…"],
		["ghost_coc", "I just wanted to say that your guiding spirit added a new spell to your spell book."],
	],
	"coc_spell_boneyard": [
		["ghost_coc", "[b]Rise From Bones[/b]. It’s a spell that will restore someone who is fully downed to full health."],
		["ghost_coc", "It is a super strong spell, but it requires the target be fully downed. It costs 6 MANA."],
	],
	"coc_spell_beamer": [
		["ghost_coc", "[b]Beamer Blood Pact[/b]. It’s a spell that cuts the health of both you and your target to half of what it currently is."],
		["ghost_coc", "It costs 6 MANA."],
	],
	"coc_spell_magna_carta": [
		["ghost_coc", "[b]Spring Break[/b]. It’s a spell that doubles the damage dealt by each member of your party on their next turn."],
		["ghost_coc", "It costs 6 MANA."],
	],
	"coc_spirit_end": [
		["ghost_coc", "She will add stronger spells of her nature as you get stronger and level up."],
		["ghost_coc", "GHOST COC! OUT!"],
	],
	"coc_spirit_after": [
		["sanjeev", "…"],
		["sanjeev", "That was… interesting…"],
		["joseph", "Dude, why does Sanjeev get a buff? I’m like the worst character here."],
		["{spirit}", "Sanjeev! If you want to equip my spell before we go to the next floor, you can rent the bed from the computer and [b]LONG REST[/b]."],
		["ben", "What? We have to rent our own beds from him?"],
		["{spirit}", "Running Data Centers isn’t cheap, Benjamin."],
	],
	"spirit_follow_boneyard": [["spirit_katherine", "I will follow you to the ends of the Boneyard, Sanjeev."]],
	"spirit_follow_magna_carta": [["spirit_magna_carta", "I will follow you to the ends of the Steamy Bathroom, Sanjeev."]],
	"spirit_follow_beamer": [["spirit_imaan", "I will follow you to the ends of the Beamer, Sanjeev."]],
	# Dera, Joseph's pissed-off roommate, in the flooded pickle room
	# Dera's room, the first time in (Martin's lines; _pickle_enter does the walking).
	"pickle_sink": [
		["sanjeev", "What is this stuff?"],
		["ben", "It’s sticky and green, and it’s flooding the entire floor…"],
	],
	"pickle_pickles": [
		["sanjeev", "Wait, I think these are…"],
		["sanjeev", "Pickles?"],
	],
	"pickle_leave": [
		["joseph", "Wait."],
		["joseph", "Wait wait wait wait wait."],
		["joseph", "…"],
		["joseph", "WE NEED TO LEAVE. NOW!"],
		["ben", "What? Why?"],
		["ben", "Joseph, are you alright?"],
		["joseph", "LISTEN TO ME."],
		["joseph", "WE ARE NOT SAFE HERE. WE NEED TO GO!"],
		["ben", "Alright, alright. Jeez."],
	],
	"pickle_dera": [
		["dera", "Hello, Joseph."],
		["joseph", "God damn it…"],
		["joseph", "HEY DERA!"],
		["joseph", "MAN, YOU LOOK GOOD! WHAT’S NEW WITH YOU?"],
		["sanjeev", "Who is that?"],
		["ben", "That’s Dera, Joseph’s roommate."],
		["dera", "The pickles."],
		["joseph", "Pickles? What pickles?"],
		["joseph", "OH YOU MEAN THESE PICKLES!"],
		["joseph", "Yeah, I was going to clean these up."],
		["dera", "…"],
		["joseph", "I was gonna get around to it eventually…"],
		["dera", "And my shoes?"],
		["joseph", "God damn it…"],
		["joseph", "OH YOUR SHOES?"],
		["joseph", "What about them, did you get new ones or something?"],
		["dera", "There’s cum all over them."],
		["joseph", "…"],
		["joseph", "Oh, that’s. Weird…"],
		["dera", "I know it was you, Joseph."],
		["joseph", "What? Pffft no…"],
		["joseph", "That was-"],
		["joseph", "That was probably somebody else…"],
		["dera", "Joseph."],
		["joseph", "…"],
	],
	# Joseph steps up to Dera for this part (the others stay behind him).
	"pickle_rant": [
		["joseph", "FINE. IT WAS ME. OK?"],
		["joseph", "I WAS SMOKING A BLUNT. AND I GOT A LIL HORNY. AND I GOT A LITTLE CUM ON YOUR SHOES."],
		["joseph", "OK?"],
		["joseph", "NAIL ME TO A CROSS, WHY DON’T YOU."],
		["joseph", "YOU’RE NOT PERFECT EITHER, DERA!"],
		["joseph", "YOU REMEMBER WHEN YOU COCK BLOCKED ME WITH ISABEL DURING INTERVIZ?"],
		["dera", "…"],
		["joseph", "SO, FUCK YOU TOO MAN!"],
		["joseph", "SO WHAT I GOT A LITTLE CUM ON YOUR SHOES?"],
		["joseph", "SO WHAT I SPILLED PICKLES ALL OVER THE FLOOR?"],
		["joseph", "GO FUCK YOURSELF!"],
		["joseph", "GUYS, LET’S KICK THEIR ASS!"],
	],
	# ...and Ben and Sanjeev have backed away.
	"pickle_alone": [
		["joseph", "…"],
		["joseph", "Guys?"],
		["joseph", "…."],
	],
	"pickle_fuck": [
		["joseph", "…"],
		["joseph", "Fuck."],
	],
	# Back in the room after Dera's one punch, Joseph still on his knees in the juice.
	"pickle_wife": [
		["joseph", "Ok, ok."],
		["joseph", "Alright."],
		["joseph", "Just let me catch my breath for a second."],
		["dera", "…"],
		["joseph", "Whew-"],
		["joseph", "…"],
		["joseph", "…"],
		["joseph", "…"],
		["joseph", "So, how’s the wife?"],
		["dera", "Get out."],
	],
	"ai_ladder_again": [
		["player", "[PLACEHOLDER: the AI system again, the ladder already down]"],
	],
	"boys_window": [
		["sanjeev", "This is the way into the boy’s dorm. If I really have a spell collection, it would be on the 2nd floor."],
		["sanjeev", "The stairs don’t look like an option, but I think we can climb the rubble to get to the 2nd floor."],
		["sanjeev", "We need to get in first though… does anyone have their keycard?"],
		["ben", "It’s been 5 years since we lived here."],
		["ben", "No, Sanjeev. I don’t have a keycard."],
		["sanjeev", "Fuck."],
		["sanjeev", "Well we need to find something to get in there."],
	],
	"boys_window_again": [["player", "No one has a keycard. We need to find something that will get us in."]],
	# The first time up on the 3rd floor, out of the hole from Sanjeev's room (Martin's lines; dorm3_hall's
	# enter_scene, plays once after the climb), then free roam.
	"floor3_enter": [
		["ben", "I think that’s the lounge, right there."],
		["sanjeev", "Let’s just grab the paper and leave."],
		["joseph", "I sure hope we don’t get into a fight."],
		["joseph", "Because I’m weak as shit."],
		["joseph", "And didn’t get an upgrade."],
		["joseph", "Like Sanjeev."],
		["sanjeev", "Don’t be a bitch Joseph."],
	],
	# Into the 3rd floor lounge the first time (Martin's lines; lounge3's enter_scene, plays once).
	"lounge_enter": [
		["ben", "This is where Sanjeev’s AI printed the spell."],
		["ben", "Let’s find it and get out of here."],
	],
	# Joseph and the giant red button (sac_story _lounge_button), then the lab.
	"lounge_button": [
		["joseph", "Hey, what does this button do?"],
		["ben", "JOSEPH- DON’T!"],
	],
	"lounge_button_after": [
		["joseph", "..."],
		["joseph", "That’s what that button does."],
	],
	# the three robot people in (lab_bots.gd), then their fight
	"lab_bots": [
		["ben", "Firdavs? Irtija? Aiden Kimrey?"],
		["firbot", "DESTROY. [b]THE WARDEN[/b]."],
		["joseph", "Alright guys I’m gonna be so fucking for real-"],
		["joseph", "I think we really fucked up pressing that button."],
		["sanjeev", "WHO THE FUCK IS WE????"],
	],
	# After Mecha Kirti goes down (Martin's lines; the loot's still to be decided).
	"lounge_after": [
		["ben", "That was tough shit."],
		["joseph", "I think they thought we were the enemy."],
		["sanjeev", "What gave you that idea, genius?"],
		["sanjeev", "The fact that they said [b]DESTROY THE WARDEN[/b] and then attacked us?"],
	],
	# After the fight, in the lab (Martin's lines, in order; the staging between them is in the comments).
	"lab_fix_a": [["joseph", "I think I can get their facial recognition working again..."]],
	# Joseph walks to the giant computer by the vats; Ben and Sanjeev follow, keeping their distance
	"lab_fix_b": [
		["sanjeev", "I know we rag on Joseph, but his skills do pull through when we need them."],
		["ben", "Yeah, I gotta give him credit. He just sees these high tech cyborgs and knows how to fix their code."],
	],
	# the big screen puts up the Claude logo
	"lab_fix_c": [
		["joseph", "Claude. Fix this shit. Mega cook."],
		["ben", "Alright, nevermind."],
	],
	# the screen works for a while, then a giant green check mark
	"lab_fix_d": [["joseph", "I think the code is stable now. The defense systems are down, and the elevator should also be back online!"]],
	# the door shutters open
	"lab_fix_e": [
		["joseph", "I’m looking at this database..."],
		["joseph", "This Network Design... it’s-"],
		["sanjeev", "What? Whose lab is this."],
		["joseph", "Well- It’s... mine."],
		["joseph", "The network engineering in here is exactly like mine..."],
		["ben", "Could this have been... Joseph’s lab?"],
		["sanjeev", "That WOULD explain why Claude was preinstalled on the computer..."],
		["joseph", "Wait- there’s one more thing..."],
		["joseph", "A fifth android..."],
		["joseph", "It is marked as experimental- my code stabilization just made it fully operable."],
	],
	# a vat slides out between the twins and Joseph; Joseph turns from the computer; Kirtinator (Act I) steps out
	"lab_fix_f": [
		["ben", "It’s... Kirti..."],
		["kirtinator", "KIRTINATOR (ACT I) ONLINE!"],
		["sanjeev", "Holy fuck."],
		["joseph", "HA! YEAH SUCK MY DICK SANJEEV!"],
		["joseph", "GUESS YOU AREN’T THE ONLY ONE WHO GOT AN UPGRADE."],
	],
	# after Kirtinator comes online (Martin's lines)
	"kirtinator_after": [
		["ben", "Joseph, that’s great and all, but can you find any information on what happened to the school?"],
		["kirtinator", "SEARCHING DATABASE..."],
		["kirtinator", "NO INFORMATION FOUND."],
		["kirtinator", "DATA HAS BEEN CORRUPTED."],
		["kirtinator", "ONLY PRIMARY DIRECTIVE HAS BEEN RECOVERED."],
		["kirtinator", "WE HAVE BEEN DESIGNED BY THE GLIZZY RABI FOR THE PURPOSE OF:"],
		["kirtinator", "[b]KILL THE WARDEN.[/b]"],
		["ben", "Ok, I think I’m starting to understand what’s going on here."],
		["ben", "I think I understand why there’s a discrepancy between what we remember and what’s going on."],
		["ben", "I think that we stepped into another world, or timeline or something."],
		["ben", "One where the year is still 2022, and whatever this [b]Warden[/b] character did made this world’s fate deviate from ours."],
		["ben", "That’s why the school is all fucked up, why Sanjeev has an AI data center spell catalogue, and Joseph has this secret cyborg lab."],
		["ben", "We were trying to stop the guy who did this to the school."],
		["sanjeev", "But if that’s true, where is he?"],
		["sanjeev", "And, where are we? The other versions of us?"],
		["ben", "I don’t know."],
		["ben", "But we have the key to figuring that out."],
		["ben", "Once we use the Memory Unlock spell on Kevius and Mabel, we’ll have all the answer we need."],
		["joseph", "I have the Kirtinator, so I’m happy."],
	],
	# Ghost COC shows up (like after the mother goblin)
	"kirtinator_ghost": [
		["ghost_coc", "GHOST COC HERE!"],
		["ghost_coc", "Sorry to damped the mood, but it seems Joseph has unlocked a new ability."],
		["sanjeev", "This is robotics, there’s no MANA? How do you know about this?"],
		["ghost_coc", "Actually, smart ass, these cyborgs are half HUMAN."],
		["ghost_coc", "That’s how cyborgs WORK?"],
		["ghost_coc", "And the thing that holds these two natures together is MANA."],
		["sanjeev", "I guess that makes sense?"],
	],
	# then a fight menu with just Joseph: the tutorial is rpg_stats.json lessons "kirtinator" (battle kirti_tutorial)
	# back in free roam: Kirtinator turns into his little RC car and follows Joseph
	"kirtinator_ride": [
		["joseph", "I can’t wait to take this bad boy for a ride!"],
		["kirtinator", "INITIATING, RIDE MODE."],
	],
	"kirtinator_ride_after": [
		["joseph", "Oh my god, he even turns into a little car when he’s following me."],
	],
	"lab_leave": [
		["ben", "Alright, we wasted enough time."],
		["ben", "We kept Mabel and Kevius waiting too long."],
		["ben", "Let’s find them in the gym and get answers."],
		["ben", "We’re finally going to find out [b]what happened at this god forsaken school.[/b]"],
	],
	# free roam again: the first time they try the ladder down (then never again)
	"ladder_not_elevator": [
		["joseph", "Can we take the elevator instead, I think it’s unlocked..."],
	],
	# At the printer (sac_story _lounge_printer): Sanjeev takes the spell and reads it in his orb.
	"lounge_found": [["sanjeev", "Found it."]],
	"lounge_read": [
		["sanjeev", "Got it."],
		["sanjeev", "I know how to recover Mabel and Kevius’ memories now."],
		["ben", "Alright, let’s get out of here."],
		["ben", "This was actually a lot easier than I thought it would be."],
		["sanjeev", "Yeah, let’s just get out."],
	],
	# The first time up on the boys' dorm 2nd floor (Martin's lines; the area's enter_scene, plays once).
	"floor2_enter": [
		["ben", "This is it…"],
		["sanjeev", "Our room was on this floor, but it’s been so long… I’m not exactly sure which it is."],
		["joseph", "Yeah, my room was on this floor too."],
		["ben", "…"],
		["ben", "Ok?"],
		["sanjeev", "Your point is…?"],
		["joseph", "GOD, I’M SORRY!"],
		["joseph", "I WAS JUST CONTRIBUTING TO THE CONVERSATION WITH A FUN FACT."],
	],
	# The boys' dorm elevator, before the 3rd floor is cleared (Martin's lines); then "lobby_elevator_again".
	"boys_door_in": [
		["player", "We’re in!"],
	],
	"lobby_elevator": [
		["joseph", "Call the elevator."],
		["sanjeev", "The button isn’t working. I think it’s jammed upstairs?"],
		["joseph", "Are you sure?"],
		["ben", "Yes, fat ass. We’re gonna have to climb up that rubble."],
		["joseph", "…"],
		["joseph", "Maybe we can wait a couple more minutes?"],
	],
	"lobby_elevator_again": [
		["ben", "Joseph, the elevator is NOT coming."],
		["joseph", "Just one more minute bro."],
	],
	# The security office's keypad, the first time (then the PIN pad: 0001, "pin" in the level file).
	"security_first": [
		["ben", "This is where the campus security guy was. There could definitely be something useful in there."],
		["sanjeev", "We need a PIN to unlock the door…"],
		["joseph", "Oh I got it. Put in 0000."],
	],
	"security_typing": [["sanjeev", "Ok… 0000."]],
	"security_after": [
		["sanjeev", "No, it didn’t work. Are you sure that was it?"],
		["joseph", "Ok, now try 0001."],
		["ben", "Alright Joseph. Shut your dumb ass up."],
	],
	# Out of the boys' dorm with Kirtinator, the security door still shut (Martin, 2026-12-27)
	"kirti_hack_offer": [
		["kirtinator", "MASTER."],
		["joseph", "Yes, Kirtinator?"],
		["kirtinator", "I DETECT A PIN TERMINAL NEARBY."],
		["kirtinator", "WOULD YOU LIKE ME TO HACK IT TO GAIN ENTRY TO THE ROOM?"],
		["joseph", "Oh, yeah sure Kirtinator."],
	],
	"kirti_hack_done": [
		["kirtinator", "HACKING COMPLETE! PASSWORD IS: 0001."],
		["sanjeev", "YOU’VE GOT TO BE FUCKING KIDDING ME."],
	],
	# the PIN is 0001, the one Joseph said: getting it right on the pad, any time
	"pin_0001": [
		["sanjeev", "YOU’VE GOT TO BE FUCKING KIDDING ME."],
	],
	# The gun safe in the campus security office, right after it's opened (2 Pistol Ammo).
	"security_safe": [
		["joseph", "Sanjeev, how many bullets did we find?"],
		["sanjeev", "Only one!"],
		["ben", "There were two…"],
		["sanjeev", "…"],
		["sanjeev", "Only two!"],
	],
	# The man in the chair in the main office's side office.
	"greyson_body": [
		["ben", "…"],
		["ben", "It’s Greyson…"],
		["joseph", "Why would he do this?"],
		["sanjeev", "We saw what he did with Vishnu."],
		["sanjeev", "If it’s true that Greyson orchestrated the whole rebellion… Maybe he was overwhelmed by guilt when it failed?"],
		["sanjeev", "Or maybe he was scared of what the guy in charge would do to him."],
		["ben", "It’s over Greyson, you can all rest now."],
	],
	"greyson_lockbox": [["player", "It's locked. I need a staff key to open it."]],
	# The Staff Key from Dr. Monkey opens it (the key is used up); the RA Keycard is inside.
	# "my room" is Sanjeev's line; with anyone else leading it becomes "Sanjeev's room".
	"greyson_lockbox_open": [
		["player", "I’ll use the [b]Staff Key[/b] I got from Dr. Monkey…"],
		["player", "This is an [b]RA Keycard[/b]!"],
		["player", "We can use this to unlock the door to the boys' dorm, and get up to my room!"],
		["joseph", "We're one step closer to restoring Mabel and Kevius' memory!"],
		["joseph", "Let's find those spells!"],
	],
	"greyson_lockbox_empty": [["player", "It's empty now."]],
	"greyson_note_first": [["player", "There's a note on the desk... it's Greyson's handwriting."]],
	"greyson_body_again": [["player", "This is fucked up."]],
	# Finding Vishnu: plays once, the first time the leader is right over him (or looks at him first).
	"vishnu_find": [
		["sanjeev", "No…"],
		["sanjeev", "No no no no no no…"],
		["ben", "Vishnu-"],
		["joseph", "What happened, he was supposed to have escaped with everyone."],
	],
	# ...then the close-up cuts in and stays while they talk
	"vishnu_closeup": [
		["sanjeev", "His face is bashed in, I can barely recognize him."],
		["sanjeev", "What is this?"],
		["sanjeev", "Why are we here?"],
		["sanjeev", "Oh god, Vishnu…"],
		["ben", "His body had started metabolizing itself long before that injury."],
		["ben", "If someone wanted to kill him, they wouldn’t have had to go this far."],
		["ben", "Whoever did this, they bashed in his face to rub salt in the wound."],
		["ben", "I would say it was to send a message- but there’s no one else here."],
		["ben", "He did it because he could…"],
		["joseph", "But his journal! They were planning an escape!"],
		["ben", "I don’t know about everyone else, but at the very least Vishnu didn’t make it out."],
		["sanjeev", "God rest your soul Vishnu."],
		["sanjeev", "You chose to die standing over living on your knees."],
	],
	# looking at him again afterwards
	"vishnu_body": [["player", "You were a real fighter, Vishnu."]],
	"never_paper": [["player", "Girl's side."], ["player", "What does this mean?"]],   # the paper in the empty room on the girls' side of the 3rd floor
	"whiteboard": [["player", "This is the menu from Martin’s cat café. How is this still up? It’s been years since we were in high school."]],
	"papers_a": [
		["player", "There are loose pages all over from some sort of diary?"],
		["player", "Most of these don’t seem to be about anything useful…"],
		["player", "Wait, what’s this?"],
	],
	"more": [["player", "There has to be more… it looks like some of the papers fell on [b]the other side of this door[/b]."]],
	"papers_b": [["player", "The rest of the journal entry is in here!"]],
	"papers_b_after": [
		["player", "This was Vishnu’s journal! But when did he come back to this school? We all graduated years ago…"],
		["player", "He talks about some [b]Warden[/b] keeping everyone here, but this school is empty. It definitely has been for a while."],
		["player", "Did their escape plan work?"],
		["player", "If they did, we have to figure out where they went."],
		["player", "They could be the key to figuring out what’s going on here."],
		["player", "I’m sure if we keep searching we can figure out where to find them."],
	],
}

## The diary: PAGES_A on the desk, PAGES_B (the rest, signed by Vishnu) in the back room.
const PAGES_A := [
	"Everyone in the camp is starving. The Warden’s rations are just large enough to live, but small enough to constantly feel the effects of starvation. The forced labor he puts the men through is torture but compared to what he’s doing to the women, we’re getting off easy. He cuts them over and over, waiting for the cuts to begin healing only to open them up again. Layers and layers of scabs begging to close and begin scarring encompass the parts of their bodies that wouldn’t be lethal. That sick bastard wants them to feel every bit of the pain he causes them.",
	"Greyson is talking to a couple of us in his labor unit about making an escape. The Warden made him a house slave when this all began. If the Warden knew he was plotting like this behind his back, his punishment would probably leave him envying the women. We don’t even know what he does to the people who he thinks “wronged” him. After that initial round up, that group just… disappeared. And the few who were caught going against him disappeared in the same way. I’m scared. Most of us are. We don’t even know what our punishment will be if we get caught, but that almost makes it worse… am I even still alive?",
]
const PAGES_B := [
	"All the men met today, and we decided we’re going to attempt an escape tonight. We’re getting together all the supplies we can beforehand, but it’s not much. Between all of us all we were able to gather was a few arrows, some silver pieces, and a small vial of healing potion. We’re not looking to take the Warden down, we’ve all seen what he’s capable of. Our plan is to make our way out under the cover of night carrying the women. I’m not sure what’s become of the outside world since the day the Warden arrived, but hopefully we can find a safe place to lay low while everyone recovers. If you’re reading this it means that we’ve succeeded in our escape, and regardless of why you’ve come to this godforsaken prison, I implore you to leave while you still can.\n\n- Vishnu",
]

const WHITEBOARD := preload("res://assets/gssm/closeup_whiteboard.png")
const NEVER_PAPER := preload("res://assets/gssm/closeup_never_paper.png")   # tools/build_never_paper.py
const VISHNU_CLOSEUP := preload("res://assets/gssm/closeup_vishnu.png")
## Where the leader stops, right in front of the main office's pile of bodies (west_hall, x 2512 + office x).
const PILE_FRONT_X := 3380.0
## Plays while the party finds Vishnu: "What is Left" by Seka (CC0, opengameart.org/content/sad-scene-music-what-is-left).
const SAD_MUSIC := preload("res://assets/audio/what_is_left.ogg")
const SAD_MUSIC_DB := -12.0
## High suspense whine under the Vishnu close-up (same as under Dr. Sris).
const UNEASY := preload("res://assets/sfx/uneasy.wav")
const RUMBLE := preload("res://assets/sfx/rumble.wav")
const JOURNAL := preload("res://scripts/ui/journal.gd")
const NOTE_PAGE := preload("res://assets/ui/note_page_clean.png")
const PEN_INK := Color(0.1, 0.12, 0.3)
## Greyson's note, left on his desk before the Warden broke the door in (Martin's words).
const GREYSON_NOTE := ["I thought we could escape with everyone. I convinced everyone that there was still hope, and now all I hear are the blood curdling screams coming from outside this door. I thought I was helping, I thought I could lead them to freedom. Maybe even strike back, eventually. But I just led them all to their slaughter.",
	"May god have mercy on my soul, on all our souls. I won't let him have the satisfaction of killing me. It's a matter of minutes before he realizes I'm in here and breaks in to give me the same agonizing death he's giving to everyone else. I have no doubt he has something worse in store for me. He started all of this seeking revenge, so I know he won't take my rebellion lightly.",
	"If someone is reading this, I wish I could offer you guidance. But anything I write here will also be seen by him. So all I can say to you is be careful. Do not underestimate the Warden's lust for revenge. And please, save those who remain."]

@export var walk_speed := 200.0
var level: Node


func run(scene: String, thing: Dictionary) -> void:
	match scene:
		"gym_enter":
			await level.say_lines(LINES["gym_enter"])
		"jungle_enter":
			_hold(true)
			await get_tree().create_timer(0.6).timeout
			await level.say_lines([["sanjeev", "This place feels... off."]])
			_hold(false)
		"bunn_talk":
			await _bunn_spell_news()
		"spell_bought":
			await _spell_bought()
		"passive_light":
			await _passive_light()
		"bunn_bed":
			await _bunn_bed(thing)
		"bunn_enter":
			await _bunn_enter()
		"godwin_enter":
			# the first time in Dr. Godwin's shop: he's alive, and running a shop
			await level.say_lines([
				["sanjeev", "What? Dr. Godwin, is that you?"],
				["godwin", "Oh, hey Sanjeev."],
				["sanjeev", "What are you doing here????"],
				["godwin", "I dunno I mean things change all the time around here. I’ve learned to adapt."],
				["godwin", "I have what I need to do demonstrations of various Modern Physics concepts, so I’m content."],
				["ben", "I guess that makes sense."],
				["ben", "I mean, all this fucked up shit aside-"],
				["ben", "Who would ever kill Godwin."],
				["joseph", "Wensink I understand, like I’m not COOL with it..."],
				["joseph", "Cus it’s murder type shit. But like..."],
				["joseph", "I can see it. That’s all I’m saying."],
				["ben", "Joseph we all know you’re just saying that because he kicked you out of his class."],
			])
		"rubble":
			await _rubble(thing)
		"gym_return":
			await _gym_return()
		"mabel":
			await _mabel()
		"post_spar":
			await _post_spar()
		"group_talk":
			await _group_talk()
		"kevius_talk":
			await _kevius_talk()
		"mabel_after":
			await _bin_talk("", "mabel_bin2", -1, true, [["mabel", "I hope Sanjeev’s old room has what you need to undo the spell keeping our memories locked."]])
		"kevius_after":
			await _bin_talk("", "kevius_bin2", 1, true, [["kevius", "Let me know when you find something that might help with our locked memories."]])
		"mabel_talk":
			await _bin_talk("mabel", "mabel_bin", -1)
		"freed":
			await _freed()
		"warden":
			await _warden()
		"coach_talk":
			var ev := await _bin_talk("coach", "coach_gym", 1, false)
			if ev == "coach_confront":
				await _coach_confront()
		"gym_door":
			RPG.set_flag("gym/door_seen")
			await level.say_lines([
				["player", "This is the only way to the rest of the school…"],
				["player", "And it’s locked. Great."],
			])
		"rumble":
			await _rumble()
		"office_enter":
			if level.player.id == "joseph":
				await level.say_lines(LINES["office_enter_joseph"])
			await level.say_lines(LINES["office_enter"])
		"whiteboard":
			await _closeup(WHITEBOARD, LINES["whiteboard"])
		"never_paper":
			await _closeup(NEVER_PAPER, LINES["never_paper"])
		"nurse_enter":
			await _nurse_enter()
		"nurse_bed":
			await _nurse_bed()
		"nurse_torch":
			# Picking the torch up by hand (only if the scene on the way in didn't already): Sanjeev lights it.
			await _light_torch()
		"caf_back_doors":
			if RPG.has_flag("caf/back_doors_talk"):
				await level.say_lines(LINES["caf_back_doors_again"])
				return
			RPG.set_flag("caf/back_doors_talk")
			var second := "sanjeev" if level.player.id == "joseph" else "joseph"
			var lines: Array = []
			for l: Array in LINES["caf_back_doors"]:
				lines.append([second if l[0] == "second" else l[0], l[1]])
			await level.say_lines(lines)
		"goblin_thief":
			await _goblin_thief()
		"goblin_guards":
			await _goblin_guards()
		"blue_room_tied":
			_tie_up()
		"goblin_ambush":
			await _goblin_ambush()
		"dug_tunnel":
			RPG.set_flag("dirt_tunnel/dug_talk")
			await level.say_lines(LINES["dug_tunnel"])
		"hall_dark":
			RPG.set_flag("west_hall/dark_talk")
			await level.say_lines(LINES["hall_dark"])
		"vishnu_body":
			await _vishnu_body()
		"office_pile_look":
			if RPG.has_flag("west_hall/pile_looked"):
				await level.say_lines(LINES["office_pile_again"])
			else:
				RPG.set_flag("west_hall/pile_looked")
				await level.say_lines(LINES["office_pile_look"])
		"pickle_enter":
			await _pickle_enter()
		"white_enter":
			await level.say_lines(LINES["white_enter"])
		"scis":
			await _scis()
		"scis_bed":
			await _scis_bed(thing)
		"dera_fight":
			# only if the scene was cut off before the punch: straight to it
			_hold(true)
			await _dera_ko(_member("joseph"))
		"floor2_enter":
			await level.say_lines(LINES["floor2_enter"])
		"floor3_enter":
			await level.say_lines(LINES["floor3_enter"])
		"lounge_enter":
			await level.say_lines(LINES["lounge_enter"])
		"lounge_printer":
			await _lounge_printer()
		"lab_fix":
			_hold(true)
			await _lab_fix()
			_hold(false)
		"elevator_ride":
			await _elevator_ride(int(thing.get("floor", 1)), float(thing.get("x", level.player.position.x)))
		"lobby_elevator":
			if RPG.has_flag("boys_lobby/elevator_tried"):
				await level.say_lines(LINES["lobby_elevator_again"])
			else:
				RPG.set_flag("boys_lobby/elevator_tried")
				await level.say_lines(LINES["lobby_elevator"])
		"boys_window":
			if int(RPG.items.get("RA Keycard", 0)) > 0:
				await _boys_door_unlock()
			elif RPG.has_flag("west_hall/boys_window"):
				await level.say_lines(LINES["boys_window_again"])
			else:
				RPG.set_flag("west_hall/boys_window")
				await level.say_lines(LINES["boys_window"])
		"kirti_hack":
			await _kirti_hack()
		"security_keypad":
			await _security_keypad(String(thing.get("pin", "0001")))
		"greyson_note":
			if not RPG.has_flag("side_office/note_read"):
				RPG.set_flag("side_office/note_read")
				await level.say_lines(LINES["greyson_note_first"])
			await JOURNAL.read(level, GREYSON_NOTE, NOTE_PAGE, PEN_INK)
		"greyson_lockbox":
			if RPG.has_flag("side_office/lockbox_open"):
				await level.say_lines(LINES["greyson_lockbox_empty"])
			elif int(RPG.items.get("Staff Key", 0)) > 0:
				RPG.set_flag("side_office/lockbox_open")
				RPG.use_item("Staff Key")
				RPG.add_item("RA Keycard", 1)
				level._refresh_bag()
				# "my room" is Sanjeev's room: anyone else leading says "Sanjeev's room".
				var open_lines: Array = LINES["greyson_lockbox_open"].duplicate(true)
				if level.player.id != "sanjeev":
					for l in open_lines:
						l[1] = String(l[1]).replace("up to my room!", "up to Sanjeev's room!")
				await level.say_lines(open_lines)
				var got: Array[String] = ["1x RA Keycard"]
				level._show_loot(got)
			else:
				await level.say_lines(LINES["greyson_lockbox"])
		"security_safe":
			await level.say_lines(LINES["security_safe"])
		"greyson_body":
			if RPG.has_flag("side_office/greyson"):
				await level.say_lines(LINES["greyson_body_again"])
			else:
				RPG.set_flag("side_office/greyson")
				await level.say_lines(LINES["greyson_body"])
		"office_pile":
			if not RPG.has_flag("west_hall/pile_talk"):
				await _office_pile()
		"vishnu_find":
			if not RPG.has_flag("west_hall/vishnu_seen"):
				await _vishnu_find()
		"office_door":
			await _office_door()
		"papers_a":
			if not RPG.has_flag("office/papers_a"):
				await level.say_lines(LINES["papers_a"])
				RPG.set_flag("office/papers_a")
			await JOURNAL.read(level, PAGES_A)
			if not RPG.has_flag("office/door_open"):
				await level.say_lines(LINES["more"])
		"papers_b":
			var first := not RPG.has_flag("office/papers_b")
			if first:
				await level.say_lines(LINES["papers_b"])
				RPG.set_flag("office/papers_b")
			await JOURNAL.read(level, PAGES_B)
			if first:
				await level.say_lines(LINES["papers_b_after"])


# ------------------------------------------------------------------ the rubble and the tunnel

## Who ran off after the goblin thief in the dirt tunnel and hasn't been got back yet ("" if no one).
static func away_who() -> String:
	if RPG.has_flag("goblins/rescued"):
		return ""
	for id in ["joseph", "sanjeev", "ben"]:
		if RPG.has_flag("goblins/away_" + id):
			return id
	return ""


static func tunnel_who() -> String:
	for id in ["joseph", "sanjeev", "ben"]:
		if RPG.has_flag("gym/tunnel_" + id):
			return id
	return ""


func _rubble(t: Dictionary) -> void:
	var rx := float(t["x"])
	var who := tunnel_who()
	if who != "":
		# They've been in before: no talk, just whether to go back in.
		if await level.dice.ask("GO IN THE TUNNEL?", ""):
			await _crawl_in(who, rx)
		return
	var lead: PartyMember = level.player
	var others: Array = level.followers
	if not RPG.has_flag("gym/rubble_dug"):
		_hold(true)
		# The leader goes up to it and digs; the other two step back to either side to watch.
		_walk_to(others[0], rx - 330.0)
		_walk_to(others[1], rx + 140.0)
		# He digs just left of where the crack opens, facing it, so you see it appear.
		await _walk_to(lead, rx - 90.0)
		lead.face(1)
		for o in others:
			o.face_towards(rx)
		_dig(lead)
		await get_tree().create_timer(3.2).timeout
		lead.sprite.play(&"idle")
		RPG.set_flag("gym/rubble_dug")
		level.refresh_decals()
		_dust(Vector2(rx, level.player.position.y - 30.0))
		await get_tree().create_timer(0.6).timeout
		await level.say_lines(LINES["found"])
		for o in others:
			o.face_towards(lead.position.x)
		lead.face_towards(others[0].position.x)
		await level.say_lines(LINES["argue"])
	else:
		_hold(true)
	await level.say_lines(LINES["ask"])
	if not await level.dice.ask("SHOULD WE GO INTO THE TUNNEL?", ""):
		_hold(false)
		return
	await level.say_lines(LINES["yes_" + lead.id])
	await level.say_lines(LINES["yes_after"])
	var ids: Array = [lead.id] + others.map(func(o: PartyMember) -> String: return o.id)
	var names: Array = ids.map(func(id: String) -> String: return Game.PARTY_INFO[id]["name"])
	var pick: int = await level.dice.choose("WHO SHOULD GO IN?", names)
	who = ids[pick]
	RPG.set_flag("gym/tunnel_" + who)
	Game.log_beat("gssm: %s goes into the tunnel" % who)
	await level.say_lines(LINES["go_%s_lead" % who][lead.id])
	match who:
		"joseph":
			await level.say_lines(LINES["go_joseph"])
			if lead.id != "joseph":
				await level.say_lines(LINES["go_joseph_ok"])
		"ben":
			await level.say_lines(LINES["go_ben"])
		"sanjeev":
			await level.say_lines(LINES["go_sanjeev"])
	await _crawl_in(who, rx, LINES["gone_joseph"] if who == "joseph" else LINES["gone_fat"])


## The one going in walks to the crack, crouches and crawls in out of sight (the other two step
## aside first); any lines after play while they're gone; then it's the tunnel.
func _crawl_in(who: String, rx: float, after: Array = []) -> void:
	_hold(true)
	var m := _member(who)
	var rest: Array = ([level.player] + level.followers).filter(func(o: PartyMember) -> bool: return o != m)
	_walk_to(rest[0], rx - 200.0)
	await _walk_to(rest[1], rx - 320.0)
	await _walk_to(m, rx + 4.0)   # lined up under the middle of the hole
	m.face(1)
	for o in rest:
		o.face_towards(rx)
	var frames := m.sprite.sprite_frames
	if frames.has_animation(&"crouch"):
		m.sprite.play(&"crouch")
		await m.sprite.animation_finished
	m.sprite.play(&"crouch_walk" if frames.has_animation(&"crouch_walk") else &"walk")
	var tw := create_tween().set_parallel(true)
	# Straight UP the screen into the hole (it sits above the floor line), shrinking a little as he
	# goes deeper, darkening and fading out.
	var y0 := m.position.y
	var s0 := m.scale
	tw.tween_property(m, "position:y", y0 - 78.0, 1.3)
	tw.tween_property(m, "scale", s0 * 0.8, 1.3)
	tw.tween_property(m, "modulate", Color(0.1, 0.1, 0.12, 0.0), 1.3).set_ease(Tween.EASE_IN)
	await tw.finished
	m.visible = false
	m.position.y = y0
	m.scale = s0
	await get_tree().create_timer(0.6).timeout
	if not after.is_empty():
		for o in rest:
			o.face_towards(rx)
		await level.say_lines(after)
	await Game.fade_to(1.0, 0.6)
	m.visible = true
	m.modulate = Color.WHITE
	_hold(false)
	await level.go_to("tunnel", "gym_exit", true)


## Back out in the gym after the office: the one who went in tells the other two (p1/p2 = the two
## who stayed, in party order). Martín's versions:
##   - first time out, pages read: "what did you find?" and the Warden talk ("gym/return_talk");
##   - first time out, pages NOT read: "Did you read the pages?" ... "Bro." ("gym/debrief_bro"),
##     then the next time out after reading them: "Ok, was there anything useful in the pages?"
##     and the Warden talk;
##   - out again after Vishnu's pages, the Warden talk already done: "Did you find any more pages?"
##     ("gym/debrief_vishnu");
##   - both sets read before the first Warden talk: the Warden talk runs straight into Vishnu's.
## Filler lines (marked FILLER) catch the stray cases: back room opened but its pages not read
## ("gym/debrief_skip_b"), or only the back room's pages read ("gym/debrief_skip_a").
func _gym_return() -> void:
	var read_a := RPG.has_flag("office/papers_a")
	var read_b := RPG.has_flag("office/papers_b")
	var told_a := RPG.has_flag("gym/return_talk")
	var told_b := RPG.has_flag("gym/debrief_vishnu")
	var bro := RPG.has_flag("gym/debrief_bro")
	var new_a := read_a and not told_a
	var new_b := read_b and not told_b
	var first := not told_a and not told_b
	if not new_a and not new_b and not (first and not bro):
		return   # nothing new to tell
	var who := tunnel_who()
	var stayed: Array[String] = []
	for id: String in Game.PARTY:
		if id != who:
			stayed.append(id)
	if who == "" or stayed.size() < 2:
		return
	var p1 := stayed[0]
	var p2 := stayed[1]
	var lead: String = level.player.id
	_hold(true)
	var w := _member(who)
	for id in stayed:
		var m := _member(id)
		if m and w:
			m.face_towards(w.position.x)
	if w:
		w.face_towards(_member(p1).position.x)
	var found := RPG.has_flag("parshall_office/stash")
	var lines: Array = []
	# --- the opening
	if first and not bro:
		lines.append([p1, "So, what did you find?"])
		lines.append([who, "The tunnel led to Dr. Parshall’s office, " + ("I found some supplies and there were some pages from a journal scattered everywhere." if found else "there were some pages from a journal scattered everywhere.")])
	elif first:
		lines.append([p1, "Ok, was there anything useful in the pages?"])
	elif told_a:   # back for Vishnu's pages
		if RPG.has_flag("gym/debrief_skip_b"):
			lines.append([p1, "Did you actually read the rest of the pages this time?"])   # FILLER
			lines.append([who, "Yeah."])   # FILLER
		else:
			lines.append([p1, "Did you find any more pages?"])
			lines.append([who, "The rest of it was locked in the robotics room, a key on the key ring got me in."])
	else:   # back for the desk pages, Vishnu's already told
		lines.append([p1, "Did you actually read the rest of the pages this time?"])   # FILLER
		lines.append([who, "Yeah."])   # FILLER
	# --- nothing read at all
	if not new_a and not new_b:
		lines.append_array([
			[p1, "Did you read the pages?"],
			[who, "…"],
			[p1, "Bro."],
		])
		RPG.set_flag("gym/debrief_bro")
	# --- the desk pages: the Warden talk
	elif new_a:
		lines.append_array([
			[who, "There’s references to a guy they call [b]“the Warden.”[/b] I think he imprisoned everyone in the school and began torturing them."],
			[who, "It was talking about how he kept cut wounds open on all the women, this guy is seriously demented."],
			[p2, "Why would someone do that?"],
			[p1, "There’s lots of sick freaks out there, it could just be some psychopath."],
			[who, "I’m not sure about that. The author said that the day he arrived, he rounded up the people he felt “wronged him.”"],
			[who, "This might be personal."],
			[p1, "…"],
			[p1, "If he has something against this school, could he have something against us?"],
			[p1, "Is he the one who brought us here?"],
		])
		if new_b:
			# both sets read before this talk: straight on into Vishnu's journal
			lines.append_array([
				[who, "I don’t know. But there was a second set of pages on the other side of a locked door."],
				[who, "I was able to use a key on the key ring to open it."],
			])
			lines.append_array(_vishnu_lines(who, p1, p2))
			lines.append([p1, "If we know what happened at this school, maybe we can find out why we’re here…"])
			RPG.set_flag("gym/debrief_vishnu")
		elif told_b:
			lines.append([who, "I don’t know. But if Vishnu and the others really got out, maybe they do."])   # FILLER
		elif RPG.has_flag("office/door_open"):
			# the back room's open but its pages weren't read
			lines.append_array([
				[who, "I don’t know. There were more pages in the robotics room too."],   # FILLER
				[p1, "Did you read those?"],   # FILLER
				[who, "…"],   # FILLER
				[p1, "Bro."],   # FILLER
				["sanjeev", "There must be more to this. If this really is just a prison, why is it so quiet?"],
			])
			RPG.set_flag("gym/debrief_skip_b")
		else:
			lines.append([who, "I don’t know. It looked like there were more pages past the door to the robotics room, but it was locked."])
			# Already carrying the key: skip "keep an eye out for that key" (it wouldn't make sense).
			if not _has_office_key():
				lines.append([lead, "Let’s keep an eye out for that key. This is the closest thing we have to a lead."])
			lines.append(["sanjeev", "There must be more to this. If this really is just a prison, why is it so quiet?"])
		RPG.set_flag("gym/return_talk")
	# --- only Vishnu's pages are new
	else:
		if first:
			lines.append([who, "I only read the ones in the robotics room."])   # FILLER
		lines.append_array(_vishnu_lines(who, p1, p2))
		lines.append([p1, "If we can figure out what happened at this school, maybe we can figure out why we’re here…"])
		if not told_a:
			lines.append_array([
				[p1, "What about the rest of the pages?"],   # FILLER
				[who, "…"],   # FILLER
				[p1, "Bro."],   # FILLER
			])
			RPG.set_flag("gym/debrief_skip_a")
		RPG.set_flag("gym/debrief_vishnu")
	await level.say_lines(lines)
	_hold(false)


## Vishnu's journal, shared by both debriefs that cover the back room.
func _vishnu_lines(who: String, p1: String, p2: String) -> Array:
	return [
		[who, "It was Vishnu’s journal."],
		[p2, "Vishnu? He was here?"],
		[who, "Yeah. It seems that the people here ultimately decided to escape."],
		["joseph", "That could be the reason the school is deserted!"],
		[p1, "If they got out, maybe we can figure out where they went."],
	]


## The gym: Mabel, standing around with her hands behind her back, spots the party: "!" over her
## head, a little hop, and she runs over to the leader. Martin is still writing the rest; the scene
## stops after Sanjeev's "You're still studying here?" and hands control back (the fight is still on).
const REVEAL := preload("res://assets/sfx/reveal_sting.wav")
const DOOR_OPEN := preload("res://assets/sfx/door_open.wav")
const RISER := preload("res://assets/sfx/tv_static.wav")   # analog TV static creeping in
const WHISTLE := preload("res://assets/sfx/whistle_blast_1.wav")


func _mabel() -> void:
	var mabel: AnimatedSprite2D = level.npcs.get("mabel")
	if mabel == null or RPG.has_flag("gym/mabel_met"):
		return
	RPG.set_flag("gym/mabel_met")
	_hold(true)
	var lead: PartyMember = level.player
	for m in [lead] + level.followers:
		m.face_towards(mabel.position.x)
	await _pop(mabel, "!", 300.0, CLOTH_TURN)
	# she runs over and stops in front of the leader
	var to := lead.position.x + (-110.0 if mabel.position.x < lead.position.x else 110.0)
	mabel.flip_h = to < mabel.position.x
	mabel.play(&"run")
	_sfx(RUN_STEPS, -6.0)
	var tw := create_tween()
	tw.tween_property(mabel, "position:x", to, absf(to - mabel.position.x) / 520.0)
	await tw.finished
	mabel.play(&"stand")
	var lead_name: String = String(Game.PARTY_INFO[lead.id]["name"]).to_upper()
	# Dr. Sris only comes up if Ben kept digging and they found him.
	var shadow_line := "Sanjeev, we saw the rotting corpse of our Calculus BC professor outside and I can disappear into my own shadow." \
		if RPG.has_flag("courtyard/found_sris") else "Sanjeev, I can disappear into my own shadow."
	await level.say_lines([
		["mabel", lead_name + "!"],
		["player", "Umm, Mabel?"],
		["mabel", "Yes, silly, of course it’s me!"],
		["player", "Why are you here? And why do you look so… young?"],
		["mabel", "What do you mean?"],
	])
	await _pop(mabel, "?", 300.0, CLOTH_TURN_2)
	await level.say_lines([
		["joseph", "Wait, I’m sorry—"],
		["joseph", "I don’t want to be rude, but there’s some serious voodoo shit going on here."],
		["joseph", "Mabel, you’re supposed to be like super washed up."],
		["sanjeev", "JOSEPH!!!"],
		["sanjeev", "YOU CAN’T JUST SAY THAT TO A LADY!"],
		["ben", shadow_line],
		["ben", "I think there’s more important things we need to worry about."],
		["ben", "Mabel, you need to answer our question. Why don’t you look like a Mid-Tier Becky?"],
		["mabel", "…"],
		["mabel", "What are you talking about?"],
	])
	_sfx(REVEAL, -3.0)
	level.shake(0.5, 4.0)
	await level.say_lines([
		["mabel", "How can I be washed up at [b]18[/b]?"],
		["ben", "Did you just say…"],
		["ben", "You’re [b]18 years old[/b]?"],
		["mabel", "Yeah, last time I checked…"],
		["joseph", "That’s not possible… you’re graduating from USC this year!!"],
		["mabel", "What?"],
		["mabel", "But I haven’t even graduated from GSSM yet?"],
		["sanjeev", "You’re still studying here?"],
		["mabel", "Of course I am. So are you guys."],
		["sanjeev", "Mabel, have you seen the state of this school? It’s completely abandoned! There’s no one here!"],
		["sanjeev", "You’re the first person we’ve run into all day."],
		["sanjeev", "What is going on?"],
		["sanjeev", "Where did everyone go?"],
		["mabel", "Guys… we’re all—"],
	])
	# She starts to lose it: the camera closes in on her while she trembles harder with every line.
	var cam: Camera2D = level._camera
	level.cam_focus = mabel
	var zoom := create_tween().set_parallel()
	zoom.tween_property(cam, "zoom", Vector2(2.1, 2.1), 9.0).set_trans(Tween.TRANS_SINE)
	zoom.tween_property(cam, "position:y", mabel.position.y - 140.0, 9.0).set_trans(Tween.TRANS_SINE)
	var home_x := mabel.position.x
	var shaking := {"amp": 1.0, "on": true}
	mabel.play(&"freak")
	_tremble(mabel, home_x, shaking)
	for line in ["We’re at school—", "We’re all classmates—", "We—", "We…"]:
		await level.say_lines([["mabel", line]])
		shaking["amp"] += 0.8
		mabel.speed_scale += 0.35
	# "Where did everyone…": types out slowly, shaking, can't be skipped, the suspense building
	# until Coach's whistle cuts it off.
	var box = level._talk_box
	var cps: float = box.chars_per_second
	box.chars_per_second = 3.6
	box.locked = true
	box.shake = 3.0
	var riser := _sfx(RISER, -6.0)
	shaking["amp"] = 6.0
	var npc: Dictionary = level.NPC_INFO["mabel"]
	box.say(npc["name"], npc["color"], "Where did everyone…", npc["pitch"], "mabel")
	await get_tree().create_timer(5.6).timeout
	_sfx(WHISTLE, 0.0)
	riser.stop()
	box.close()
	box.locked = false
	box.shake = 0.0
	box.chars_per_second = cps
	# Everything stops: she straightens up, the camera's back to normal.
	shaking["on"] = false
	zoom.kill()
	mabel.position.x = home_x
	mabel.speed_scale = 1.0
	mabel.play(&"freak_end")   # straightens up, hands behind her back
	cam.zoom = Vector2.ONE
	cam.position.y = 300.0
	level.cam_focus = null
	await get_tree().create_timer(1.6).timeout
	# Coach O'Connor walks in from the left, behind her, and stops next to her.
	var coach: AnimatedSprite2D = level.make_actor("coach")
	coach.position.x = cam.position.x - 600.0
	level._party.add_child(coach)
	level._party.move_child(coach, 0)
	await _actor_walk(coach, mabel.position.x - 120.0, 170.0)
	mabel.play(&"stand")
	await level.say_lines([
		[COACH, "Mabel. Kevius is waiting for you by the volleyballs. Go ahead and warm up with some passes."],
	])
	await level.say_lines([["mabel", "Ok coach!"]])
	# Off she goes to the volleyball bin (left, out of frame), not a care in the world. Coach stays.
	var off := cam.position.x - 620.0
	_actor_walk(mabel, off, 150.0)
	await get_tree().create_timer(1.0).timeout
	coach.flip_h = false   # back to the party
	await level.say_lines([
		[COACH, "Sorry about that fellas. Mabel just gets a little… confused sometimes."],
		[COACH, "How have you boys been? Did you bring good news?"],
		["player", "I’m sorry coach, what good news were you… expecting from us?"],
		[COACH, "…"],
		[COACH, "Are you boys alright?"],
		["sanjeev", "To be completely honest, we don’t really know what we’re doing here."],
		["sanjeev", "We just kind of woke up in the courtyard with these outfits on."],
		["sanjeev", "We haven’t been to this school since graduation."],
		[COACH, "…"],
	])
	mabel.visible = false
	# "I see what's going on here…": slow, the dots hanging
	var box2 = level._talk_box
	var cps2: float = box2.chars_per_second
	box2.chars_per_second = 14.0
	box2.slow_tail = 3
	box2.slow_cps = 1.6
	box2.locked = true   # no skipping the build-up
	var said := {"done": false}
	var say_it := func() -> void:
		await level.say_lines([[COACH, "I see what’s going on here..."]])
		said["done"] = true
	say_it.call()
	while box2.typing():
		await get_tree().process_frame
	await get_tree().create_timer(0.7).timeout
	box2.locked = false
	box2.slow_tail = 0
	box2.chars_per_second = cps2
	while not said["done"]:
		await get_tree().process_frame
	# He laughs from here until "...embarrassing yourselves like that!"
	var laughing := {"on": true}
	_laugh_sound(laughing)
	var face0: bool = coach.flip_h
	if coach.sprite_frames.has_animation(&"laugh"):
		coach.flip_h = false   # faces the camera
		coach.play(&"laugh")
	else:
		_laugh(coach, laughing)
	await level.say_lines([
		[COACH, "YOU BOYS MUST HAVE TAKEN QUITE THE BEATING OUT THERE, HUH?"],
		["joseph", "We all DID wake up with killer headaches…"],
		[COACH, "HAHAHAHAHA!"],
		[COACH, "You can’t be going out there embarrassing yourselves like that!"],
	])
	laughing["on"] = false
	coach.flip_h = face0
	coach.play(&"idle")
	await level.say_lines([
		[COACH, "Oh man, I’ll tell y’all what—"],
		[COACH, "Why don’t we do a little sparring to sharpen up those fighting skills of yours—that’ll probably jog your memories!"],
		["joseph", "I don’t know if that’s the best idea—"],
		[COACH, "Alright glizzy boy, you’re first!"],
	])
	# He runs at Joseph, and the screen cuts into the fight: Coach's spar, Joseph up front.
	var jo := _member("joseph")
	var has_run: bool = coach.sprite_frames.has_animation(&"run")
	if not has_run:
		coach.speed_scale = 2.0
	_actor_walk(coach, jo.position.x - 60.0 if jo else coach.position.x + 300.0, 520.0, &"run" if has_run else &"walk")
	await get_tree().create_timer(0.35).timeout
	await Game.fade_to(1.0, 0.3)
	coach.queue_free()
	level.build_npcs()
	_hold(false)
	# Coach's spar is the game's tutorial, its own practice "battle": "gym_spar" in rpg_stats.json
	# (the battle thread's: Joseph alone up front, Ben and Sanjeev watching, Coach's lesson). It sets
	# gym/spar; the real gym fight (past the volleyball bin) only comes after it.
	if RPG.stats["battles"].has("gym_spar"):
		await Game.fade_to(0.0, 0.01)
		await level.start_battle_spec({"id": "spar", "kind": "battle", "battle": "gym_spar"})
	else:
		RPG.set_flag("gym/spar")   # not built yet: straight back to the gym
		level.build_npcs()
		await get_tree().create_timer(0.6).timeout
		await Game.fade_to(0.0, 0.5)
	await _post_spar()


const COACH := "coach"
const MENU := preload("res://scripts/ui/game_menu.gd")
const DIALOGUE := preload("res://scripts/gssm/dialogue_tree.gd")


## A few steps away from Coach after the level up: the group compares notes. Then free roam.
func _group_talk() -> void:
	if RPG.has_flag("gym/group_talk"):
		return
	RPG.set_flag("gym/group_talk")
	_hold(true)
	_face_each_other()
	# the first to answer is Sanjeev (Joseph when Sanjeev leads)
	var guy1 := "joseph" if level.player.id == "sanjeev" else "sanjeev"
	await level.say_lines([
		["player", "So…"],
		["player", "Does anyone know what news he’s talking about?"],
		[guy1, "I have no idea, why was he acting like he knew us?"],
		["joseph", "I mean, he DOES know us, but he was talking to us like we’re supposed to know what’s going on here."],
		["joseph", "I think we should just come clean and tell him we don’t know what’s going on."],
		["joseph", "I don’t think we have amnesia."],
		["joseph", "I mean, I don’t know about YOU guys but I feel like my memories are complete."],
		["joseph", "They just don’t line up with what we’re seeing here."],
		["ben", "Yeah, we all know who Mabel is."],
		["ben", "And her foid ass is NOT 18."],
		["sanjeev", "Should we really let Coach O’Connor know that?"],
		["sanjeev", "It seems the only reason he’s being friendly is because he thinks we really DID lose our memories."],
		["joseph", "And let’s not forget Mabel’s freakout earlier."],
		["ben", "We don’t know what’s going on, but everyone thinks that we do."],
		["ben", "I don’t think we should reveal our cards too early."],
		["ben", "Let’s try to gather some information first."],
	])
	_hold(false)


## The leader turns to the others, the others to the leader.
func _face_each_other() -> void:
	var lead: PartyMember = level.player
	var avg := 0.0
	for f in level.followers:
		avg += f.position.x
		f.face_towards(lead.position.x)
	if not level.followers.is_empty():
		lead.face_towards(avg / level.followers.size())


## Talking to Kevius at the bin: his dialogue tree (data/dialogue/kevius.json).
func _kevius_talk() -> void:
	var ev := await _bin_talk("kevius", "kevius_bin", 1)
	if ev == "kevius_freak":
		await _kevius_freak()


## A talk at the volleyball bin: they stop passing and turn to the group, who line up on one
## side of them (side -1 left, 1 right: Mabel's left keeps them off Kevius), then the tree plays
## (data/dialogue/<tree>.json). Afterwards they go back to passing, unless it ended in an event.
func _bin_talk(tree: String, npc_id: String, side: int, at_bin := true, lines: Array = []) -> String:
	var npc: AnimatedSprite2D = level.npcs.get(npc_id)
	_hold(true)
	var balls: Array = []
	for k in level.npcs.keys():
		if String(k).begins_with("_ball") and at_bin:
			balls.append(level.npcs[k])
			level.npcs[k].visible = false
	var bin_npcs: Array = []
	for id in (["mabel_bin", "kevius_bin", "mabel_bin2", "kevius_bin2"] if at_bin else []):
		if level.npcs.has(id):
			var n: AnimatedSprite2D = level.npcs[id]
			bin_npcs.append(n)
			# just standing there, looking straight ahead (the ready stance if there's no such art)
			n.play(&"stand" if n.sprite_frames.has_animation(&"stand") else &"idle")
			n.flip_h = false
	if npc:
		npc.flip_h = side < 0               # face the group
		var order: Array = [level.player] + level.followers
		for i in order.size():
			var m: PartyMember = order[i]
			var to := npc.position.x + side * (115.0 + 72.0 * i)
			_walk_to(m, to)
		await get_tree().create_timer(0.1).timeout
		while order.any(func(m: PartyMember) -> bool: return m.sprite.animation == &"walk"):
			await get_tree().process_frame
		for m: PartyMember in order:
			m.face_towards(npc.position.x)
	var ev := ""
	if lines.is_empty():
		var talk := DIALOGUE.new()
		talk.level = level
		add_child(talk)
		ev = await talk.run(tree)
		talk.queue_free()
	else:
		await level.say_lines(lines)
	if ev == "":
		for b in balls:
			if is_instance_valid(b):
				b.visible = true
		for n: AnimatedSprite2D in bin_npcs:
			n.play(&"warmup")
			n.flip_h = false   # Mabel's warm-up faces right, Kevius's left
	_hold(false)
	return ev


## "The whole school is in ruins": Kevius loses it like Mabel did, Coach's whistle cuts him off,
## and the gym fight starts.
func _kevius_freak() -> void:
	var kev: AnimatedSprite2D = level.npcs.get("kevius_bin")
	var mabel: AnimatedSprite2D = level.npcs.get("mabel_bin")
	if kev == null:
		await level.start_battle_thing("fight")
		return
	_hold(true)
	var cam: Camera2D = level._camera
	level.cam_focus = kev
	var zoom := create_tween().set_parallel()
	zoom.tween_property(cam, "zoom", Vector2(2.0, 2.0), 7.0).set_trans(Tween.TRANS_SINE)
	zoom.tween_property(cam, "position:y", kev.position.y - 150.0, 7.0).set_trans(Tween.TRANS_SINE)
	var home_x := kev.position.x
	var shaking := {"amp": 1.2, "on": true}
	kev.play(&"idle")
	_tremble(kev, home_x, shaking)
	for line in ["You—", "You—", "You’re lying—"]:
		await level.say_lines([["kevius", line]])
		shaking["amp"] += 1.0
		kev.speed_scale += 0.4
	# "It's—": slow, shaking, can't be skipped, until the whistle
	var box = level._talk_box
	var cps: float = box.chars_per_second
	box.chars_per_second = 2.4
	box.locked = true
	box.shake = 3.0
	var riser := _sfx(RISER, -6.0)
	shaking["amp"] = 6.0
	var npc: Dictionary = level.NPC_INFO["kevius"]
	box.say(npc["name"], npc["color"], "It’s—", npc["pitch"], "kevius")
	await get_tree().create_timer(3.2).timeout
	_sfx(WHISTLE, 0.0)
	riser.stop()
	box.close()
	box.locked = false
	box.shake = 0.0
	box.chars_per_second = cps
	# Everything stops. Mabel and Kevius drop what they're doing and stand ready.
	shaking["on"] = false
	zoom.kill()
	kev.position.x = home_x
	kev.speed_scale = 1.0
	for k in level.npcs.keys():
		if String(k).begins_with("_ball"):
			level.npcs[k].queue_free()
			level.npcs.erase(k)
	kev.play(&"idle")
	if mabel:
		mabel.play(&"idle")
	cam.zoom = Vector2.ONE
	cam.position.y = 300.0
	level.cam_focus = null
	await get_tree().create_timer(1.4).timeout
	await _subtlety()
	# Coach walks over and stops on the other side of the group: they're boxed in.
	var coach: AnimatedSprite2D = level.npcs.get("coach_gym")
	var party: Array = [level.player] + level.followers
	var far := 0.0
	for m: PartyMember in party:
		far = maxf(far, m.position.x)
	if coach:
		await _actor_walk(coach, far + 120.0, 170.0)
		coach.flip_h = true
		for m: PartyMember in party:
			m.face_towards(coach.position.x)
	await level.say_lines([
		[COACH, "…"],
		[COACH, "I don’t know what you are."],
		[COACH, "Some sort of shapeshifter, or maybe you’re using illusion magic."],
		[COACH, "But it’s obvious now that you’re not who you appear to be."],
		[COACH, "Whatever you are, you want to get into the school I’m protecting."],
		[COACH, "So you must die."],
	])
	await _charge(coach, [kev, mabel])


## "So much for subtlety": Ben says it (Sanjeev when Ben leads).
func _subtlety() -> void:
	var lead_name := String(Game.PARTY_INFO[level.player.id]["name"]).capitalize()
	await level.say_lines([["sanjeev" if level.player.id == "ben" else "ben", "So much for subtlety, " + lead_name + "."]])


## Coach blows his whistle and he, Mabel and Kevius run at the group: cut to the gym fight.
func _charge(coach: AnimatedSprite2D, team: Array) -> void:
	await _blow(coach)
	var party: Array = [level.player] + level.followers
	var mid := 0.0
	for m: PartyMember in party:
		mid += m.position.x
	mid /= party.size()
	for a in [coach] + team:
		var n: AnimatedSprite2D = a
		if n == null:
			continue
		n.flip_h = mid < n.position.x
		n.play(&"run" if n.sprite_frames.has_animation(&"run") else &"walk")
		if not n.sprite_frames.has_animation(&"run"):
			n.speed_scale = 2.0
		var tw := create_tween()
		tw.tween_property(n, "position:x", mid + (40.0 if n.position.x > mid else -40.0), 0.7)
	await get_tree().create_timer(0.45).timeout
	await Game.fade_to(1.0, 0.25)
	_hold(false)
	for n in [coach] + team:
		if n:
			n.speed_scale = 1.0
	Game.fade_to(0.0, 0.3)
	await level.start_battle_thing("fight")
	level.refresh_decals()   # the chain comes off the exit doors
	if RPG.has_flag("gym/fight"):
		await _freed()


## After the gym fight: Mabel and Kevius, out from under Coach's whistle, come running back in from
## the right with no idea where they are. Then the busted exit doors light up: the way on.
func _freed() -> void:
	if RPG.has_flag("gym/freed"):
		return
	level._begin()   # the fight just ended and handed control back: take it again for the scene
	_hold(true)
	var party: Array = [level.player] + level.followers
	var right := -INF
	for m: PartyMember in party:
		right = maxf(right, m.position.x)
		m.face(1)
	var cam: Camera2D = level._camera
	var mabel: AnimatedSprite2D = level.make_actor("mabel")
	var kev: AnimatedSprite2D = level.make_actor("kevius")
	mabel.position = Vector2(cam.position.x + 640.0, level.GROUND_Y)
	kev.position = Vector2(cam.position.x + 740.0, level.GROUND_Y)
	for a in [mabel, kev]:
		level._party.add_child(a)
		level._party.move_child(a, 0)   # behind the party, so they pass behind them on the way back
	await get_tree().create_timer(0.6).timeout
	var mx := right + 140.0
	var kx := right + 230.0
	if kx > 1590.0 and mx < 1900.0:   # not on top of the star player's body (bg x 408-468)
		mx = right + 105.0             # they run past her and stop between her and the party
		kx = mx + 85.0
		if kx > 1625.0:                # no room on this side: just past her instead
			mx = 1910.0
			kx = 2000.0
	# Frame everyone: the camera eases over to the middle of the party and the two of them.
	var left := INF
	for m: PartyMember in party:
		left = minf(left, m.position.x)
	var focus := Node2D.new()
	focus.position.x = cam.position.x
	level.add_child(focus)
	level.cam_focus = focus
	create_tween().tween_property(focus, "position:x", (left + kx) / 2.0, 1.2).set_trans(Tween.TRANS_SINE)
	_actor_walk(kev, kx, 260.0, &"run" if kev.sprite_frames.has_animation(&"run") else &"walk")
	await _actor_walk(mabel, mx, 260.0, &"run" if mabel.sprite_frames.has_animation(&"run") else &"walk")
	while kev.animation != &"idle":
		await get_tree().process_frame
	await level.say_lines([
		["mabel", "Guys? What happened??"],
		["ben", "Oh shit."],
		["ben", "Are you guys feeling alright?"],
		["ben", "Sorry about that ass whooping we just gave you."],
		["kevius", "What’s going on here, the school is, like, in ruins."],
		["joseph", "I think that mind binding spell was broken when Anne-Hacket gored Coach O’Connor!"],
		["sanjeev", "Don’t get any ideas, fat ass."],
		["ben", "Guys— honestly we’re not really too sure how long you’ve been here or what’s going on."],
		["ben", "You guys thought you were still in high school."],
		["kevius", "I think it’s starting to come back to me…"],
		["kevius", "[b]The Warden[/b]…"],
		["kevius", "…"],
		["kevius", "FUCK!"],
		["kevius", "I’m sorry. I can’t remember anything."],
		["mabel", "Same here, I’m sorry guys."],
		["mabel", "But the part about us being in high school wasn’t part of the spell, we really are juniors. Or, well, we were. Before…"],
		["mabel", "… All of this."],
		["kevius", "I’m sorry, I wish we could tell you more…"],
		["kevius", "But it feels like my memories are hidden in a locked folder inside my head."],
		["sanjeev", "I don’t know how I know this, but I recognize the presence of the same stuff I feel when I cast those spells earlier."],
		["sanjeev", "I think Coach O’Connor put a mind lock spell on their memories of what happened at this school."],
		["joseph", "Sweet!"],
		["joseph", "If it’s just a spell, then you can reverse it, right?"],
		["sanjeev", "Dude, I have no idea what the fuck is going on here."],
		["sanjeev", "I woke up at the same time as you, Joseph."],
		["sanjeev", "I don’t even know where I would start."],
		["ben", "If you can’t fix this mind spell, why do you even have that blue robe and tiny wizard hat? Flip through your little spell book."],
		["sanjeev", "I ALREADY DID. I WAS READING FROM IT TO CHANNEL FIRE AND LIGHTNING."],
		["sanjeev", "THERE’S NOTHING ELSE!"],
		["mabel", "Wait… If you’re looking for spells…"],
		["mabel", "You might be able to find some in your old room upstairs?"],
		["joseph", "How do you know that there are spells in there?"],
		["mabel", "I’m not sure… It’s blurry…"],
		["mabel", "But I think you told me once that if I let you crack during interviz you would let me see Sanjeev’s spell collections?"],
		["joseph", "…"],
		["joseph", "I don’t think that was me."],
		["mabel", "No, actually, that memory is clear now that I think about it."],
		["mabel", "You definitely said that."],
		["joseph", "…"],
		["ben", "Well, we might not know what’s happening here, but at least we know we can count on Joseph being pathetic."],
		["mabel", "If you can find a way to undo the mind lock spell, let me know."],
		["mabel", "I want to remember what’s going on."],
		["kevius", "Same goes for me."],
		["kevius", "And if we can remember what’s going on, we can fill you guys in."],
		["kevius", "It’s a win-win."],
		["kevius", "We’ll be here if you find anything."],
	])
	# Back to the volleyballs, while the camera finds the doors.
	_actor_walk(mabel, 520.0, 170.0)
	_actor_walk(kev, 660.0, 170.0)
	# The busted doors on the left light up: the way into the rest of the school.
	var pan := create_tween()
	pan.tween_property(focus, "position:x", 140.0, 1.4).set_trans(Tween.TRANS_SINE)
	await pan.finished
	RPG.set_flag("gym/freed")
	_sfx(DOOR_OPEN, -6.0)
	level.glow_show = "hall_door"
	level._build_marks()
	# the doors glow for a second, then the camera goes straight back (no waiting on the volleyball
	# players: they finish walking to the bin on their own)
	await get_tree().create_timer(1.0).timeout
	level.cam_focus = null
	level.glow_show = ""
	focus.queue_free()
	_hold(false)
	_back_to_volleyballs(mabel, kev)


## Mabel and Kevius finish walking back to the bin, then turn back into the passing NPCs.
func _back_to_volleyballs(mabel: AnimatedSprite2D, kev: AnimatedSprite2D) -> void:
	while is_instance_valid(mabel) and is_instance_valid(kev) and (mabel.animation != &"idle" or kev.animation != &"idle"):
		await get_tree().process_frame
	if not is_instance_valid(mabel) or not is_instance_valid(kev):
		return
	level.build_npcs()   # passing the ball at the bin again
	mabel.queue_free()
	kev.queue_free()


## Coach's whistle: the "whistle" animation if he has it, and the blast.
func _blow(coach: AnimatedSprite2D) -> void:
	if coach and coach.sprite_frames.has_animation(&"whistle"):
		coach.play(&"whistle")
	await get_tree().create_timer(0.25).timeout
	_sfx(WHISTLE, 0.0)
	await get_tree().create_timer(0.8).timeout
	if coach:
		coach.play(&"idle")


## Talking to Coach got too close: "You almost had me." He whistles Mabel and Kevius over behind
## the group, calls them out, and the gym fight starts.
func _coach_confront() -> void:
	var coach: AnimatedSprite2D = level.npcs.get("coach_gym")
	var mabel: AnimatedSprite2D = level.npcs.get("mabel_bin")
	var kev: AnimatedSprite2D = level.npcs.get("kevius_bin")
	_hold(true)
	await level.say_lines([["player", "What do you mean?"]])
	await _blow(coach)
	# Mabel and Kevius drop the ball and walk over, stopping behind the group: boxed in.
	for k in level.npcs.keys():
		if String(k).begins_with("_ball"):
			level.npcs[k].queue_free()
			level.npcs.erase(k)
	var party: Array = [level.player] + level.followers
	var far := 0.0
	for m: PartyMember in party:
		far = maxf(far, m.position.x)
	var spots := [far + 110.0, far + 190.0]
	var team := [kev, mabel]
	for i in 2:
		var n: AnimatedSprite2D = team[i]
		if n == null:
			continue
		level._party.move_child(n, 0)   # behind the group as they pass
		_actor_walk(n, spots[i], 230.0)
	await get_tree().create_timer(absf(spots[1] - 520.0) / 230.0 + 0.1).timeout
	for n in team:
		if n:
			n.flip_h = true   # facing the group
			n.play(&"idle")
	await level.say_lines([
		["player", "…"],
		["player", "Is everything alright?"],
		[COACH, "…"],
		[COACH, "You can’t fool me."],
		[COACH, "Whatever shapeshifting or illusion magic you’ve got going on, it wasn’t good enough."],
	])
	await _subtlety()
	await _charge(coach, team)


## After the spar: back in the gym with Coach in front of the group. Everyone levels up, and Coach
## walks the player through the menu: the LEVEL UP note, picking someone, their moves, the upgrade
## panel and spending the points. Then free roam. Plays once (gym/levelup_tut); a reload partway
## through starts it again, and the level up itself is only given once (gym/spar_xp).
func _post_spar() -> void:
	if RPG.has_flag("gym/levelup_tut"):
		return
	_hold(true)
	await Game.fade_to(1.0, 0.3)
	level.build_npcs()
	var coach: Node2D = level.npcs.get("coach_gym")
	var cx: float = coach.position.x if coach else 1340.0
	var order: Array = [level.player] + level.followers
	for i in order.size():
		var m: PartyMember = order[i]
		m.position.x = cx + 130.0 + i * 70.0
		m.face(-1)
		m.sprite.play(&"idle")
	level.cam_focus = null
	await get_tree().create_timer(0.3).timeout
	await Game.fade_to(0.0, 0.5)
	if not RPG.has_flag("gym/spar_xp"):
		if not RPG.any_level_up():
			RPG.level_up_all()   # level 0 to 1: the party's first level up
		RPG.set_flag("gym/spar_xp")
	if RPG.any_level_up():
		await level.say_lines([
			[COACH, "It looks like you all leveled up! Why don’t you guys go ahead and invest your points how you’d like?"],
		])
		await _menu_walkthrough()
	await level.say_lines([
		[COACH, "You can upgrade everyone else whenever you want."],
		[COACH, "Why don’t you get your thoughts together and come see me whenever you’re ready?"],
	])
	RPG.set_flag("gym/levelup_tut")
	_hold(false)


func _menu_walkthrough() -> void:
	# Flash which key opens the menu, and wait for it.
	var layer := CanvasLayer.new()
	layer.layer = 30
	level.add_child(layer)
	var l := Label.new()
	l.text = "PRESS  TAB  TO OPEN THE MENU"
	l.add_theme_font_override("font", load("res://assets/fonts/PressStart2P-Regular.ttf"))
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, 250)
	l.size = Vector2(1024, 40)
	layer.add_child(l)
	var t0 := Time.get_ticks_msec()
	while not (Input.is_physical_key_pressed(KEY_TAB) or Input.is_physical_key_pressed(KEY_M) or Input.is_key_pressed(KEY_TAB)):
		l.modulate.a = 1.0 if ((Time.get_ticks_msec() - t0) / 350) % 2 == 0 else 0.15
		await get_tree().process_frame
	layer.queue_free()
	Game.play_select()
	var menu = MENU.new()
	menu.tutorial = true
	level.add_child(menu)
	var tb: CanvasLayer = level._talk_box
	var tb_layer := tb.layer
	tb.layer = 45   # Coach talks over the menu: at the bottom over the party list (its 4th row is
	tb.set_bottom(true)   # empty), back at the top on someone's page (the points are low)
	await get_tree().process_frame
	menu.highlight("levelup")
	await level.say_lines([[COACH, "If a character has a level up available, you’ll see it here."]])
	menu.highlight("")
	await level.say_lines([[COACH, "Go ahead and choose your upgrade."]])
	await _let(menu, ["move", "open"])
	var who: String = await menu.picked
	menu.allow = []
	menu.lock_upgrade()
	menu.highlight("moves")   # the moves sit at the top of their panel: the box stays at the bottom
	await level.say_lines([[COACH, "This is a list of your moves with short descriptions if you ever want to check them outside of battle."]])
	tb.set_bottom(false)   # the points sit at the bottom of theirs
	menu.highlight("upgrade")
	await level.say_lines([[COACH, "And the upgrade menu is right here next to it."]])
	await _let(menu, ["upgrade"])
	await menu.upgrade_opened
	menu.allow = []
	menu.highlight("")
	await level.say_lines([[COACH, "Remember! There is a level cap, so there is a limit to how many points you will get. Invest wisely!"]])
	await _let(menu, ["spend"])
	await menu.leveled
	Game.log_beat("story: level-up walkthrough, %s levelled" % who)
	menu.allow = []
	await get_tree().create_timer(0.6).timeout
	tb.layer = tb_layer
	tb.set_bottom(false)
	menu.queue_free()
	await get_tree().process_frame


## Opens the menu to the player a couple of frames after a line closes, so the key that closed it
## doesn't also press something in the menu.
func _let(menu: Node, what: Array) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	menu.allow = what


## Coach O'Connor's old-man belly laugh under his lines: takes back to back (never the same one twice
## in a row) while state["on"], then the last one fades out.
const COACH_LAUGHS := [
	preload("res://assets/sfx/coach_laugh_1.wav"), preload("res://assets/sfx/coach_laugh_2.wav"),
	preload("res://assets/sfx/coach_laugh_3.wav"), preload("res://assets/sfx/coach_laugh_4.wav"),
]


func _laugh_sound(state: Dictionary) -> void:
	var last := -1
	var p: AudioStreamPlayer = null
	while state["on"]:
		var i := randi() % COACH_LAUGHS.size()
		if i == last:
			i = (i + 1) % COACH_LAUGHS.size()
		last = i
		p = _sfx(COACH_LAUGHS[i], -6.0)
		p.pitch_scale = randf_range(0.97, 1.03)
		var left: float = COACH_LAUGHS[i].get_length() - 0.7   # the next take comes in over the tail
		while left > 0.0 and state["on"]:
			await get_tree().process_frame
			left -= get_process_delta_time()
	if p and is_instance_valid(p) and p.playing:
		var tw := p.create_tween()
		tw.tween_property(p, "volume_db", -40.0, 0.5)
		tw.tween_callback(p.queue_free)


## Fallback laugh if an actor has no "laugh" art: he bobs up and down.
func _laugh(who: Node2D, state: Dictionary) -> void:
	var y0 := who.position.y
	while state["on"] and is_instance_valid(who):
		var tw := create_tween()
		tw.tween_property(who, "position:y", y0 - 6.0, 0.08)
		tw.tween_property(who, "position:y", y0, 0.08)
		await tw.finished
	if is_instance_valid(who):
		who.position.y = y0


func _tremble(who: Node2D, home_x: float, state: Dictionary) -> void:
	while state["on"] and is_instance_valid(who):
		who.position.x = home_x + randf_range(-1.0, 1.0) * float(state["amp"])
		await get_tree().create_timer(0.04).timeout


func _actor_walk(who: AnimatedSprite2D, x: float, speed: float, anim: StringName = &"walk") -> void:
	who.flip_h = x < who.position.x
	who.play(anim)
	var tw := create_tween()
	tw.tween_property(who, "position:x", x, absf(x - who.position.x) / speed)
	await tw.finished
	who.play(&"idle")


## A "!" or "?" over someone's head, while they hop twice ("oh, what's that?"), with a real foley
## sound if one is given (a clothes rustle as they turn, etc.; tools/sfx_recorded/build_foley.py).
func _pop(who: Node2D, mark: String, above := 300.0, sound: AudioStream = null) -> void:
	if sound != null:
		_sfx(sound, -4.0)
	var l := Label.new()
	l.text = mark
	l.add_theme_font_override("font", load("res://assets/fonts/PressStart2P-Regular.ttf"))
	l.add_theme_font_size_override("font_size", 40)
	l.add_theme_color_override("font_color", Color(1, 0.92, 0.3) if mark == "!" else Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
	l.position = Vector2(who.position.x - 18.0, who.position.y - above)
	level.add_child(l)
	var y0 := who.position.y
	var tw := create_tween()
	for k in 2:
		tw.tween_property(who, "position:y", y0 - 16.0, 0.09).set_ease(Tween.EASE_OUT)
		tw.tween_property(who, "position:y", y0, 0.09).set_ease(Tween.EASE_IN)
	await tw.finished
	await get_tree().create_timer(0.5).timeout
	l.queue_free()


## The goblins' attack cue: no hop. A blood-red "!" slams down over the head with a jolt of shake,
## and a real foley sound if one is given (blades drawn, clothes rustle).
func _alert(who: Node2D, above := 300.0, sound: AudioStream = null) -> void:
	if sound != null:
		_sfx(sound, -3.0)
	level.shake(0.18, 5.0)
	var l := Label.new()
	l.text = "!"
	l.add_theme_font_override("font", load("res://assets/fonts/PressStart2P-Regular.ttf"))
	l.add_theme_font_size_override("font_size", 44)
	l.add_theme_color_override("font_color", Color(0.78, 0.06, 0.06))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 12)
	level.add_child(l)
	l.reset_size()
	l.pivot_offset = l.size / 2.0
	l.position = Vector2(who.position.x - l.size.x / 2.0, who.position.y - above)
	l.scale = Vector2.ONE * 2.2
	l.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(l, "scale", Vector2.ONE, 0.08).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(l, "modulate:a", 1.0, 0.05)
	await get_tree().create_timer(0.75).timeout
	var out := create_tween()
	out.tween_property(l, "modulate:a", 0.0, 0.15)
	out.tween_callback(l.queue_free)


## Foley for the story scenes (tools/sfx_recorded/build_foley.py, CC0).
const CLOTH_TURN := preload("res://assets/sfx/cloth_turn.wav")
const CLOTH_TURN_2 := preload("res://assets/sfx/cloth_turn_2.wav")
const CLOTH_TURN_3 := preload("res://assets/sfx/cloth_turn_3.wav")
const RUN_STEPS := preload("res://assets/sfx/run_steps.wav")
const SCURRY := preload("res://assets/sfx/scurry.wav")
const DAGGERS_DRAWN := preload("res://assets/sfx/daggers_drawn.wav")
const STOMP_CHARGE := preload("res://assets/sfx/stomp_charge.wav")
const DESK_SLAM := preload("res://assets/sfx/desk_slam.wav")


func _sfx(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p


# ------------------------------------------------------------------ tunnel and office

func _rumble() -> void:
	var sfx := AudioStreamPlayer.new()
	sfx.stream = RUMBLE
	sfx.volume_db = -2.0
	add_child(sfx)
	sfx.play()
	sfx.finished.connect(sfx.queue_free)
	var p: PartyMember = level.player
	p.sprite.play(&"crouch_idle" if p.force_crouch else &"idle")   # in the tunnel he stays down
	# grit pouring down from the roof all along the screen
	for k in 4:
		_dust(Vector2(p.position.x - 360.0 + k * 240.0, 150.0), true)
	await level.shake(2.2, 9.0)
	await get_tree().create_timer(0.3).timeout


const KEY_RING := "Coach O'Connor's Key Ring"


## The Office Key (old saves) or Coach O'Connor's Key Ring from the gym fight: both open the back room.
func _has_office_key() -> bool:
	return int(RPG.items.get("Office Key", 0)) > 0 or int(RPG.items.get(KEY_RING, 0)) > 0


func _office_door() -> void:
	if _has_office_key():
		if int(RPG.items.get("Office Key", 0)) > 0:
			RPG.use_item("Office Key")
			level.toast("USED THE OFFICE KEY")
		else:
			RPG.use_item(KEY_RING)   # its job is done once the back room is open
			level.toast("USED COACH O'CONNOR'S KEY RING")
		RPG.set_flag("office/door_open")
		Game.log_beat("gssm: opened Dr. Parshall's back room")
		level.refresh_decals()
		level._refresh_bag()
		return
	await level.say_lines(LINES["door_locked"])


## Vishnu, slumped against the hallway wall just before the caf: he never got out. His close-up
## cuts in like Dr. Sris's, with the whine under it and the sting the first time.
func _vishnu_body() -> void:
	if not RPG.has_flag("west_hall/vishnu_seen"):
		await _vishnu_find()
		return
	RPG.set_flag("west_hall/vishnu_done")   # (saves from before the flies went quiet)
	await level.say_lines(LINES["vishnu_body"])   # just the line, no close-up


## The boys' dorm glass door with the RA Keycard: the card is used up, the reader beeps, the door
## swings open, and from then on it stands open (decal boys_door_open) as a plain door into the
## elevator room (boys_lobby).
## Ben and Sanjeev's AI system: accessed, it beeps and the hidden ladder slides down out of the ceiling
## hatch in the corner (the decal shows from the flag on); then it can be climbed to the 3rd floor.
## The Sanjeev Central Intelligence System (Martin, 2026-12-25): it finds the Memory Unlock spell, won't
## print it until Sanjeev proves he's Sanjeev, and puts up its security questions on its own screen
## (ComputerQuiz, over the game like the keypad). The answer is kept, so it picks up where you left off.
func _scis() -> void:
	if RPG.has_flag("white_room/scis_done"):
		await level.say_lines(LINES["scis_again"])
		return
	await level.say_lines(LINES["scis_hello"])
	_hold(true)
	var scr = preload("res://scripts/ui/computer_quiz.gd").new()
	level.add_child(scr)
	scr.show_question("QUESTION ONE!", "DID YOU EVER GET BIRTHDAY HEAD FROM KATHERINE!",
		["YES", "NOT ON MY BIRTHDAY...."])
	await get_tree().create_timer(1.2).timeout
	await level.say_lines(LINES["scis_q1"])
	await scr.pick(1)
	await level.say_lines([["computer", "CORRECT!"], ["computer", "QUESTION TWO!"]])
	scr.show_question("QUESTION TWO!", "WHEN YOU WAS CUDDLING WITH KATELYN, WERE YOU LOWKEY LITTLE SPOON.",
		["YES", "NO"])
	await get_tree().create_timer(1.2).timeout
	await level.say_lines(LINES["scis_q2"])
	await scr.pick(0)
	await level.say_lines(LINES["scis_q2_after"])
	scr.show_question("LAST QUESTION!", "HOW MANY FRONTSHOTS DID YOU GIVE KATELYN!", [])
	await get_tree().create_timer(2.2).timeout   # the cursor blinks, waiting
	await level.say_lines([["sanjeev", "…"]])
	await get_tree().create_timer(0.6).timeout
	await scr.type_answer("ONLY ONE")
	await level.say_lines(LINES["scis_confirmed"].slice(0, 2))
	scr.show_text("PRINTING...", "MEMORY UNLOCK SPELL")
	await get_tree().create_timer(1.0).timeout
	scr.queue_free()
	await level.say_lines(LINES["scis_confirmed"].slice(2))
	# it lingers while the computer works away
	await _sfx(preload("res://assets/sfx/computer_work.wav"), -6.0).finished
	await get_tree().create_timer(0.4).timeout
	await level.say_lines(LINES["scis_printed"])
	await _ai_ladder_drop()
	await level.say_lines(LINES["scis_ladder"])
	RPG.set_flag("white_room/scis_done")
	await _spirits_arrive()
	await level.say_lines(LINES["spirits_intro"])
	await _spirit_pick()
	await _coc_spirit_spell()
	_hold(false)


## The ladder drops out of the ceiling hatch: it slides down, lands with a bang and a shake.
func _ai_ladder_drop() -> void:
	# the camera eases over toward the hatch to watch it come down
	var focus := Node2D.new()
	focus.position.x = level._camera.get_screen_center_position().x
	level.add_child(focus)
	level.cam_focus = focus
	var pan := create_tween()
	pan.tween_property(focus, "position:x", float(level.area["width"]) - 512.0, 0.9).set_trans(Tween.TRANS_SINE)
	await pan.finished
	RPG.set_flag("white_room/ladder_down")
	level.refresh_decals()
	var lad: Sprite2D = null
	for c in level._decals.get_children() + level._front_decals.get_children():
		if c is Sprite2D and (c as Sprite2D).texture and (c as Sprite2D).texture.resource_path.ends_with("white_room_ladder.png"):
			lad = c
	_sfx(preload("res://assets/sfx/chain_rattle.wav"), -4.0)
	if lad != null:
		var to := lad.position
		lad.position.y = to.y - lad.texture.get_height() * lad.scale.y
		var tw := create_tween()
		tw.tween_property(lad, "position:y", to.y, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
	_sfx(preload("res://assets/sfx/heavy_impact.wav"), -6.0)
	level.shake(0.35, 8.0)
	await get_tree().create_timer(1.0).timeout
	var back := create_tween()
	back.tween_property(focus, "position:x", level.player.position.x, 0.8).set_trans(Tween.TRANS_SINE)
	await back.finished
	level.cam_focus = null
	focus.queue_free()
	level._build_marks()


const SPIRITS := [   # [npc id, light colour] (Martin: red the imp, white Magna Carta, green the nature spirit)
	["spirit_imaan_npc", Color(1.0, 0.25, 0.2)],
	["spirit_magna_carta_npc", Color(1.0, 1.0, 0.95)],
	["spirit_katherine_npc", Color(0.35, 1.0, 0.4)],
]
## Where they float round Sanjeev, and how high (world px off the ground line).
const SPIRIT_SPOTS := [Vector2(200, -170), Vector2(310, -170), Vector2(420, -170)]   # one level row beside the party, where nobody hides them (Martin)


const SPIRIT_NPC := {"boneyard": "spirit_katherine_npc", "magna_carta": "spirit_magna_carta_npc", "beamer": "spirit_imaan_npc"}


## Sanjeev picks one (scripts/ui/spirit_pick.gd). The picked one says it'll follow him; the other two
## fade away, and it drifts over behind him and from then on follows him everywhere (level.make_spirit).
func _spirit_pick() -> void:
	var pick = preload("res://scripts/ui/spirit_pick.gd").new()
	level.add_child(pick)
	var id: String = await pick.choose()
	pick.queue_free()
	Game.log_beat("gssm: sanjeev picks the spirit of the %s" % id)
	RPG.set_flag("sanjeev/spirit_" + id)
	await level.say_lines(LINES["spirit_follow_" + id])
	var fade := create_tween().set_parallel()
	for k: String in SPIRIT_NPC:
		var n: Node2D = level.npcs.get(SPIRIT_NPC[k])
		if n != null and k != id:
			fade.tween_property(n, "modulate:a", 0.0, 1.0)
	_sfx(preload("res://assets/sfx/fairy_giggle.wav"), -10.0).pitch_scale = 0.9
	await fade.finished
	# the picked one turns into the companion, starting where it floats now
	var mine: Node2D = level.npcs.get(SPIRIT_NPC[id])
	RPG.set_flag("white_room/spirit_picked")
	level.make_spirit()
	if mine != null and is_instance_valid(level.spirit):
		level.spirit.position = mine.position
		mine.visible = false
	await get_tree().create_timer(1.6).timeout
	level.build_npcs()


const SPIRIT_INFO := {   # id -> [speaker, girl, place, spell item]
	"boneyard": ["spirit_katherine", "Katherine", "Boneyard", "Rise From Bones"],
	"beamer": ["spirit_imaan", "Imaan", "Beamer", "Beamer Blood Pact"],
	"magna_carta": ["spirit_magna_carta", "Katelyn", "Steamy Bathroom", "Spring Break"],
}


## Ghost COC pops out after Sanjeev picks his spirit (Martin): the ribbing, then the spell the spirit
## put in his spellbook (learned now; a Long Rest prepares it), and the computer starts renting beds.
func _coc_spirit_spell() -> void:
	var id: String = level.SPIRIT_COMPANION.picked()
	if id == "":
		return
	var info: Array = SPIRIT_INFO[id]
	var sanj := _member("sanjeev")
	var ghost := await _ghost_in((sanj.position.x if sanj != null else level.player.position.x) + 260.0)
	var lines: Array = []
	for l: Array in LINES["coc_spirit"]:
		lines.append([l[0], String(l[1]).replace("{girl}", info[1]).replace("{place}", info[2])])
	await level.say_lines(lines)
	RPG.learn_spell(String(info[3]))
	RPG.set_flag("sanjeev/new_spell_told")   # Coach just told him
	await level.say_lines(LINES["coc_spell_" + id])
	await level.say_lines(LINES["coc_spirit_end"])
	await _ghost_out(ghost)
	var after: Array = []
	for l: Array in LINES["coc_spirit_after"]:
		after.append([String(l[0]).replace("{spirit}", info[0]), l[1]])
	await level.say_lines(after)
	RPG.set_flag("white_room/beds_for_rent")
	level._build_marks()


## Renting the beds from the computer (after paying): Ben climbs into the top bunk, Sanjeev the bottom,
## Joseph lies down on the floor, and Martin beside him (level._inn tucks them in where "inn_sleep" says).
func _scis_bed(t: Dictionary) -> void:
	_hold(true)
	var spots := {}
	for sp: Dictionary in t.get("inn_sleep", []):
		spots[String(sp["who"])] = float(sp.get("walk_x", sp["x"]))
	var walks: Array = []
	for id: String in ["ben", "sanjeev", "joseph", "martin"]:   # Martin lies on the floor too
		var m := _member(id)
		if m != null and spots.has(id):
			walks.append([m, float(spots[id])])
	for w: Array in walks:
		_walk_to(w[0], w[1])
	await get_tree().create_timer(2.2).timeout


## Little fairy giggles, and three coloured lights fly round the screen; Joseph asks what the fuck that
## is; they swoop over Sanjeev and the spirits themselves fade in round him (white_room/spirits_here).
func _spirits_arrive() -> void:
	_sfx(preload("res://assets/sfx/fairy_giggle.wav"), -4.0)
	var cam := get_viewport().get_camera_2d()
	var mid: Vector2 = cam.get_screen_center_position() if cam else Vector2(level.player.position.x, 300.0)
	var orbs: Array[Sprite2D] = []
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.25, Color(1, 1, 1, 0.9))
	tex.gradient = g
	for i in SPIRITS.size():
		var o := Sprite2D.new()
		o.texture = tex
		o.modulate = SPIRITS[i][1]
		o.scale = Vector2(1.1, 1.1)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		o.material = mat
		level.fx_layer.add_child(o)
		orbs.append(o)
	var fly := func(k: float) -> void:
		for i in orbs.size():
			var ph := k * TAU * (0.55 + 0.12 * i) + i * 2.1
			orbs[i].position = mid + Vector2(sin(ph) * (380.0 - 40.0 * i), sin(ph * 1.7 + i) * 150.0 - 40.0)
			orbs[i].scale = Vector2.ONE * (1.0 + 0.25 * sin(k * 40.0 + i))
	var tw := create_tween()
	tw.tween_method(fly, 0.0, 6.0, 14.0)   # long enough to outlast Joseph's line
	await get_tree().create_timer(2.4).timeout
	await level.say_lines(LINES["scis_lights"])
	tw.kill()
	# over Sanjeev
	var sj: Node2D = _member("sanjeev")
	var over: Vector2 = (sj.position if sj else level.player.position) + Vector2(0, -170)
	var sw := create_tween().set_parallel()
	for i in orbs.size():
		sw.tween_property(orbs[i], "position", Vector2((sj.position.x if sj else over.x) + SPIRIT_SPOTS[i].x, level.GROUND_Y + SPIRIT_SPOTS[i].y - 55.0), 0.8).set_trans(Tween.TRANS_SINE)
	await sw.finished
	_sfx(preload("res://assets/sfx/fairy_giggle.wav"), -8.0).pitch_scale = 1.2
	RPG.set_flag("white_room/spirits_here")
	level.build_npcs()
	var fade := create_tween().set_parallel()
	for i in SPIRITS.size():
		var sp: Node2D = level.npcs.get(SPIRITS[i][0])
		if sp == null:
			continue
		sp.position = Vector2((sj.position.x if sj else over.x) + SPIRIT_SPOTS[i].x, level.GROUND_Y + SPIRIT_SPOTS[i].y)
		sp.modulate.a = 0.0
		fade.tween_property(sp, "modulate:a", 1.0, 0.9)
		fade.tween_property(orbs[i], "scale", Vector2(3.5, 3.5), 0.9)
		fade.tween_property(orbs[i], "modulate:a", 0.0, 0.9)
	await fade.finished
	for o in orbs:
		o.queue_free()
	await get_tree().create_timer(0.8).timeout


func _ai_ladder_down() -> void:
	RPG.set_flag("white_room/ladder_down")
	for s: AudioStream in [preload("res://assets/sfx/blip.wav"), preload("res://assets/sfx/chain_rattle.wav")]:
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.volume_db = -6.0
		add_child(p)
		p.play()
		if s == preload("res://assets/sfx/chain_rattle.wav"):
			level.refresh_decals()
		await p.finished
		p.queue_free()
	level._build_marks()


## Dera's room, the first time in (Martin, 2026-12-25): they wade up to the sink and wonder what the
## green stuff is, walk on to the far end (the door all but off screen) and Sanjeev works out it's
## pickles; "!" over Joseph, he wants out NOW. They turn back and Dera is standing in front of the
## door, arms crossed (idle until their crossed-arms art exists). Joseph steps up to them for the rant,
## Ben and Sanjeev behind him; it lingers, they back away from Joseph, and the fight starts.
const PICKLE_SINK_X := 360.0
const PICKLE_FAR_X := 1060.0
const PICKLE_STOP_X := 380.0     # walking back: where the leader stops on seeing Dera
const PICKLE_RANT_X := 330.0     # Joseph, stepped up in front of Dera (who stands at 170)


func _pickle_enter() -> void:
	await get_tree().create_timer(0.3).timeout
	await _walk_to(level.player, PICKLE_SINK_X)
	await get_tree().create_timer(0.7).timeout   # the others catch up
	await level.say_lines(LINES["pickle_sink"])
	await _walk_to(level.player, PICKLE_FAR_X)
	await get_tree().create_timer(0.9).timeout
	await level.say_lines(LINES["pickle_pickles"])
	var jo := _member("joseph")
	if jo != null:
		await _pop(jo, "!", 300.0, CLOTH_TURN)
	await level.say_lines(LINES["pickle_leave"])
	# Dera is in front of the door now, out of sight; they head back and stop when they see them
	RPG.set_flag("pickle_room/dera_here")
	level.build_npcs()
	await _walk_to(level.player, PICKLE_STOP_X)
	await get_tree().create_timer(0.9).timeout
	_hold(true)
	for m in [level.player] + level.followers:
		m.face(-1)
	await get_tree().create_timer(1.0).timeout   # they see Dera: a beat
	await level.say_lines(LINES["pickle_dera"])
	# Joseph steps up, the other two stay behind him
	if jo != null:
		await _walk_to(jo, PICKLE_RANT_X)
		jo.face(-1)
	await level.say_lines(LINES["pickle_rant"])
	await get_tree().create_timer(1.6).timeout   # it lingers
	var backs: Array = []
	for m in [level.player] + level.followers:
		if m != jo:
			backs.append(m)
	for m in backs:
		_back_away(m, 90.0)
	await get_tree().create_timer(3.2).timeout   # linger on them, backed off
	await level.say_lines(LINES["pickle_alone"])
	# Dera walks up to Joseph, slowly, and stops right in front of him
	var dera: AnimatedSprite2D = level.npcs.get("dera_npc")
	if dera != null and jo != null:
		dera.speed_scale = 0.6
		await _actor_walk(dera, jo.position.x - 110.0, 45.0)
		dera.speed_scale = 1.0
		dera.flip_h = false   # facing Joseph
		if dera.sprite_frames.has_animation(&"arms"):
			dera.play(&"arms")   # arms crossed again
		await get_tree().create_timer(0.8).timeout
	await level.say_lines(LINES["pickle_fuck"])
	await _dera_ko(jo)


## Joseph alone against Dera (battle dera_ko): his lines, one punch, down on his knees. Back in the
## room he's still kneeling in the juice; "So, how's the wife?" "Get out." Then they're out in the
## hall and the room is locked for good (pickle_room/locked).
func _dera_ko(jo: PartyMember) -> void:
	await level.start_battle_spec({"id": "dera_ko", "battle": "dera_ko"})
	level._begin()   # the fight's end handed control back: not yet (no prompts, and Joseph stays down)
	_hold(true)
	var dera: AnimatedSprite2D = level.npcs.get("dera_npc")
	if dera != null:
		dera.visible = true
		if jo != null:
			dera.position.x = jo.position.x - 110.0
		dera.flip_h = false
	if jo != null:
		jo.kneel()
		jo.face(-1)
	await get_tree().create_timer(1.2).timeout
	await level.say_lines(LINES["pickle_wife"])
	await get_tree().create_timer(0.6).timeout
	RPG.set_flag("pickle_room/locked")
	await Game.fade_to(1.0, 0.5)
	if jo != null:
		jo.sprite.play(&"idle")
	await level.go_to("dorm2_hall", "pickle_door", true)
	# out in the hall: the door slams shut behind them
	await get_tree().create_timer(0.5).timeout
	RPG.set_flag("pickle_room/slammed")
	var slam := _sfx(preload("res://assets/sfx/desk_slam.wav"), 0.0)
	slam.pitch_scale = 0.7
	level.shake(0.3, 10.0)
	await _rattle_door(DERA_DOOR_LEAF)
	await get_tree().create_timer(0.5).timeout
	_hold(false)


## Dera's door leaf in bg_dorm2_hall (bg px, inside the blue frame; tools/build_boys_dorm.py GREEN_DOOR).
const DERA_DOOR_LEAF := Rect2i(221, 50, 30, 60)


## A shut door in the hall's background rattles in its frame (slammed from the other side, Martin:
## same door, it just shakes): a copy of that patch of the background jolts and settles, then goes.
func _rattle_door(leaf: Rect2i) -> void:
	var bg: Texture2D = level._bg.texture
	var at := AtlasTexture.new()
	at.atlas = bg
	at.region = Rect2(leaf)
	var sp := Sprite2D.new()
	sp.texture = at
	sp.centered = false
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.scale = Vector2.ONE * float(level.SCALE)
	var home: Vector2 = Vector2(leaf.position) * float(level.SCALE)
	sp.position = home
	level._decals.add_child(sp)
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for k in [3.0, -2.0, 2.0, -1.0, 1.0, 0.0]:   # bg px, a jolt that dies down
		tw.tween_property(sp, "position", home + Vector2(k, absf(k) * -0.5) * float(level.SCALE), 0.05)
	await tw.finished
	sp.queue_free()


## Slow steps backwards to the right, still facing left (away from someone, not turning their back).
func _back_away(m: PartyMember, dx: float) -> void:
	m.face(-1)
	m.sprite.speed_scale = 0.5
	m.sprite.play(&"walk")
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(m, "position:x", m.position.x + dx, 1.3)
	await tw.finished
	m.sprite.speed_scale = 1.0
	m.sprite.play(&"idle")


## The boys' dorm elevator once the 3rd floor is cleared (Martin): no dialogue, just a box with the
## other two floors; pick one and you ride there (fade, the ding, out of that floor's elevator).
## Q/Esc stays put.
const ELEVATOR_FLOORS := [["1ST FLOOR", "boys_lobby"], ["3RD FLOOR", "dorm3_hall"]]   # no elevator on floor 2 (Martin); "floor" = index + 1


func _elevator_ride(here: int, door_x: float) -> void:
	var names: Array = []
	var areas: Array = []
	for i in ELEVATOR_FLOORS.size():
		if i + 1 != here:
			names.append(ELEVATOR_FLOORS[i][0])
			areas.append(ELEVATOR_FLOORS[i][1])
	var pick: int = await level.dice.choose("ELEVATOR", names, "", names.size())
	if pick < 0 or pick >= names.size():
		return
	# Martin: the doors open, they get in, the doors close, the ride; the same backwards on the other floor
	_hold(true)
	var el: Node2D = ELEVATOR_DOORS.new()
	el.setup(level, door_x)
	el.ding()
	await el.open()
	var car: Node2D = level.rc_car
	if car != null and is_instance_valid(car):
		car.set_physics_process(false)   # Kirtinator rides along: he drives in after them
		var ct := create_tween()
		ct.tween_property(car, "position:x", door_x, 0.5)
		ct.tween_property(car, "modulate:a", 0.0, 0.3)
	await _board(door_x, true)
	await el.close()
	Game.fade_to(1.0, 0.8)
	await el.ride()
	el.queue_free()
	var to := String(areas[pick])
	var there := door_x
	for t: Dictionary in RPG.level["areas"][to]["things"]:
		if String(t["id"]) == "elevator":
			there = float(t["x"])
	var arrive: Array = [null]
	level.pre_fade_in = func() -> void:
		var e2: Node2D = ELEVATOR_DOORS.new()
		e2.setup(level, there)
		arrive[0] = e2
		for m: PartyMember in _party_list():
			m.visible = false
		if level.rc_car != null:
			level.rc_car.set_physics_process(false)
			level.rc_car.modulate.a = 0.0
	await level.go_to(to, "elevator", true)
	_hold(true)
	var e2: Node2D = arrive[0]
	if e2 != null:
		await get_tree().create_timer(0.3).timeout
		e2.ding()
		await get_tree().create_timer(0.4).timeout
		await e2.open()
		await _board(there, false)
		var car2: Node2D = level.rc_car
		if car2 != null and is_instance_valid(car2):
			car2.position.x = there
			car2.modulate.a = 1.0
			car2.set_physics_process(true)
		await e2.close()
		e2.queue_free()
	for m: PartyMember in _party_list():
		m.visible = true
	_hold(false)


func _party_list() -> Array:
	var out: Array = [level.player]
	for f in level.followers:
		out.append(f)
	return out


## Into the car (in = true): everyone walks up to the doorway, then steps up into the car, smaller and
## darker, out of sight. Out of it (in = false): the same backwards, then a step clear of the doors.
func _board(door_x: float, going_in: bool) -> void:
	var members := _party_list()
	var offs := [0.0, -34.0, 34.0, -60.0]
	var g: float = level.GROUND_Y
	if going_in:
		var far := 0.0
		for i in members.size():
			var m: PartyMember = members[i]
			far = maxf(far, absf(door_x + offs[i % offs.size()] - m.position.x))
			_walk_to(m, door_x + offs[i % offs.size()])   # all at once
		await get_tree().create_timer(far / walk_speed + 0.15).timeout
	for i in members.size():
		var m: PartyMember = members[i]
		var s0 := m.scale
		var dx: float = door_x + offs[i % offs.size()] * 0.6
		if going_in:
			m.face(1)
			m.sprite.play(&"walk")
			var tw := create_tween().set_parallel()
			tw.tween_property(m, "position", Vector2(dx, g - 62.0), 0.55)
			tw.tween_property(m, "scale", s0 * 0.86, 0.55)
			tw.tween_property(m, "modulate", Color(0.55, 0.52, 0.45, 0.0), 0.55).set_delay(0.15)
			tw.chain().tween_callback(func() -> void:
				m.visible = false
				m.position.y = g
				m.scale = s0
				m.modulate = Color.WHITE
				m.sprite.play(&"idle"))
			await get_tree().create_timer(0.22).timeout
		else:
			m.position = Vector2(dx, g - 62.0)
			m.scale = s0 * 0.86
			m.modulate = Color(0.55, 0.52, 0.45, 0.0)
			m.visible = true
			m.face(-1 if dx > level.area["width"] / 2.0 else 1)
			m.sprite.play(&"walk")
			var tw := create_tween().set_parallel()
			tw.tween_property(m, "position", Vector2(door_x + offs[i % offs.size()], g), 0.55)
			tw.tween_property(m, "scale", s0, 0.55)
			tw.tween_property(m, "modulate", Color.WHITE, 0.4)
			tw.chain().tween_callback(func() -> void: m.sprite.play(&"idle"))
			await get_tree().create_timer(0.22).timeout
	await get_tree().create_timer(0.5).timeout


func _boys_door_unlock() -> void:
	RPG.use_item("RA Keycard")
	RPG.set_flag("west_hall/boys_open")
	# the reader beeps, the door swings open, and straight into the line (no waiting on the door sound)
	await _sfx(preload("res://assets/sfx/blip.wav"), -6.0).finished
	_sfx(preload("res://assets/sfx/door_open.wav"), -6.0)
	level.refresh_decals()
	level._build_marks()
	await level.say_lines(LINES["boys_door_in"])


## The security office door. First time: the talk, Sanjeev types Joseph's 0000 on the pad (a beep a
## digit, then the buzz) and they argue. After that the pad comes up for the player: the right PIN opens
## the door for good (the open-door decal and the door itself show from then on).
func _security_keypad(pin: String) -> void:
	if not RPG.has_flag("west_hall/security_tried"):
		RPG.set_flag("west_hall/security_tried")
		await level.say_lines(LINES["security_first"])
		await level.say_lines(LINES["security_typing"])
		var pad := PinPad.new()
		level.add_child(pad)
		await pad.play_typed("0000")
		await get_tree().create_timer(0.3).timeout
		pad.queue_free()
		await level.say_lines(LINES["security_after"])
		return
	var pad := PinPad.new()
	level.add_child(pad)
	var ok: bool = await pad.enter(pin)
	pad.queue_free()
	if ok:
		RPG.set_flag("west_hall/security_open")
		level.refresh_decals()
		# the PIN is Joseph's 0001 (Martin): typing it in always gets this out of Sanjeev
		await level.say_lines(LINES["pin_0001"])


## Out of the boys' dorm with Kirtinator riding along and the security door still shut (Martin,
## 2026-12-27): he offers to hack the keypad, the party walks over, he unfolds from the RC car, a wire
## snakes out of the top of his head into the keypad, computer noises, and the PIN is 0001 (Joseph's).
## If nobody's tried the keypad yet, Joseph's 0000 bit plays first, so the joke has its setup.
const KEYPAD_AT := Vector2(4490.0, 342.0)   # the keypad on the security door (bg px ~1122, 85)
const BOYS_DOOR_X := 3476.0
const S_KEYS := preload("res://assets/sfx/key_type.wav")
const S_COMPUTER := preload("res://assets/sfx/computer_work.wav")
const S_DATA := preload("res://assets/sfx/lab_data.wav")
const S_FOLD := preload("res://assets/sfx/lab_lift.wav")
const S_BOOT := preload("res://assets/sfx/lab_boot.wav")


func _kirti_hack() -> void:
	var car: Node2D = level.rc_car
	var jo := _member("joseph")
	# only coming out of the boys' dorm door, with him riding along (any other way in: next time)
	if car == null or not is_instance_valid(car) or jo == null \
			or absf(level.player.position.x - BOYS_DOOR_X) > 500.0:
		return
	RPG.set_flag("west_hall/kirti_hack")
	_hold(true)
	car.set_physics_process(false)
	await get_tree().create_timer(0.3).timeout
	await level.say_lines(LINES["kirti_hack_offer"])
	# everyone over to the security door: Kirtinator in front of it, Joseph behind him, then the rest
	var kx := KEYPAD_AT.x - 95.0
	var spots := {"joseph": kx - 95.0}
	var next := kx - 185.0
	for m: PartyMember in _party_list():
		if m.id != "joseph":
			spots[m.id] = next
			next -= 80.0
	var far := 0.0
	for m: PartyMember in _party_list():
		far = maxf(far, absf(float(spots[m.id]) - m.position.x))
		_walk_to(m, float(spots[m.id]))
	var csp: AnimatedSprite2D = car.spr
	csp.flip_h = false
	csp.speed_scale = 1.6
	var drive := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	drive.tween_property(car, "position:x", kx, maxf(0.4, absf(kx - car.position.x) / walk_speed))
	await get_tree().create_timer(far / walk_speed + 0.3).timeout
	if drive.is_running():
		await drive.finished
	csp.speed_scale = 0.5
	for m: PartyMember in _party_list():
		m.face(1)
	if not RPG.has_flag("west_hall/security_tried"):
		# nobody's been here yet: Joseph's 0000 first, so everyone's heard the 0001
		RPG.set_flag("west_hall/security_tried")
		await level.say_lines(LINES["security_first"].slice(2))
		await level.say_lines(LINES["security_typing"])
		var pad := PinPad.new()
		level.add_child(pad)
		await pad.play_typed("0000")
		await get_tree().create_timer(0.3).timeout
		pad.queue_free()
		await level.say_lines(LINES["security_after"])
	# he unfolds out of the car
	var bot: AnimatedSprite2D = level.make_actor("kirtinator")
	bot.position = Vector2(car.position.x, level.GROUND_Y)
	level._party.add_child(bot)
	car.visible = false
	_sfx(S_FOLD, -4.0).pitch_scale = 1.6
	bot.play(&"untransform")
	await bot.animation_finished
	bot.play(&"stand")
	_sfx(S_BOOT, -4.0).pitch_scale = 1.5
	await get_tree().create_timer(0.5).timeout
	# the wire: up out of the top of his head, over and down into the keypad
	var head := bot.position + Vector2(6.0, -228.0)
	var wire := _wire(head, KEYPAD_AT)
	_sfx(preload("res://assets/sfx/lab_scan.wav"), -10.0)
	var out := create_tween()
	out.tween_method(func(u: float) -> void: _wire_to(wire, head, KEYPAD_AT, u), 0.0, 1.0, 0.9) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	await out.finished
	_sfx(preload("res://assets/sfx/blip.wav"), -6.0).pitch_scale = 0.8
	await get_tree().create_timer(0.4).timeout
	# hacking: the computer noises, keys clattering, his visor and the keypad's light flickering
	var light := ColorRect.new()
	light.size = Vector2(8, 8)
	light.position = KEYPAD_AT + Vector2(-4, -14)
	level._party.add_child(light)
	var hum := _sfx(S_COMPUTER, -6.0)
	var data := _sfx(S_DATA, -12.0)
	var t := 0.0
	while t < 3.4:
		if randf() < 0.55:
			var k := _sfx(S_KEYS, -8.0)
			k.pitch_scale = randf_range(0.9, 1.3)
		light.color = [Color(0.3, 1.0, 0.45), Color(1.0, 0.25, 0.15), Color(0.1, 0.25, 0.12)][randi() % 3]
		bot.modulate = Color(1.25, 0.92, 0.9) if randf() < 0.5 else Color.WHITE
		await get_tree().create_timer(0.12).timeout
		t += 0.12
	for p in [hum, data]:
		if is_instance_valid(p):
			p.stop()
	bot.modulate = Color.WHITE
	light.color = Color(0.3, 1.0, 0.45)
	_sfx(preload("res://assets/sfx/blip.wav"), -6.0).pitch_scale = 1.6
	await get_tree().create_timer(0.5).timeout
	await level.say_lines(LINES["kirti_hack_done"])
	# the wire reels back in, the door's open for good
	var back := create_tween()
	back.tween_method(func(u: float) -> void: _wire_to(wire, head, KEYPAD_AT, u), 1.0, 0.0, 0.6) \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	await back.finished
	wire.queue_free()
	light.queue_free()
	RPG.set_flag("west_hall/security_open")
	_sfx(DOOR_OPEN, -6.0)
	level.refresh_decals()
	level._build_marks()
	await get_tree().create_timer(0.6).timeout
	# back into RIDE MODE
	_sfx(S_FOLD, -4.0).pitch_scale = 1.6
	bot.play(&"transform")
	await bot.animation_finished
	bot.queue_free()
	car.visible = true
	car.set_physics_process(true)
	_hold(false)


## The hacking wire: a dark cable with a lighter core and a little plug on the end (Line2Ds on the
## level's 4 px grid, so it reads as pixel art), drawn in front of the party.
func _wire(_from: Vector2, _to: Vector2) -> Node2D:
	var w := Node2D.new()
	for spec: Array in [[8.0, Color(0.07, 0.07, 0.09)], [4.0, Color(0.42, 0.43, 0.48)]]:
		var l := Line2D.new()
		l.width = spec[0]
		l.default_color = spec[1]
		l.joint_mode = Line2D.LINE_JOINT_SHARP
		w.add_child(l)
	var plug := ColorRect.new()
	plug.size = Vector2(12, 12)
	plug.color = Color(0.75, 0.62, 0.25)
	w.add_child(plug)
	level._party.add_child(w)
	return w


## Lays the wire out as far as u (0..1) along its arc: up out of his head, over, down into the keypad.
func _wire_to(w: Node2D, from: Vector2, to: Vector2, u: float) -> void:
	var c1 := from + Vector2(10.0, -110.0)
	var c2 := to + Vector2(-30.0, -90.0)
	var pts := PackedVector2Array()
	var steps := maxi(2, int(ceil(u * 26.0)))
	for i in steps + 1:
		var s := u * float(i) / float(steps)
		var p := from.bezier_interpolate(c1, c2, to, s)
		pts.append((p / 4.0).round() * 4.0)
	for c in w.get_children():
		if c is Line2D:
			(c as Line2D).points = pts
	var plug: ColorRect = w.get_child(2)
	plug.position = pts[pts.size() - 1] - plug.size * 0.5
	w.visible = u > 0.01


## Into the dark main office: Sanjeev spots the first body at the edge of the torchlight, then the
## leader walks everyone up to the front of the pile (the others follow) and they talk.
func _office_pile() -> void:
	RPG.set_flag("west_hall/pile_talk")
	await level.say_lines(LINES["office_pile_see"])
	await _walk_to(level.player, PILE_FRONT_X)
	await get_tree().create_timer(0.8).timeout   # the others catch up
	level.player.face(1)
	for f in level.followers:
		f.face(1)
	await level.say_lines(LINES["office_pile"])


## The first time: Sanjeev breaks down and the sad music starts, a few words in the hallway, then the
## close-up cuts in and stays through the rest of the talk. The music fades out after.
func _vishnu_find() -> void:
	RPG.set_flag("west_hall/vishnu_seen")
	_hold(true)
	var music := AudioStreamPlayer.new()
	var track: AudioStreamOggVorbis = SAD_MUSIC.duplicate()
	track.loop = true
	music.stream = track
	music.volume_db = SAD_MUSIC_DB
	add_child(music)
	music.play()
	await level.say_lines(LINES["vishnu_find"])
	await _closeup(VISHNU_CLOSEUP, LINES["vishnu_closeup"])
	RPG.set_flag("west_hall/vishnu_done")   # his flies get loud now (flies.gd)
	_hold(false)
	var fade := create_tween()
	fade.tween_property(music, "volume_db", -60.0, 3.0)
	fade.tween_callback(music.queue_free)


## A picture cuts in over everything (like the Dr. Sris close-up), the lines play over it, cut back.
func _closeup(tex: Texture2D, lines: Array) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	var size: Vector2 = get_viewport().get_visible_rect().size
	pic.size = size
	pic.pivot_offset = size * 0.5
	layer.add_child(pic)
	if _torch_lit():   # someone's holding the lit torch: its warm light flickers over the close-up
		_torchlight(layer, pic, size)
	add_child(layer)
	create_tween().tween_property(pic, "scale", Vector2(1.08, 1.08), 10.0)
	await get_tree().create_timer(2.2).timeout
	await level.say_lines(lines)
	layer.queue_free()


# ------------------------------------------------------------------ helpers

func _torch_lit() -> bool:
	for m in [level.player] + level.followers:
		if is_instance_valid(m) and m._flame and m._flame.visible:
			if m._aura and not m._torch_light.enabled:
				continue   # PASSIVE LIGHT only glows in the dark
			return true
	return false


## Torchlight on a close-up: the picture is lit warmer and brighter toward the lower left
## (where the torch is held), scaling its own colours so the shadows stay black, and it flickers.
const TORCHLIGHT_SHADER := """
shader_type canvas_item;
uniform vec2 from = vec2(0.12, 1.0);
uniform float strength = 1.2;
uniform float flick = 1.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float d = distance(UV * vec2(1.78, 1.0), from * vec2(1.78, 1.0));
	float l = clamp(1.0 - d / 1.6, 0.0, 1.0);
	l = l * l * strength * flick;
	c.rgb *= vec3(1.0) + l * vec3(1.25, 0.72, 0.3);
	c.rgb += l * vec3(0.05, 0.022, 0.0);
	COLOR = c;
}
"""


func _torchlight(_layer: CanvasLayer, pic: TextureRect, _size: Vector2) -> void:
	var sh := Shader.new()
	sh.code = TORCHLIGHT_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	pic.material = mat
	# set before tweening: an unset uniform can't be tweened (the flicker never ran)
	mat.set_shader_parameter("flick", 1.0)
	var flick := create_tween().set_loops()
	flick.bind_node(pic)
	for i in 6:
		flick.tween_property(mat, "shader_parameter/flick", randf_range(0.78, 1.0), randf_range(0.08, 0.18))


func _hold(on: bool) -> void:
	for f in level.followers:
		f.hold = on
	for m in [level.player] + level.followers:
		m.scripted = on
		if not on:
			m.sprite.play(&"crouch_idle" if m.force_crouch else &"idle")


func _member(id: String) -> PartyMember:
	if level.player.id == id:
		return level.player
	for f in level.followers:
		if f.id == id:
			return f
	return null


func _walk_to(m: PartyMember, x: float, speed := 0.0) -> void:
	x = clampf(x, m.min_x + 10.0, m.max_x - 10.0) if m == level.player else x
	var d := absf(x - m.position.x)
	if d < 4.0:
		return
	m.face(1 if x > m.position.x else -1)
	# scripted while walking: otherwise a leader taken over by a talk is set back to idle every
	# frame and slides along on the spot (the walk to the pile of bodies)
	var was_scripted := m.scripted
	m.scripted = true
	m.sprite.play(&"walk")
	# stepped with physics, like the followers: a tween on the frame clock left physics ticks where
	# the leader hadn't moved, the followers thought he'd stopped and flicked to their idle
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(m, "position:x", x, d / (speed if speed > 0.0 else walk_speed))
	await tw.finished
	m.sprite.play(&"idle")
	m.scripted = was_scripted


func _dig(m: PartyMember) -> void:
	if m.sprite.sprite_frames.has_animation(&"rifle"):
		m.sprite.play(&"rifle")
	elif m.sprite.sprite_frames.has_animation(&"crouch_walk"):
		m.sprite.play(&"crouch_walk")   # stand-in until their digging strip is drawn


## A puff of grey grit (falling from above when `falling`).
func _dust(at: Vector2, falling := false) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.amount = 70 if falling else 40
	p.lifetime = 1.4 if falling else 0.9
	p.one_shot = true
	p.explosiveness = 0.1 if falling else 0.8
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(120, 4) if falling else Vector2(40, 10)
	p.direction = Vector2(0, 1) if falling else Vector2(0, -1)
	p.spread = 10.0 if falling else 70.0
	p.gravity = Vector2(0, 500) if falling else Vector2(0, 120)
	p.initial_velocity_min = 10.0 if falling else 40.0
	p.initial_velocity_max = 60.0 if falling else 110.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	var g := Gradient.new()
	g.set_color(0, Color(0.62, 0.6, 0.56, 0.9))
	g.set_color(1, Color(0.5, 0.48, 0.45, 0.0))
	p.color_ramp = g
	level.add_child(p)
	p.emitting = true
	get_tree().create_timer(p.lifetime + 0.5).timeout.connect(p.queue_free)


## Walking into the pitch-black nurse's office: the torch in the slit of light, and whether Sanjeev
## should just fireball the room instead.
func _nurse_enter() -> void:
	if RPG.has_flag("nurse/lit"):
		return
	await level.say_lines(LINES["nurse_enter"])
	if await level.dice.ask("CAST FIREBALL?", ""):
		if RPG.mana_now("sanjeev") < FIREBALL_MANA:
			await level.say_lines(LINES["nurse_no_mana"])
			_pick_up_torch()
			RPG.set_flag("nurse/torch")
			RPG.set_flag("nurse/lit")
			level.refresh_decals()
			return
		await level.say_lines(LINES["nurse_yes"])
		await _nurse_fireball()
		return
	await level.say_lines(LINES["nurse_no"])
	_pick_up_torch()
	await _light_torch()


func _pick_up_torch() -> void:
	if not RPG.has_flag("nurse_office/torch"):
		RPG.add_item("Torch", 1)
		RPG.set_flag("nurse_office/torch")
		level.refresh_decals()


const FIREBALL_MANA := 2
const FIREBALL_HURT := 4
const FIREBALL_BOOM := preload("res://assets/sfx/fireball_boom.wav")   # real CC0 blast (tools/sfx_recorded/build_fireball.py)

## YES: Sanjeev casts the big fireball in the pitch-black nurse's office. In the dark you only see the
## fire: it gathers in his hand (a MANA bar over his head drains by 2), flies, and blows up. The blast
## lights the room for a moment: all three get knocked flat (4 damage each, HP bars over their heads),
## and the torch on the floor catches. It burns there until someone picks it up.
func _nurse_fireball() -> void:
	var members: Array = [level.player] + level.followers
	var san: PartyMember = null
	for m: PartyMember in members:
		if m.id == "sanjeev":
			san = m
	if san == null:
		return
	for m: PartyMember in members:
		m.scripted = true
		if m is Follower:
			m.hold = true
	var torch_x := 552.0   # the torch decal's middle (gssm_level.json, nurse_office)
	# First they all take a step into the room, so whoever is blown flat at the back doesn't land
	# past the room's right wall (lying down, a sprite reaches ~200 px behind its feet).
	var back := 0.0
	for m: PartyMember in members:
		back = maxf(back, m.position.x)
	var step := back - 690.0
	if step > 0.0:
		var walk := create_tween().set_parallel()
		for m: PartyMember in members:
			m.face(-1)
			m.sprite.play(&"walk")
			walk.tween_property(m, "position:x", m.position.x - step, step / 220.0)
		await walk.finished
		for m: PartyMember in members:
			m.sprite.play(&"idle")
	var dir := 1 if torch_x > san.position.x else -1
	san.face(dir)
	# The MANA bar over his head, draining while he charges.
	var mana_full := RPG.pool_of("sanjeev", "mana")
	var mana := RPG.mana_now("sanjeev")
	var mbar := StoryBar.new(Color(0.25, 0.55, 1.0), "MANA", mana, mana_full)
	mbar.position = san.position + Vector2(0, -250)
	level.fx_layer.add_child(mbar)
	await get_tree().create_timer(0.35).timeout
	# Charging at the hip: only the fire shows in the dark.
	san.sprite.play(&"firebolt")
	san.sprite.pause()
	var hand := san.position + Vector2(dir * 58.0, -108.0)
	var glow := _fx("res://assets/fx/fx_firebolt.png", 2, 2.2)
	glow.position = hand
	glow.scale = Vector2.ONE * 0.6
	level.fx_layer.add_child(glow)
	var lit := {"node": glow, "r": 90.0}
	level.extra_lights.append(lit)
	var charge := create_tween().set_parallel()
	charge.tween_method(mbar.set_value, float(mana), float(mana - FIREBALL_MANA), 1.0)
	charge.tween_property(glow, "scale", Vector2.ONE * 2.75, 1.0)
	charge.tween_method(func(v: float) -> void: lit["r"] = v, 90.0, 150.0, 1.0)
	for f in [1, 2, 3, 4]:
		san.sprite.frame = f
		await get_tree().create_timer(0.25).timeout
	RPG.set_mana("sanjeev", mana - FIREBALL_MANA)
	# The throw.
	san.sprite.frame = 5
	var target_x := clampf(torch_x if absf(torch_x - san.position.x) > 160.0 else san.position.x + dir * 220.0, 150.0, 880.0)
	var target := Vector2(target_x, 500.0)
	glow.flip_h = dir < 0
	var fly := create_tween()
	fly.tween_property(glow, "position", target, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(0.12).timeout
	san.sprite.frame = 6
	if fly.is_valid() and fly.is_running():   # it may already be over after a slow frame
		await fly.finished
	level.extra_lights.erase(lit)
	glow.queue_free()
	# BOOM: the blast lights the whole room for a moment.
	var boom := _fx("res://assets/fx/fx_explosion.png", 6, 3.3)
	boom.position = target + Vector2(0, -40)
	level.fx_layer.add_child(boom)
	var anim := create_tween()
	anim.tween_property(boom, "frame", 5, 0.55).from(0)
	anim.tween_callback(boom.queue_free)
	_sfx(FIREBALL_BOOM, 0.0)
	level.dark_flash = 1.0
	_shake(0.5)
	for m: PartyMember in members:
		# blown flat on the spot: straight to lying on their backs, no fall or kneel (Martin)
		m.lie_down()
	# HP bars over everyone: 4 damage each.
	var bars: Array = []
	var row := members.duplicate()
	row.sort_custom(func(p: PartyMember, q: PartyMember) -> bool: return p.position.x < q.position.x)
	for m: PartyMember in row:
		var full := RPG.pool(RPG.stat(m.id, "hp"))
		var hp := RPG.hp_now(m.id)
		var b := StoryBar.new(Color(0.85, 0.2, 0.2), "HP", hp, full)
		b.position = m.position + Vector2(0, -150.0 - 40.0 * (bars.size() % 2))   # staggered: the party stands closer than a bar is wide
		level.fx_layer.add_child(b)
		bars.append(b)
		var after := maxi(1, hp - FIREBALL_HURT)
		create_tween().tween_method(b.set_value, float(hp), float(after), 0.6).set_delay(0.3)
		RPG.set_hp(m.id, after)
	# The torch on the floor catches.
	RPG.set_flag("nurse/floor_lit")
	level.refresh_torch()
	await get_tree().create_timer(0.9).timeout
	var fade := create_tween()
	fade.tween_property(level, "dark_flash", 0.0, 1.4)
	await get_tree().create_timer(1.6).timeout
	for b in bars + [mbar]:
		create_tween().tween_property(b, "modulate:a", 0.0, 0.4).finished.connect(b.queue_free)
	# Everyone gets back up: the whole wake-up strip (4 frames, 420 ms each), not cut short.
	for m: PartyMember in members:
		m.get_up()
	await get_tree().create_timer(1.85).timeout
	for m: PartyMember in members:
		m.sprite.play(&"idle")
	await level.say_lines(LINES["nurse_after_boom"])
	# He walks over to the burning torch, crouches, takes it and stands up holding it: from here on his
	# walk, idle and crouch are the torch animations (sanjeev_torch_anims.png).
	var ft: Dictionary = level.area.get("floor_torch", {})
	var fx := float(ft.get("x", torch_x))
	var side := -1 if san.position.x > fx else 1
	var stand_x := fx - side * 55.0   # his free hand reaches ~20 sheet px (x2.75) ahead of his feet
	san.face(side)
	if absf(stand_x - san.position.x) > 4.0:
		san.sprite.play(&"walk")
		var go := create_tween()
		go.tween_property(san, "position:x", stand_x, absf(stand_x - san.position.x) / 220.0)
		await go.finished
	san.sprite.play(&"crouch")
	await san.sprite.animation_finished
	_pick_up_torch()
	RPG.set_flag("nurse/torch")
	RPG.set_flag("nurse/lit")
	level.refresh_decals()
	level.refresh_torch()
	await get_tree().create_timer(0.25).timeout
	san.sprite.play_backwards(&"crouch")
	await san.sprite.animation_finished
	for m: PartyMember in members:
		m.scripted = false
		if m is Follower:
			m.hold = false
		m.sprite.play(&"idle")


func _fx(path: String, frames: int, sc: float) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load(path)
	sp.hframes = frames
	sp.scale = Vector2.ONE * sc
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sp


func _shake(time: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var tw := create_tween()
	for i in int(time / 0.04):
		tw.tween_property(cam, "offset", Vector2(randf_range(-10, 10), randf_range(-8, 8)), 0.04)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.05)


## A small labelled bar over someone's head in a story scene (MANA while casting, HP when hurt).
class StoryBar extends Node2D:
	var col: Color
	var label: String
	var value: float
	var full: float
	const W := 84.0
	const H := 12.0

	func _init(c: Color, l: String, v: float, f: float) -> void:
		col = c
		label = l
		value = v
		full = maxf(1.0, f)

	func set_value(v: float) -> void:
		value = v
		queue_redraw()

	func _draw() -> void:
		var font: Font = load("res://assets/fonts/Jersey10-Regular.ttf")
		draw_rect(Rect2(-W / 2 - 2, -H / 2 - 2, W + 4, H + 4), Color(0, 0, 0, 0.85))
		draw_rect(Rect2(-W / 2, -H / 2, W, H), col.darkened(0.7))
		draw_rect(Rect2(-W / 2, -H / 2, W * clampf(value / full, 0.0, 1.0), H), col)
		draw_string(font, Vector2(-W / 2, -H / 2 - 4), "%s %d/%d" % [label, int(ceil(value)), int(full)], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)


## Sanjeev lights the torch. From here on he carries it (party_member.gd), with a ring of light round him.
func _light_torch() -> void:
	RPG.set_flag("nurse/torch")
	if RPG.has_flag("nurse/lit"):
		return
	if RPG.has_flag("nurse/floor_lit"):
		# already burning (the fireball): Sanjeev just takes it
		RPG.set_flag("nurse/lit")
		level.refresh_decals()
		return
	await level.say_lines(LINES["nurse_light"])
	RPG.set_flag("nurse/lit")
	level.refresh_decals()
	level.refresh_torch()


# ------------------------------------------------------------------ the nurse's cot: a short rest, and the goblin

## Where the three lie on the cot (screen px; the pillow's at the right end, so heads go right):
## [x, y, z] from the back of the pile to the front. The cot is further back than the floor the party
## walks on, so they're drawn a little smaller there.
const BED_PILE := [[232.0, 401.0, 1], [240.0, 407.0, 2], [228.0, 413.0, 3]]
const BED_SCALE := 0.8
const BED_TORCH := Vector2(432.0, 532.0)   # Sanjeev sets the torch down on the floor by the drawers
const GOBLIN_TEX := "res://assets/gssm/nurse_office/goblin.png"   # tools/build_goblin.py: 0-2 rummaging, 3 startled, 4-7 running
const GOBLIN_W := 39
const GOBLIN_H := 52
const GOBLIN_SCALE := 2.75
const GOBLIN_AT := Vector2(330.0, 536.0)

## "Should we rest for a little bit?" YES: they pile onto the cot, the screen fades out, SHORT REST
## fills everyone's bars, and the first time they wake up to a goblin going through their stuff. He
## runs off with the bag (RPG.steal_bag: kept in RPG.stolen to get back from him later).
func _nurse_bed() -> void:
	if RPG.has_flag("nurse/robbed"):
		await level.say_lines(LINES["nurse_too_pissed"])   # no more sleeping here after the goblin
		return
	await level.say_lines(LINES["nurse_rest_ask"])
	if not await level.dice.ask("SHORT REST?", ""):
		await level.say_lines(LINES["nurse_rest_no"])
		return
	var robbed_before := RPG.has_flag("nurse/robbed")
	var members: Array = [level.player] + level.followers
	_hold(true)
	# Sanjeev puts the torch down by the drawers first, so the room stays lit while they sleep.
	var torch: Node2D = null
	var san := _member("sanjeev")
	if san != null and RPG.has_flag("nurse/lit") and not RPG.has_light_aura():
		await _walk_to(san, BED_TORCH.x + 30.0)
		torch = _set_torch_down()
		san.set_torch(false, true)
	# Everyone over to the cot, then onto it.
	var going := create_tween().set_parallel()
	var longest := 0.0
	for m: PartyMember in members:
		var d := absf(m.position.x - 250.0)
		longest = maxf(longest, d / walk_speed)
		if d > 4.0:
			m.face(1 if 250.0 > m.position.x else -1)
			m.sprite.play(&"walk")
			going.tween_property(m, "position:x", 250.0 + randf_range(-20.0, 20.0), d / walk_speed)
	if longest > 0.0:
		await going.finished
	# the leader in front of the pile, so they're the one who sits up
	var pile: Array = []
	pile.append_array(level.followers)
	pile.append(level.player)
	for i in pile.size():
		var m: PartyMember = pile[i]
		var spot: Array = BED_PILE[mini(i, BED_PILE.size() - 1)]
		m.face(-1)
		m.lie_down()
		m.position = Vector2(spot[0], spot[1])
		m.scale = Vector2.ONE * BED_SCALE
		m.z_index = int(spot[2])
	await get_tree().create_timer(1.2).timeout
	# Lights out: SHORT REST.
	var order: Array = [level.player.id]
	for f in level.followers:
		order.append(f.id)
	var rest := RestScreen.new()
	level.add_child(rest)
	await rest.play(order)
	RPG.rest()
	var goblin: AnimatedSprite2D = null
	if not robbed_before:
		goblin = _goblin()
		goblin.position = GOBLIN_AT
		level.add_child(goblin)
		goblin.play(&"rummage")
		goblin.flip_h = true   # going through their stuff, facing the cot
	await rest.fade_in()
	if robbed_before:
		await get_tree().create_timer(0.6).timeout
		await _off_the_bed(pile)
		_pick_torch_back_up(torch)
		_hold(false)
		return
	# The goblin, going through their stuff. The leader sits up.
	await get_tree().create_timer(1.8).timeout
	var lead: PartyMember = level.player
	lead.sprite.play(&"wake")
	lead.sprite.stop()
	lead.sprite.frame = 1
	await get_tree().create_timer(0.35).timeout
	await level.say_lines(LINES["nurse_hey"])
	# The goblin jumps, looks back over the shoulder, and bolts out the door.
	goblin.flip_h = false
	goblin.play(&"startled")
	var hop := create_tween()
	hop.tween_property(goblin, "position:y", GOBLIN_AT.y - 40.0, 0.12).set_ease(Tween.EASE_OUT)
	hop.tween_property(goblin, "position:y", GOBLIN_AT.y, 0.12).set_ease(Tween.EASE_IN)
	await hop.finished
	await get_tree().create_timer(0.25).timeout
	goblin.play(&"run")
	var door_x := 960.0
	var run := create_tween()
	run.tween_property(goblin, "position:x", door_x, (door_x - goblin.position.x) / 520.0)
	run.parallel().tween_property(goblin, "modulate:a", 0.0, 0.25).set_delay(maxf(0.0, (door_x - goblin.position.x) / 520.0 - 0.25))
	run.tween_callback(goblin.queue_free)
	# The leader gets up off the cot and runs after him, but stops at the door.
	lead.sprite.frame = 2
	await get_tree().create_timer(0.18).timeout
	lead.sprite.frame = 3
	var down := create_tween().set_parallel()
	down.tween_property(lead, "position", Vector2(lead.position.x + 70.0, level.GROUND_Y), 0.25)
	down.tween_property(lead, "scale", Vector2.ONE, 0.25)
	await down.finished
	lead.z_index = 0
	lead.face(1)
	lead.sprite.play(&"walk")
	lead.sprite.speed_scale = 1.6
	var chase := create_tween()
	chase.tween_property(lead, "position:x", 840.0, (840.0 - lead.position.x) / (walk_speed * 2.0))
	await chase.finished
	lead.sprite.speed_scale = 1.0
	lead.sprite.play(&"idle")
	await get_tree().create_timer(0.7).timeout
	# The other two wake up.
	var others: Array = []
	others.append_array(level.followers)
	await _off_the_bed(others)
	for f: PartyMember in others:
		f.face(1)
	# Sanjeev walks over to the torch on the floor, crouches and picks it back up (Martin: no teleport)
	await _fetch_torch(torch)
	torch = null
	# the leader comes back over from the door (it's dark over there)
	if lead.id != "sanjeev":
		await _walk_to(lead, 560.0)
	lead.face(-1)
	var other_id: String = others[0].id if others.size() > 0 else "ben"
	var what: Array = [[other_id, LINES["nurse_what"][0][1]]]
	await level.say_lines(what)
	lead.face(-1)
	await level.say_lines(LINES["nurse_robbed"])
	RPG.steal_bag()
	level._refresh_bag()
	await level.say_lines(LINES["nurse_robbed_after"])
	RPG.set_flag("nurse/robbed")
	_pick_torch_back_up(torch)
	_hold(false)


## Gets the ones still lying on the cot up (the wake-up strip: comes to, props up, stands) and down
## onto the floor in front of it.
func _off_the_bed(who: Array) -> void:
	for m: PartyMember in who:
		m.get_up()
	await get_tree().create_timer(1.0).timeout
	var down := create_tween().set_parallel()
	var i := 0
	for m: PartyMember in who:
		down.tween_property(m, "position", Vector2(300.0 + 90.0 * i, level.GROUND_Y), 0.3)
		down.tween_property(m, "scale", Vector2.ONE, 0.3)
		i += 1
	await down.finished
	for m: PartyMember in who:
		m.z_index = 0
		m.sprite.play(&"idle")


## The burning torch, set down on the floor by the drawers (its own light in the dark room).
func _set_torch_down() -> Node2D:
	var n := Node2D.new()
	n.position = BED_TORCH
	var stick := Sprite2D.new()
	stick.texture = load("res://assets/gssm/nurse_office/torch.png")
	stick.scale = Vector2.ONE * 4.0
	stick.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stick.offset = Vector2(0, -stick.texture.get_height() / 2.0)
	n.add_child(stick)
	var fl := Sprite2D.new()
	fl.texture = load("res://assets/party/torch_flame.png")
	fl.hframes = 6
	fl.offset = Vector2(0, -9)
	fl.scale = Vector2.ONE * 3.0
	fl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fl.position = Vector2(-stick.texture.get_width() * 2.0 + 10.0, -26.0)   # on the head (left end)
	n.add_child(fl)
	var tw := fl.create_tween().set_loops()
	tw.tween_property(fl, "frame", 5, 0.6).from(0)
	level.fx_layer.add_child(n)
	level.extra_lights.append({"node": fl, "r": level.TORCH_REACH})
	return n


## Sanjeev walks to the torch he set down by the drawers, crouches, takes it and stands back up.
func _fetch_torch(torch: Node2D) -> void:
	if torch == null:
		return
	var san := _member("sanjeev")
	if san == null:
		_pick_torch_back_up(torch)
		return
	var side := -1 if san.position.x > BED_TORCH.x else 1
	var stand_x := BED_TORCH.x - side * 55.0   # his free hand reaches ~20 sheet px (x2.75) ahead of his feet
	await _walk_to(san, stand_x)
	san.face(side)
	san.sprite.play(&"crouch")
	await san.sprite.animation_finished
	_pick_torch_back_up(torch)
	await get_tree().create_timer(0.25).timeout
	san.sprite.play_backwards(&"crouch")
	await san.sprite.animation_finished
	san.sprite.play(&"idle")


func _pick_torch_back_up(torch: Node2D) -> void:
	if torch == null:
		return
	for e: Dictionary in level.extra_lights.duplicate():
		if e["node"].get_parent() == torch:
			level.extra_lights.erase(e)
	torch.queue_free()
	level.refresh_torch()


func _goblin() -> AnimatedSprite2D:
	var g := AnimatedSprite2D.new()
	var tex: Texture2D = load(GOBLIN_TEX)
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for spec in [[&"rummage", [0, 1, 2, 1], 5.0], [&"startled", [3], 1.0], [&"run", [4, 5, 6, 7], 11.0]]:
		frames.add_animation(spec[0])
		frames.set_animation_speed(spec[0], spec[2])
		for k: int in spec[1]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(k * GOBLIN_W, 0, GOBLIN_W, GOBLIN_H)
			frames.add_frame(spec[0], at)
	g.sprite_frames = frames
	g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	g.scale = Vector2.ONE * GOBLIN_SCALE
	g.offset = Vector2(0, -GOBLIN_H / 2.0 + 2.0)   # feet on the floor line
	g.z_index = 4
	return g


# ------------------------------------------------------------------ the goblins (dirt tunnel, blue room)

const GOBLIN_ABOVE := 190.0   # where a "!" goes over a goblin's head (they're small)

## Halfway down the dirt tunnel: the goblin who robbed them in the nurse's office, bopping away with
## the sack. The leader yells, it bolts, the leader runs after it off screen, and the next one in
## line leads the other two on (SAC_STORY.away_who keeps the leader off the party until the blue room).
func _goblin_thief() -> void:
	var g: AnimatedSprite2D = level.npcs.get("thief")
	if g == null or RPG.has_flag("dirt_tunnel/thief") or level.followers.is_empty():
		return
	_hold(true)
	var lead: PartyMember = level.player
	var second: PartyMember = level.followers[0]
	for m in [lead] + level.followers:
		m.face_towards(g.position.x)
	# Never robbed at the nurse's cot: they don't know this one, so the leader has to see what's in the sack.
	var robbed := RPG.has_flag("nurse/robbed")
	await level.say_lines([["player", "HEY!"]] if robbed else LINES["thief_spot"])
	# it spins round, sees them, and bolts with the sack
	g.flip_h = true
	g.play(&"hurt")
	await _alert(g, GOBLIN_ABOVE, CLOTH_TURN)
	await get_tree().create_timer(0.15).timeout
	g.flip_h = false
	g.play(&"run_bag")
	_sfx(RUN_STEPS, -7.0)
	level.npcs.erase("thief")
	var run := create_tween()
	run.tween_property(g, "position:x", g.position.x + 1500.0, 1500.0 / 640.0)
	run.tween_callback(g.queue_free)
	if not robbed:
		await level.say_lines(LINES["thief_come_back"])
	RPG.set_flag("dirt_tunnel/thief")
	level.build_npcs()   # the guards further down the tunnel are there from now on
	# the leader goes after it; the camera stays with the other two
	await get_tree().create_timer(0.25).timeout
	level.cam_focus = second
	lead.scripted = true
	lead.face(1)
	lead.sprite.play(&"walk")
	lead.sprite.speed_scale = 1.9
	var chase := create_tween()
	chase.tween_property(lead, "position:x", lead.position.x + 1500.0, 1500.0 / 560.0)
	await chase.finished
	lead.sprite.speed_scale = 1.0
	var away := lead.id
	RPG.set_flag("goblins/away_" + away)
	level.rebuild_party(second.position)
	_hold(true)
	for m in [level.player] + level.followers:
		m.face(1)
	level.cam_focus = null
	var away_name := String(Game.PARTY_INFO[away]["name"]).to_upper()
	if robbed:
		await level.say_lines([
			["player", "It’s the goblin that stole all our shit!"],
			["player", away_name + ", KICK ITS GREEN ASS!"],
		])
	else:
		await level.say_lines(LINES["thief_chased"])
	_hold(false)


## Near the end of the tunnel: three goblins with daggers, guarding the way. Walk up and they jump you.
func _goblin_guards() -> void:
	var gs: Array = []
	for id in ["guard_1", "guard_2", "guard_3"]:
		if level.npcs.has(id):
			gs.append(level.npcs[id])
	if gs.is_empty():
		return
	_hold(true)
	for m in [level.player] + level.followers:
		m.face(1)
	await _alert(gs[0], GOBLIN_ABOVE, DAGGERS_DRAWN)
	await level.start_battle_spec({"id": "guards", "battle": "tunnel_goblins"})
	_hold(false)


## The blue room, until they get the leader back: the leader sits tied up on the floor, struggling
## against the ropes (tools/build_tied.py: 4 frames, 96 wide). Kept with the area's npcs, so it goes
## when you leave or after a fight.
func _tie_up() -> void:
	var who := away_who()
	if who == "" or level.npcs.has("tied"):
		return
	var tex: Texture2D = load("res://assets/party/%s_tied.png" % who)
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", 2.6)
	for i in tex.get_width() / 96:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * 96, 0, 96, tex.get_height())
		frames.add_frame(&"default", at)
	var tied := AnimatedSprite2D.new()
	tied.sprite_frames = frames
	tied.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tied.scale = Vector2.ONE * PartyMember.pixel_scale(who)
	tied.offset = Vector2(0, -tex.get_height() / 2.0 + 2.0)
	tied.position = Vector2(TIED_X, level.GROUND_Y)
	tied.play()
	level._party.add_child(tied)
	level._party.move_child(tied, 0)
	level.npcs["tied"] = tied

const TIED_X := 1000.0
const AMBUSH_X := 1300.0   # where the leader stops when the ambush starts


## Walking up to the tied leader: they back away (still facing them), three more goblins drop down
## behind them, both groups close in, and all six jump them.
func _goblin_ambush() -> void:
	var who := away_who()
	if who == "" or RPG.has_flag("blue_room/ambush"):
		return
	_tie_up()
	# fires the moment they step in: they walk on in by themselves to where it plays out
	await _walk_to(level.player, AMBUSH_X)
	await get_tree().create_timer(0.3).timeout
	_hold(true)
	var party: Array = [level.player] + level.followers
	for m in party:
		m.face(-1)
	var focus := Node2D.new()
	focus.position = Vector2(1250.0, level.GROUND_Y)
	level.add_child(focus)
	level.cam_focus = focus
	await level.say_lines([[who, "Apparently they know how to tie knots."]])
	# backing up slowly, still facing them
	var back := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for m: PartyMember in party:
		m.scripted = true
		m.sprite.speed_scale = 0.6
		m.sprite.play_backwards(&"walk")
		back.tween_property(m, "position:x", m.position.x + 170.0, 2.6)
	await back.finished
	for m: PartyMember in party:
		m.sprite.speed_scale = 1.0
		m.sprite.play(&"idle")
	var rear := 0.0
	for m: PartyMember in party:
		rear = maxf(rear, m.position.x)
	# one more drops down from above, behind them (four in all: a full line-up for the fight)
	var drops: Array = []
	for i in 1:
		var g: AnimatedSprite2D = level.make_actor("goblin")
		g.flip_h = true   # facing the party
		g.position = Vector2(minf(rear + 130.0, 1800.0), level.GROUND_Y - 560.0)
		level._party.add_child(g)
		drops.append(g)
		var fall := create_tween()
		fall.tween_property(g, "position:y", level.GROUND_Y, 0.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		fall.tween_callback(_dust.bind(Vector2(g.position.x, level.GROUND_Y)))
		fall.tween_callback(level.shake.bind(0.2, 3.0))
		await get_tree().create_timer(0.22).timeout
	await get_tree().create_timer(0.4).timeout
	for m: PartyMember in party:
		m.face(1)
	await get_tree().create_timer(0.6).timeout
	for m: PartyMember in party:
		m.face(-1)
	await get_tree().create_timer(0.3).timeout
	for m: PartyMember in party:
		m.face(1)
	await get_tree().create_timer(0.4).timeout
	# cornered: both sides creep in
	var front: Array = []
	for id in ["captor_1", "captor_2", "captor_3"]:
		if level.npcs.has(id):
			front.append(level.npcs[id])
	var left_edge: float = level.player.position.x
	var creep := create_tween().set_parallel()
	# creeping in, low in their dagger-ready crouch (bobbing fast), not running
	for i in front.size():
		var g: AnimatedSprite2D = front[i]
		g.flip_h = false
		g.speed_scale = 3.0
		creep.tween_property(g, "position:x", left_edge - 120.0 - 75.0 * (front.size() - 1 - i), 2.4)
	for i in drops.size():
		var g: AnimatedSprite2D = drops[i]
		g.speed_scale = 3.0
		creep.tween_property(g, "position:x", g.position.x - 60.0, 2.4)
	await creep.finished
	for g: AnimatedSprite2D in front + drops:
		g.speed_scale = 1.0
		g.play(&"idle")
	await get_tree().create_timer(0.6).timeout
	# ...and they all jump
	var mid := 0.0
	for m: PartyMember in party:
		mid += m.position.x / party.size()
	var jump := create_tween().set_parallel()
	for g: AnimatedSprite2D in front + drops:
		g.play(&"stab")
		jump.tween_property(g, "position:x", lerpf(g.position.x, mid, 0.6), 0.3)
		jump.tween_property(g, "position:y", level.GROUND_Y - 120.0, 0.3).set_ease(Tween.EASE_OUT)
	_sfx(DAGGERS_DRAWN, -2.0)
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = 50
	layer.add_child(flash)
	add_child(layer)
	jump.tween_property(flash, "color:a", 1.0, 0.3).set_delay(0.1)
	await jump.finished
	for g: AnimatedSprite2D in drops:
		g.queue_free()
	level.cam_focus = null
	focus.queue_free()
	var fade := create_tween()
	fade.tween_property(flash, "color:a", 0.0, 0.4)
	fade.tween_callback(layer.queue_free)
	await level.start_battle_spec({"id": "ambush", "battle": "blue_room_goblins"})
	level._begin()   # the fight's end handed control back; the scene isn't over yet
	await _after_ambush(who)


## Martin's titles for them (the character select's), for the leader's victory yell.
const TITLES := {"joseph": "Glizzy Rabi", "ben": "Shadow Born", "sanjeev": "Duke Wizard"}
const SACK_TEX := "res://assets/gssm/loot_sack.png"   # tools/build_loot_sack.py
const MOTHER_FROM := 360.0   # she comes out of the rubble on the left

## After the ambush: the four goblins lie where they fell, the stolen sack beside them. The other one
## unties the leader (the rifling-through-stuff animation), the leader gets up, grabs the sack and
## everything comes back item by item. Then a swarm of goblins runs in from the left, takes one look
## and flees into the rubble... and their mother comes out of it. Fight.
func _after_ambush(who: String) -> void:
	_tie_up()   # the fight cleared the room's npcs
	_hold(true)
	var second: PartyMember = level.player
	var second_id := second.id
	# the fallen goblins and the sack
	var bodies := [[1070.0, false], [1150.0, true], [1250.0, false], [1720.0, true]]
	for i in bodies.size():
		var g: AnimatedSprite2D = level.make_actor("goblin")
		g.play(&"down")
		g.flip_h = bodies[i][1]
		g.position = Vector2(bodies[i][0], level.GROUND_Y)
		level._party.add_child(g)
		level._party.move_child(g, 0)
		level.npcs["body_%d" % i] = g
	var sack := Sprite2D.new()
	sack.texture = load(SACK_TEX)
	sack.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sack.scale = Vector2.ONE * 2.75
	sack.offset = Vector2(0, -sack.texture.get_height() / 2.0 + 1.0)
	sack.position = Vector2(1195.0, level.GROUND_Y)
	level._party.add_child(sack)
	level._party.move_child(sack, 0)
	level.npcs["sack"] = sack
	# a slow glint, so it's seen
	var glint := sack.create_tween().set_loops()
	glint.tween_property(sack, "modulate", Color(1.35, 1.3, 1.1), 0.6).set_trans(Tween.TRANS_SINE)
	glint.tween_property(sack, "modulate", Color.WHITE, 0.6).set_trans(Tween.TRANS_SINE)
	for m in [level.player] + level.followers:
		m.face(-1)
	await get_tree().create_timer(0.5).timeout
	await level.say_lines([[who, "That was an awesome fight guys, but can you untie me?"]])
	# untying: walks up and works at the knots
	# the third one comes along too (he was left standing still, then popped into his place)
	var others_to := TIED_X + 160.0
	for f: PartyMember in level.followers:
		f.scripted = true
		_walk_to(f, others_to)
		others_to += 85.0
	await _walk_to(second, TIED_X + 75.0)
	second.face(-1)
	second.scripted = true
	_dig(second)
	await get_tree().create_timer(2.4).timeout
	second.sprite.play(&"idle")
	# the ropes come off; the leader gets up and leads again
	RPG.set_flag("goblins/rescued")
	if level.npcs.has("tied"):
		(level.npcs["tied"] as Node).queue_free()
		level.npcs.erase("tied")
	var was_at := {}
	for f: PartyMember in level.followers:
		was_at[f.id] = f.position.x
	level.rebuild_party(Vector2(TIED_X, level.GROUND_Y))
	_hold(true)
	var lead: PartyMember = level.player
	lead.face(1)
	for f in level.followers:
		if f.id == second_id:
			f.position.x = TIED_X + 75.0
		elif was_at.has(f.id):
			f.position.x = was_at[f.id]   # stays where he walked to, no jump
		f.face(-1)
	lead.sprite.play(&"wake")
	lead.sprite.stop()
	lead.sprite.frame = 1
	await get_tree().create_timer(0.4).timeout
	await lead.get_up()
	# the sack: the others step aside (out past it, on the right) so the leader can be seen going to it
	var aside := 0
	for f: PartyMember in level.followers:
		f.scripted = true
		_walk_to(f, sack.position.x + 190.0 + 85.0 * aside)
		aside += 1
	await get_tree().create_timer(0.5).timeout
	await _walk_to(lead, sack.position.x + 30.0)
	for f: PartyMember in level.followers:
		f.face(-1)
	lead.face(-1)
	await get_tree().create_timer(0.3).timeout
	sack.queue_free()
	level.npcs.erase("sack")
	var back: Dictionary = RPG.stolen.duplicate()
	RPG.return_stolen()
	# the same YOU GOT box as the office stash, listing everything that came back
	var got: Array[String] = []
	for item: String in back:
		got.append("%dx %s" % [int(back[item]), level.LOOT_NAMES.get(item, item)])
	level._refresh_bag()
	if not got.is_empty():
		_sfx(REVEAL, -14.0)
		level._show_loot(got)
		await get_tree().create_timer(3.3).timeout
	else:
		await level.say_lines([[who, LINES["sack_empty"][0][1]]])   # never robbed: nothing of theirs in it
	var title := String(TITLES.get(who, ""))
	await level.say_lines([
		[who, "YEAH!"],
		[who, "THAT’S WHY YOU DON’T FUCK WITH THE %s!" % title.to_upper()],
	])
	# a swarm, from the left
	var focus := Node2D.new()
	focus.position = Vector2(lead.position.x - 260.0, level.GROUND_Y)
	level.add_child(focus)
	level.cam_focus = focus
	var swarm: Array = []
	var run_in := create_tween().set_parallel()
	# a gap is left between them and the party; every other one drops in from above, the rest run in
	for i in 14:
		var g: AnimatedSprite2D = level.make_actor("goblin")
		var to: float = lead.position.x - 280.0 - 34.0 * i + randf_range(-10.0, 10.0)
		var y: float = level.GROUND_Y + float(i % 3) * 3.0
		level._party.add_child(g)
		swarm.append(g)
		if i % 2 == 1:
			g.play(&"idle")
			g.position = Vector2(to, y - 600.0)
			var d := 0.25 + i * 0.09
			run_in.tween_property(g, "position:y", y, 0.32).set_delay(d).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			run_in.tween_callback(_dust.bind(Vector2(to, level.GROUND_Y))).set_delay(d + 0.32)
			run_in.tween_callback(level.shake.bind(0.12, 2.0)).set_delay(d + 0.32)
		else:
			g.play(&"walk")
			g.speed_scale = randf_range(0.9, 1.2)
			g.position = Vector2(to - 760.0, y)
			run_in.tween_property(g, "position:x", to, 760.0 / 430.0).set_delay(i * 0.07)
			run_in.tween_callback(g.play.bind(&"idle")).set_delay(i * 0.07 + 760.0 / 430.0)
	await run_in.finished
	await get_tree().create_timer(0.5).timeout
	await level.say_lines([
		[who, "..."],
		[who, "Ok maybe the %s bit off a bit more than he can chew this time." % title],
	])
	# they all jump: "!", and run off scared into the rubble
	var marks: Array = []
	var hop := create_tween().set_parallel()
	for g: AnimatedSprite2D in swarm:
		marks.append(_mark(g, "!", GOBLIN_ABOVE))
		var y0 := g.position.y
		hop.tween_property(g, "position:y", y0 - 18.0, 0.1).set_ease(Tween.EASE_OUT)
		hop.tween_property(g, "position:y", y0, 0.1).set_ease(Tween.EASE_IN).set_delay(0.1)
		g.play(&"hurt")
	await hop.finished
	await get_tree().create_timer(0.5).timeout
	for l: Node in marks:
		l.queue_free()
	_sfx(SCURRY, -4.0)
	var flee := create_tween().set_parallel()
	for g: AnimatedSprite2D in swarm:
		g.flip_h = true
		g.play(&"walk")
		g.speed_scale = 1.4
		var d := g.position.x - MOTHER_FROM + 60.0
		flee.tween_property(g, "position:x", MOTHER_FROM - 60.0, d / 620.0).set_delay(randf_range(0.0, 0.3))
		flee.tween_property(g, "modulate:a", 0.0, 0.3).set_delay(maxf(0.0, d / 620.0 - 0.05))
	await flee.finished
	for g: AnimatedSprite2D in swarm:
		g.queue_free()
	await level.say_lines([
		[who, "Oh.."],
		[who, "YEAH! And STAY out!"],
	])
	await _rumble()
	# out of the rubble: their mother
	var mom: AnimatedSprite2D = level.make_actor("mother_goblin")
	mom.position = Vector2(MOTHER_FROM - 80.0, level.GROUND_Y)
	mom.play(&"walk")
	level._party.add_child(mom)
	level.npcs["mother"] = mom
	var stop_x := lead.position.x - 380.0   # a good way off: the charge closes it
	var walk := create_tween()
	walk.tween_property(mom, "position:x", stop_x, (stop_x - mom.position.x) / 150.0)
	await walk.finished
	mom.play(&"idle")
	level.shake(0.25, 4.0)
	await get_tree().create_timer(0.6).timeout
	var lead_name := String(Game.PARTY_INFO[who]["name"]).capitalize()
	await level.say_lines([
		[who, "She’s… RIGHT behind me… isn’t she?"],
		[second_id, "…"],
		[second_id, "She’s right in front of you %s…" % lead_name],
	])
	# she charges
	mom.play(&"walk")
	mom.speed_scale = 2.5
	_sfx(STOMP_CHARGE, 0.0)
	var charge := create_tween()
	charge.tween_property(mom, "position:x", lead.position.x - 60.0, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await charge.finished
	# the moment she hits them: a jolt and a white flash, and the fight is already up underneath it
	level.shake(0.3, 10.0)
	var flash := ColorRect.new()
	flash.color = Color.WHITE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	var flash_layer := CanvasLayer.new()
	flash_layer.layer = 50
	flash_layer.add_child(flash)
	add_child(flash_layer)
	var fade := create_tween()
	fade.tween_property(flash, "color:a", 0.0, 0.3)
	fade.tween_callback(flash_layer.queue_free)
	mom.play(&"idle")
	mom.speed_scale = 1.0
	var third_id := ""
	for f: PartyMember in level.followers:
		if f.id != second_id:
			third_id = f.id
	var start_lines: Array = [[second_id, "Great job, %s. You pissed off their leader." % lead_name]]
	if third_id != "":
		start_lines.append([third_id, "I think... that’s their... “mother”"])
	start_lines.append([who, "You know what guys, this is on me. I can admit when I’ve made a mistake."])
	level.cam_focus = null
	focus.queue_free()
	for f: PartyMember in level.followers:
		f.scripted = false
	# Martin: these are said in the fight, once it's up
	await level.start_battle_spec({"id": "mother", "battle": "mother_goblin"}, {"intro_lines": start_lines})
	level._begin()
	_hold(true)
	await _after_mother()
	_hold(false)


## After the mother goblin: Sanjeev looks the crown over, can't explain it, and calls up the mana as
## GHOST COC to walk them through equipping it (the TAB menu's ITEMS) and SPECIAL in fights.
func _after_mother() -> void:
	var sanj := _member("sanjeev")
	await level.say_lines([
		["sanjeev", "Well that was... interesting."],
		["joseph", "Hey man, we got her goblin treasure."],
		["joseph", "I’m not complaining."],
		["ben", "We also got her crown... do you think it does anything?"],
		["sanjeev", "Let me see that."],
	])
	if sanj != null:
		await _analyze(sanj, CROWN_BIG, 3.2)
	await level.say_lines([
		["sanjeev", "We can use it to call a goblin to like come... and like guard for us. But like only once per fight?"],
		["joseph", "What?"],
		["ben", "You’re really bad at explaining stuff Sanjeev."],
		["sanjeev", "BRO."],
		["sanjeev", "Ok let me like. Let me try something..."],
	])
	# everyone walks to their marks first, so the party and the ghost are all on screen together
	# (they come out of the fight up against the right wall, and the ghost used to pop up past it)
	var stage := await _stage_for_ghost(sanj)
	var gx: float = stage["gx"]
	var focus: Node2D = stage["focus"]
	if sanj != null:
		sanj.face(1)
		sanj.sprite.play(&"cast")
		await get_tree().create_timer(0.5).timeout
	var ghost: AnimatedSprite2D = level.make_actor("ghost_coc")
	ghost.position = Vector2(gx, level.GROUND_Y - 30.0)
	ghost.modulate = Color(1.6, 1.8, 2.0, 0.0)
	ghost.flip_h = true
	level._party.add_child(ghost)
	_sparkle_burst(ghost.position + Vector2(0, -110))
	var appear := create_tween()
	appear.tween_property(ghost, "modulate", Color(1, 1, 1, 0.92), 0.9)
	var bob := ghost.create_tween().set_loops()
	bob.tween_property(ghost, "position:y", level.GROUND_Y - 44.0, 0.9).set_trans(Tween.TRANS_SINE)
	bob.tween_property(ghost, "position:y", level.GROUND_Y - 30.0, 0.9).set_trans(Tween.TRANS_SINE)
	await appear.finished
	if sanj != null:
		sanj.sprite.play(&"idle")
	for m in [level.player] + Array(level.followers):
		(m as PartyMember).face_towards(gx)
	await level.say_lines([
		["ghost_coach", "Hey boys, it’s me, [b]Ghost Coach O’Connor[/b]!"],
		["ben", "YOU CAN SUMMON COACH O’CONNOR’S GHOST??"],
		["sanjeev", "I just asked the mana to manifest and explain stuff to us in a form we would understand. This isn’t really him."],
		["ghost_coc", "You can call me Ghost COC for short!"],
		["joseph", "I am NOT calling him that."],
	])
	await _equip_walkthrough()
	await level.say_lines([["ghost_coc", "GHOST COC, OUT!"]])
	_sparkle_burst(ghost.position + Vector2(0, -110))
	var gone := create_tween().set_parallel()
	gone.tween_property(ghost, "modulate", Color(1.6, 1.8, 2.0, 0.0), 0.7)
	gone.tween_property(ghost, "scale:y", ghost.scale.y * 1.4, 0.7)
	await gone.finished
	bob.kill()
	ghost.queue_free()
	await get_tree().create_timer(0.4).timeout
	await level.say_lines([
		["ben", "I can’t lie, that was really helpful. Thanks Sanjeev."],
		["sanjeev", "No problem baby bro."],
		["sanjeev", "Now let’s keep going forward, we still need to find a way to get into the boys’ dorm."],
		["joseph", "We should probably have someone equip that crown too. It sounds OP."],
	])
	level.cam_focus = null
	focus.queue_free()
	RPG.set_flag("blue_room/ghost_coc")


## The after-mother ghost scene's marks: a spot the camera can sit on with the whole stage in the
## room, the other two on the left (in the order they're standing), Sanjeev in front of them, and
## the ghost to his right. They all walk there together and the camera holds on the middle.
func _stage_for_ghost(sanj: PartyMember) -> Dictionary:
	var half: float = level.get_viewport_rect().size.x / 2.0
	var lo: float = level._room_left() + half
	var hi: float = level._room_right() - half
	var members: Array = [level.player] + Array(level.followers)
	var mid := 0.0
	for m in members:
		mid += (m as PartyMember).position.x
	mid /= float(members.size())
	var cx: float = (lo + hi) / 2.0 if lo > hi else clampf(mid, lo, hi)
	var focus := Node2D.new()
	focus.position = Vector2(cx, level.GROUND_Y)
	level.add_child(focus)
	level.cam_focus = focus
	var others: Array = members.filter(func(m): return m != sanj)
	others.sort_custom(func(a, b): return (a as PartyMember).position.x < (b as PartyMember).position.x)
	var marks: Array = []
	var x := cx - 70.0 - 125.0 * float(others.size())
	for m in others:
		marks.append([m, x])
		x += 125.0
	if sanj != null:
		marks.append([sanj, cx - 70.0])
	var longest: PartyMember = null
	var far := -1.0
	for mk in marks:
		var d := absf(float(mk[1]) - (mk[0] as PartyMember).position.x)
		if d > far:
			far = d
			longest = mk[0]
	for mk in marks:
		if mk[0] != longest:
			_walk_to(mk[0], mk[1])
	if longest != null:
		await _walk_to(longest, float(marks.filter(func(mk): return mk[0] == longest)[0][1]))
	await get_tree().create_timer(0.15).timeout
	for mk in marks:
		(mk[0] as PartyMember).face(1)
	return {"gx": cx + 250.0, "focus": focus}


## Ghost COC opens the TAB menu on the crown and explains equipping and SPECIAL.
func _equip_walkthrough() -> void:
	await level.say_lines([["ghost_coc", "You just got an [b]EQUIPABLE ITEM[/b]!"]])
	Game.play_select()
	var menu = MENU.new()
	menu.tutorial = true
	level.add_child(menu)
	var tb: CanvasLayer = level._talk_box
	var tb_layer := tb.layer
	tb.layer = 45
	tb.set_bottom(true)
	await get_tree().process_frame
	menu.show_item(CROWN)
	menu.highlight("item_row")
	await level.say_lines([["ghost_coc", "You can equip it here, in the ITEMS tab of the menu."]])
	menu.highlight("item_info")
	await level.say_lines([["ghost_coc", "Pick it to see what it does."]])
	menu.show_picker(true)
	menu.highlight("picker")
	await level.say_lines([
		["ghost_coc", "And press E on it to choose who should equip it."],
		["ghost_coc", "Right now no one has anything, but if they do you’ll also see what they currently have, to see if it’s worth switching out."],
	])
	menu.show_picker(false)
	menu.highlight("item_info")
	await level.say_lines([
		["ghost_coc", "This item will give you access to an action in the [b]SPECIAL[/b] tab of the battle menu in a fight!"],
		["ghost_coc", "This specific item lets you summon a goblin once per fight to tank hits for you, while you attack from behind him."],
		["ghost_coc", "He only has 3 HP, but he stays until he’s knocked out, and he takes the whole hit, no matter how big. That’s certainly useful!"],
		["ghost_coc", "And you won’t lose your action!"],
	])
	menu.highlight("")
	await level.say_lines([
		["ghost_coc", "Not all [b]EQUIPABLE ITEMS[/b] will have similar effects, some just boost your stats or have other passive effects."],
		["ghost_coc", "Make sure to check item descriptions for details!"],
	])
	tb.layer = tb_layer
	tb.set_bottom(false)
	menu.queue_free()
	await get_tree().process_frame


const CROWN := "Crown of the Mother Goblin"
## The crown, big, for Sanjeev to hold up in his orb (tools/build_crown.py).
const CROWN_BIG := "res://assets/items/crown_mother_goblin_big.png"
## Where the orb is in each frame of Sanjeev's "analyze" strip (frame pixels, from its top left):
## tools/build_sanjeev_analyze.py prints these.
const ANALYZE_ORB := [[67, 53], [71, 40], [76, 33], [82, 44]]


## Sanjeev studies something in his blue orb: the "analyze" loop, with the thing floating in the orb.
## Works for any item: pass its picture.
func _analyze(m: PartyMember, tex_path: String, secs: float) -> void:
	m.face(1)
	m.sprite.play(&"analyze")
	var item := Sprite2D.new()
	item.texture = load(tex_path)
	item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	item.scale = Vector2.ONE * 0.36   # a bit bigger than the orb, over it
	m.sprite.add_child(item)
	var place := func() -> void:
		var e: Array = PartyMember.ART["sanjeev"]["strips"]["analyze"]
		var idx: int = int((e[2] as Array)[clampi(m.sprite.frame, 0, (e[2] as Array).size() - 1)])
		var a: Array = ANALYZE_ORB[clampi(idx, 0, ANALYZE_ORB.size() - 1)]
		var x := float(a[0]) - float(e[1]) / 2.0
		if m.sprite.flip_h:
			x = -x
		item.position = Vector2(x, float(a[1]) - 50.0) + m.sprite.offset
	place.call()
	m.sprite.frame_changed.connect(place)
	var glow := item.create_tween().set_loops()
	glow.tween_property(item, "modulate", Color(1.4, 1.5, 1.8), 0.5)
	glow.tween_property(item, "modulate", Color.WHITE, 0.5)
	await get_tree().create_timer(secs).timeout
	m.sprite.frame_changed.disconnect(place)
	item.queue_free()
	m.sprite.play(&"idle")


## The Memory Unlock spell, for Sanjeev's orb (tools/build_spell_paper.py).
const SPELL_PAPER := "res://assets/items/memory_unlock_spell_big.png"
## Where everyone stands at the lounge printer (level x): Ben and Sanjeev left of it, Joseph right of
## it by the round table, so the giant red button (bg x 444-463, about level x 1812) stays in view.
const PRINTER_MARKS := {"ben": 1440.0, "sanjeev": 1560.0, "joseph": 1890.0}


## The lounge printer: everyone takes their place round it, Sanjeev takes the spell off the tray
## and reads it in his orb, and they get ready to leave.
func _lounge_printer() -> void:
	_hold(true)
	var focus := Node2D.new()
	focus.position = Vector2(1660.0, level.GROUND_Y)
	level.add_child(focus)
	level.cam_focus = focus
	var walks: Array = []
	for id: String in PRINTER_MARKS:
		var m := _member(id)
		if m != null:
			walks.append(m)
	walks.sort_custom(func(p, q): return absf(PRINTER_MARKS[(p as PartyMember).id] - (p as PartyMember).position.x) < absf(PRINTER_MARKS[(q as PartyMember).id] - (q as PartyMember).position.x))
	for i in walks.size():
		var m: PartyMember = walks[i]
		if i < walks.size() - 1:
			_walk_to(m, PRINTER_MARKS[m.id])
		else:
			await _walk_to(m, PRINTER_MARKS[m.id])
	await get_tree().create_timer(0.2).timeout
	for m: PartyMember in walks:
		m.face(1 if m.id != "joseph" else -1)
	await level.say_lines(LINES["lounge_found"])
	# he takes it: the paper leaves the tray
	RPG.set_flag("lounge3/paper")
	level.refresh_decals()
	Game.play_select()
	var sanj := _member("sanjeev")
	if sanj != null:
		await _analyze(sanj, SPELL_PAPER, 3.2)
	await level.say_lines(LINES["lounge_read"])
	await _lounge_button(focus)
	level.cam_focus = null
	focus.queue_free()
	_hold(false)


const LAB_TRANSFORM := preload("res://scripts/gssm/lab_transform.gd")
const LAB_BOTS := preload("res://scripts/gssm/lab_bots.gd")
const ELEVATOR_DOORS := preload("res://scripts/gssm/elevator_doors.gd")
const LAB_FIX := preload("res://scripts/gssm/lab_fix.gd")


## Joseph and the giant red button: he slaps it, and the lounge turns into a lab round them.
func _lounge_button(focus: Node2D) -> void:
	var jo := _member("joseph")
	if jo != null:
		jo.face(-1)
	await level.say_lines(LINES["lounge_button"])
	if jo != null:
		jo.sprite.play(&"attack")
	var lab: Node2D = LAB_TRANSFORM.new()
	lab.level = level
	lab.focus = focus   # the camera goes over to the middle of the room for the change, then back
	await lab.play()
	if jo != null:
		jo.sprite.play(&"idle")
	for id: String in ["ben", "sanjeev", "joseph"]:
		var m := _member(id)
		if m != null:
			m.face(1 if id != "joseph" else -1)
	await level.say_lines(LINES["lounge_button_after"])
	# Joseph comes back over to the others, and the camera takes in the floor where the bots come in
	if jo != null:
		await _walk_to(jo, 1690.0)
		jo.face(-1)
	for id: String in ["ben", "sanjeev"]:
		var m := _member(id)
		if m != null:
			m.face(-1)
	var pan := create_tween()
	pan.tween_property(focus, "position:x", 1290.0, 1.0).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	await pan.finished
	var bots: Node2D = LAB_BOTS.new()
	bots.level = level
	level._party.add_child(bots)
	await bots.firbot()
	await bots.irtijbot()
	await bots.kimreybot()
	await level.say_lines(LINES["lab_bots"])
	await lab.alarm_off()
	bots.queue_free()
	await level.start_battle_spec({"id": "bots", "battle": "lab_bots"})
	level._begin()
	_hold(true)
	# (the drones, the bench and Mecha Kirti happen inside that fight: scripts/battle/kirti_bench.gd)
	lab.finish()
	await level.say_lines(LINES["lounge_after"])
	await _lab_fix()
	_hold(false)


## After the fight, in the lab (Martin, 2026-12-26): Joseph fixes the bots' code on the giant computer (the
## Claude mark, the working screen, the green check), the shutters open and the elevator comes back online,
## a fifth vat slides out and KIRTINATOR (ACT I) steps out of it. His lines, Ghost COC, a fight menu with just
## Joseph (the Kirtinator tutorial, battle kirti_tutorial), RIDE MODE (he folds into an RC car that follows
## Joseph from now on), and Ben gets everyone moving to the gym.
func _lab_fix() -> void:
	var jo := _member("joseph")
	var ben := _member("ben")
	var sanj := _member("sanjeev")
	var fx: Node2D = LAB_FIX.new()
	fx.setup(level)
	# the camera frames the computer, the vats and the party for the whole scene (Martin: it was left
	# where the button scene had it, on the racks, with everyone off the left of the screen)
	var cam := Node2D.new()
	level.add_child(cam)
	cam.position.x = level._camera.position.x
	level.cam_focus = cam
	create_tween().tween_property(cam, "position:x", 520.0, 1.6).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	await level.say_lines(LINES["lab_fix_a"])
	# Joseph to the giant computer; the twins follow, keeping their distance
	# (from the red button that's right across the room: a brisk walk, not a long one)
	var far := 0.0
	for pair: Array in [[jo, 300.0], [ben, 640.0], [sanj, 730.0]]:
		if pair[0] != null:
			far = maxf(far, absf((pair[0] as PartyMember).position.x - float(pair[1])))
			_walk_to(pair[0], float(pair[1]), 380.0)
	await get_tree().create_timer(far / 380.0 + 0.3).timeout
	for m in [ben, sanj]:
		if m != null:
			m.face(-1)
	if jo != null:
		jo.face(-1)
	await level.say_lines(LINES["lab_fix_b"])
	await fx.claude()
	await level.say_lines(LINES["lab_fix_c"])
	await fx.work(3.2)
	await fx.check()
	RPG.set_flag("dorm/floor3_clear")   # the elevator runs again (floors 1 and 3)
	await level.say_lines(LINES["lab_fix_d"])
	await fx.open_shutters()
	level._build_marks()
	await level.say_lines(LINES["lab_fix_e"])
	# the fifth vat slides out behind Joseph, between him and the twins; he turns round
	await fx.vat_out(470.0)
	if jo != null:
		jo.face(1)
	await get_tree().create_timer(0.4).timeout
	await fx.release()
	RPG.set_flag(RPG.KIRTI_FLAG)
	var lines: Array = LINES["lab_fix_f"]
	await level.say_lines(lines.slice(0, 2))
	await level.say_lines(lines.slice(2))
	await level.say_lines(LINES["kirtinator_after"])
	# Ghost COC: Joseph's got a new ability
	var ghost := await _ghost_in(880.0)
	await level.say_lines(LINES["kirtinator_ghost"])
	# a fight menu with just Joseph: the tutorial (rpg_stats.json lessons "kirtinator")
	await level.start_battle_spec({"id": "kirti_tutorial", "battle": "kirti_tutorial"}, {"no_intro": true})
	level._begin()
	_hold(true)
	await _ghost_out(ghost)
	# RIDE MODE
	if jo != null:
		jo.face(1)
	await level.say_lines(LINES["kirtinator_ride"])
	var at: Vector2 = await fx.to_car()
	RPG.set_flag("lounge3/kirti_ride")
	level.make_rc_car(at.x)   # a car where he stood, then he drives over behind Joseph
	await get_tree().create_timer(1.4).timeout
	await level.say_lines(LINES["kirtinator_ride_after"])
	await level.say_lines(LINES["lab_leave"])
	fx.finish()
	level.cam_focus = null
	cam.queue_free()
	# after the Kirtinator fight and all the talk: everyone levels up (Martin, 2026-12-27; once)
	if not RPG.has_flag("lounge3/kirti_xp"):
		RPG.set_flag("lounge3/kirti_xp")
		RPG.level_up_all()
		await _level_up_banner()
		level.toast("LEVEL UP!  TAB: MENU")


## A story level up: LEVEL UP AVAILABLE! pops up in the middle of the screen in gold with a chime and a burst of
## sparkles round the party, holds a moment and fades.
func _level_up_banner() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	level.add_child(layer)
	var vp := get_viewport().get_visible_rect().size
	var l := Label.new()
	l.text = "LEVEL UP AVAILABLE!"
	l.add_theme_font_override("font", load("res://assets/fonts/PressStart2P-Regular.ttf"))
	l.add_theme_font_size_override("font_size", 40)
	l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(vp.x, 80.0)
	l.pivot_offset = Vector2(vp.x / 2.0, 40.0)
	l.position = Vector2(0.0, vp.y * 0.32)
	l.scale = Vector2(0.2, 0.2)
	l.modulate.a = 0.0
	layer.add_child(l)
	_sfx(SPELL_SFX, -2.0)
	for m in [level.player] + level.followers:
		_sparkle_burst((m as Node2D).position + Vector2(0.0, -110.0))
	var tw := create_tween().set_parallel()
	tw.tween_property(l, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 1.0, 0.2)
	await tw.finished
	# it pulses for a bit, then fades
	for i in 3:
		var pulse := create_tween()
		pulse.tween_property(l, "scale", Vector2(1.08, 1.08), 0.25).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)
		await pulse.finished
	await get_tree().create_timer(1.0).timeout
	var out := create_tween()
	out.tween_property(l, "modulate:a", 0.0, 0.5)
	await out.finished
	layer.queue_free()


## A burst of pale blue sparkles (Sanjeev's magic) at a point on the stage.
func _sparkle_burst(at: Vector2) -> void:
	for i in 26:
		var p := ColorRect.new()
		var sz := randf_range(4.0, 9.0)
		p.size = Vector2(sz, sz)
		p.color = Color(0.6, 0.9, 1.0).lerp(Color.WHITE, randf())
		var h := Node2D.new()
		h.position = at
		h.z_index = 50
		h.add_child(p)
		level._party.add_child(h)
		var ang := randf() * TAU
		var to := at + Vector2(cos(ang), sin(ang)) * randf_range(60, 150)
		var tw := h.create_tween().set_parallel()
		tw.tween_property(h, "position", to, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(p, "modulate:a", 0.0, 0.6).set_delay(0.2)
		tw.chain().tween_callback(h.queue_free)


## The first time in Mrs. Bunn's inn: she spots them, and Joseph runs to the desk, overjoyed.
func _bunn_enter() -> void:
	_hold(true)
	var bunn: Node2D = level.npcs.get("bunn_npc")
	if bunn != null:
		await _pop(bunn, "!", 215.0, CLOTH_TURN)
	await level.say_lines([["bunn", "Kids! Hi!"]])
	var jo := _member("joseph")
	if jo != null:
		jo.face(1)
		await _pop(jo, "!", 300.0, CLOTH_TURN_3)
	await level.say_lines([["joseph", "MRS. BUNN!"]])
	if jo != null:
		# a dash to the desk
		var was := walk_speed
		walk_speed = was * 2.4
		jo.sprite.speed_scale = 1.9
		_sfx(RUN_STEPS, -6.0)
		await _walk_to(jo, 360.0)
		jo.sprite.speed_scale = 1.0
		walk_speed = was
		jo.face(1)
		var hop := create_tween()
		hop.tween_property(jo, "position:y", jo.position.y - 14.0, 0.08)
		hop.tween_property(jo, "position:y", jo.position.y, 0.08)
		await hop.finished
	await level.say_lines([
		["joseph", "THANK GOD YOU’RE OK OH MY LORD YOU HAVE NO IDEA HOW WORRIED I WAS!!!"],
		["bunn", "Oh, sweetheart, you’re too sweet!"],
		["bunn", "But I spent the 90s working on missile tracking software for the US Government."],
		["bunn", "I’m DEFINITELY responsible for a lot of deaths in the Middle East."],
		["bunn", "What I’m trying to say, is that I’m tough as nails!"],
		["sanjeev", "We’re glad you’re alright Mrs. Bunn."],
		["bunn", "You guys look so tired!"],
		["bunn", "Rest here, I promise it’s safe!"],
		["bunn", "Only 10 Silver a night for a safe [b]Long Rest[/b]!"],
	])
	await _bunn_spell_news()
	_hold(false)


## Sanjeev bought a spell from Dr. Godwin and hasn't rested since: Ghost COC pops out to say a long
## rest lets him prepare it (once a new spell; the prep screen clears it).
func _bunn_spell_news() -> void:
	if not RPG.has_flag("sanjeev/new_spell") or RPG.has_flag("sanjeev/new_spell_told"):
		return
	_hold(true)
	var sanj := _member("sanjeev")
	var gx: float = (sanj.position.x if sanj != null else level.player.position.x) + 200.0
	if sanj != null:
		sanj.face(1)
		sanj.sprite.play(&"cast")
		await get_tree().create_timer(0.4).timeout
	var ghost := await _ghost_in(gx)
	if sanj != null:
		sanj.sprite.play(&"idle")
	await level.say_lines([
		["ghost_coc", "[b]GHOST COC[/b] HERE!"],
		["ghost_coc", "Sanjeev, you learned a new spell just now, this [b]Long Rest[/b] will allow you to equip it!"],
	])
	await _ghost_out(ghost)
	RPG.set_flag("sanjeev/new_spell_told")
	_hold(false)


## A spell just bought from Dr. Godwin (the shop closes for it): Ghost COC pops out to say it's in the
## spellbook, and a Long Rest is where Sanjeev picks what he can cast (Martin's lines). Bunn's inn
## doesn't tell him again.
func _spell_bought() -> void:
	_hold(true)
	var ghost := await _ghost_in(level.player.position.x + 220.0)
	await level.say_lines([
		["ghost_coc", "[b]COACH COC[/b] HERE! You just added a new spell to your spellbook!"],
		["ghost_coc", "You'll have to take a [b]Long Rest[/b] to change the spells you can cast in battle."],
	])
	await _ghost_out(ghost)
	RPG.set_flag("sanjeev/new_spell_told")
	_hold(false)


## PASSIVE LIGHT just bought from Dr. Godwin (the shop closes for it): Sanjeev glows, says he can ditch
## the torch, and from now on walks with his own animations (no torch; the torch leaves the bag). In dark
## rooms the torch's ring of light still goes with him (party_member.set_light_aura). No Ghost COC: it
## takes no spell slot, so there's nothing to prepare.
func _passive_light() -> void:
	_hold(true)
	var sanj := _member("sanjeev")
	if sanj != null:
		sanj.sprite.play(&"cast")
		_sparkle_burst(sanj.position + Vector2(0, -110))
		var glow := sanj.create_tween()
		glow.tween_property(sanj, "modulate", Color(1.5, 1.4, 1.1), 0.35)
		glow.tween_property(sanj, "modulate", Color.WHITE, 0.6)
		await glow.finished
		sanj.sprite.play(&"idle")
	await level.say_lines([
		["sanjeev", "I have a natural light aura now!"],
		["sanjeev", "I can get rid of this stupid torch."],
	])
	# the torch goes: out of the bag, and off his animations
	RPG.items.erase("Torch")
	RPG.save()
	if sanj != null:
		_sparkle_burst(sanj.position + Vector2(0, -110))
	level.refresh_torch()
	level._refresh_bag()
	Game.log_beat("gssm: passive light, torch gone")
	await get_tree().create_timer(0.3).timeout
	_hold(false)


## Ghost COC fades in at x, bobbing, facing left (at the party). Returns him for _ghost_out.
func _ghost_in(gx: float) -> AnimatedSprite2D:
	var ghost: AnimatedSprite2D = level.make_actor("ghost_coc")
	ghost.position = Vector2(gx, level.GROUND_Y - 30.0)
	ghost.modulate = Color(1.6, 1.8, 2.0, 0.0)
	ghost.flip_h = true
	level._party.add_child(ghost)
	_sparkle_burst(ghost.position + Vector2(0, -110))
	var appear := create_tween()
	appear.tween_property(ghost, "modulate", Color(1, 1, 1, 0.92), 0.9)
	var bob := ghost.create_tween().set_loops()
	bob.tween_property(ghost, "position:y", level.GROUND_Y - 44.0, 0.9).set_trans(Tween.TRANS_SINE)
	bob.tween_property(ghost, "position:y", level.GROUND_Y - 30.0, 0.9).set_trans(Tween.TRANS_SINE)
	ghost.set_meta("bob", bob)
	await appear.finished
	for m in [level.player] + Array(level.followers):
		(m as PartyMember).face_towards(gx)
	return ghost


func _ghost_out(ghost: AnimatedSprite2D) -> void:
	_sparkle_burst(ghost.position + Vector2(0, -110))
	var gone := create_tween().set_parallel()
	gone.tween_property(ghost, "modulate", Color(1.6, 1.8, 2.0, 0.0), 0.7)
	gone.tween_property(ghost, "scale:y", ghost.scale.y * 1.4, 0.7)
	await gone.finished
	(ghost.get_meta("bob") as Tween).kill()
	ghost.queue_free()
	await get_tree().create_timer(0.3).timeout


## Bedtime at Bunn's, after paying: the first time, Sanjeev heads for a bed and gets sent to the cage;
## after that, "You know the drill." Then everyone walks slowly to their spot (level._inn lies them
## down and turns the lights off).
func _bunn_bed(t: Dictionary) -> void:
	_hold(true)
	var sanj := _member("sanjeev")
	var spots := {}   # who -> x to stand at (the middle of their bed / the cage)
	for s: Dictionary in t.get("inn_sleep", []):
		var x := float(s["x"])
		if s.has("tex"):
			var tex: Texture2D = load(String(s["tex"]))
			x += tex.get_width() / float(s.get("frames", 4)) * PartyMember.pixel_scale(String(s["who"])) * 0.5
		spots[String(s["who"])] = x
	if not RPG.has_flag("bunn_room/caged"):
		await level.say_lines([["sanjeev", "Thanks a lot Mrs. Bunn."]])
		if sanj != null:
			await _walk_to(sanj, sanj.position.x + 150.0)
		var bunn: Node2D = level.npcs.get("bunn_npc")
		await level.say_lines([["bunn", "Where do you think YOU’RE going?"]])
		if sanj != null:
			sanj.face_towards(bunn.position.x if bunn != null else 452.0)
		await level.say_lines([
			["sanjeev", "..."],
			["sanjeev", "To bed?"],
			["bunn", "Monkeys sleep in the cage."],
			["sanjeev", "..."],
			["sanjeev", "You’re not serious...?"],
		])
		level.shake(0.9, 16.0)
		_sfx(DESK_SLAM, -1.0)
		await level.say_lines([["bunn", "DIRTY RETARDED ASS MONKEYS SLEEP IN THE CAGE!"]])
		await level.say_lines([["sanjeev", "OK OK OK!"]])
		if sanj != null:
			var was := walk_speed
			walk_speed = was * 2.4
			sanj.sprite.speed_scale = 1.9
			await _walk_to(sanj, float(spots.get("sanjeev", 272.0)))
			sanj.sprite.speed_scale = 1.0
			walk_speed = was
			await _into_cage(sanj, t)
		await level.say_lines([["bunn", "Sleep well dears!"]])
		RPG.set_flag("bunn_room/caged")
	else:
		await level.say_lines([
			["bunn", "You know the drill."],
			["sanjeev", "Yeah, I got it."],
		])
		if sanj != null and spots.has("sanjeev"):
			await _slow_walk(sanj, float(spots["sanjeev"]))
			await _into_cage(sanj, t)
	# Joseph and Ben, slowly, to their beds (side by side); Martin to his spot on the floor
	var walking := [0]
	for who in ["joseph", "ben", "martin"]:
		var m := _member(who)
		if m != null and spots.has(who):
			walking[0] += 1
			(func() -> void:
				await _slow_walk(m, float(spots[who]))
				walking[0] -= 1).call()
	while walking[0] > 0:
		await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	# still held: let go here and the followers walk back to the leader (out of bed, out of the cage)
	# while the lights go down (Martin). level._inn lets them go once they wake up.


## Sanjeev crawls into the dog crate: down on all fours, in through the door (back to where he sleeps,
## "inn_sleep"'s y), and the bars close over him (the "over" picture; level._inn frees it once the
## night's sleepers are laid out).
func _into_cage(sanj: PartyMember, t: Dictionary) -> void:
	var spot: Dictionary = {}
	for s: Dictionary in t.get("inn_sleep", []):
		if String(s["who"]) == "sanjeev":
			spot = s
	sanj.face(-1)
	sanj.set_torch(false, false)   # the torch (or PASSIVE LIGHT's glow) stays outside the crate (Martin); level._inn gives it back after the rest
	sanj.set_meta("inn_floor", sanj.position)   # where he gets up to in the morning (level._inn)
	sanj.sprite.play(&"crouch_idle")
	await get_tree().create_timer(0.25).timeout
	if spot.is_empty():
		return
	var anims: SpriteFrames = sanj.sprite.sprite_frames
	sanj.sprite.play(&"crouch_walk" if anims.has_animation(&"crouch_walk") else &"crouch_idle")
	var crawl := create_tween()
	crawl.tween_property(sanj, "position", Vector2(float(spot["x"]), float(spot["y"])), 0.8)
	await crawl.finished
	sanj.sprite.play(&"crouch_idle")
	sanj.face(1 if not bool(spot.get("flip", false)) else -1)
	if spot.has("over"):
		var bars := Sprite2D.new()
		bars.texture = load(String(spot["over"]))
		bars.centered = false
		bars.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bars.scale = Vector2.ONE * level.SCALE
		# the crate is against the back wall: Sanjeev and its bars go behind the rest of the party, so
		# Ben and Joseph walk past in front of it to their beds, not under the bars (Martin)
		sanj.set_meta("inn_index", sanj.get_index())   # level._inn puts him back in his place in the morning
		var back := sanj.get_index()   # behind every other party member (NPCs and their layers stay further back)
		for c: Node in level._party.get_children():
			if c is PartyMember:
				back = mini(back, c.get_index())
		level._party.move_child(sanj, back)
		level._party.add_child(bars)
		level._party.move_child(bars, back + 1)
		level.inn_props.append(bars)
		var click := AudioStreamPlayer.new()   # the crate door shuts
		click.stream = load("res://assets/sfx/die_tick.wav")
		add_child(click)
		click.play()
		click.finished.connect(click.queue_free)
	await get_tree().create_timer(0.3).timeout


## A tired walk: half speed, legs slow.
func _slow_walk(m: PartyMember, x: float) -> void:
	m.sprite.speed_scale = 0.55
	await _walk_to(m, x, walk_speed * 0.45)
	m.sprite.speed_scale = 1.0


## A "!" or "?" over someone, left up until it's freed (for a crowd all at once).
func _mark(who: Node2D, mark: String, above: float) -> Label:
	var l := Label.new()
	l.text = mark
	l.add_theme_font_override("font", load("res://assets/fonts/PressStart2P-Regular.ttf"))
	l.add_theme_font_size_override("font_size", 32)
	l.add_theme_color_override("font_color", Color(1, 0.92, 0.3))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.position = Vector2(who.position.x - 14.0, who.position.y - above)
	level.add_child(l)
	return l



# ------------------------------------------------------------------ the Warden

const TIME_FREEZE := preload("res://assets/sfx/time_freeze.wav")
const TIME_RESUME := preload("res://assets/sfx/time_resume.wav")
const ARMOR_STEP := preload("res://assets/sfx/armor_step.wav")
const SWORD_SLASH := preload("res://assets/sfx/sword_slash.wav")
const HEAVY_IMPACT := preload("res://assets/sfx/heavy_impact.wav")
const BODY_FALL := preload("res://assets/sfx/body_fall.wav")
## The frozen world: everything drawn before it turns grey-blue. The Warden is drawn after it (a
## higher z), so he stays in full colour, and so do the cuts he leaves.
const FROZEN_SHADER := """shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float amt = 0.0;
uniform float flash = 0.0;
uniform vec2 center = vec2(0.5);
uniform float radius = 0.0;
void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 frozen = vec3(g) * vec3(0.78, 0.86, 1.08) * 0.9;
	c = mix(c, frozen, amt);
	// THE WORLD: inside the sphere the colours turn inside out, with a bright rim
	vec2 d = (SCREEN_UV - center) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float r = length(d);
	if (r < radius) {
		c = vec3(1.0) - c;
		c = mix(c, c * vec3(0.7, 0.8, 1.25), 0.5);
	}
	float rim = smoothstep(0.02, 0.0, abs(r - radius)) * step(0.001, radius);
	COLOR = vec4(c + vec3(flash) + rim * vec3(0.9, 0.95, 1.0), 1.0);
}"""
const FROZEN_Z := 90
const WARDEN_Z := 95
## Where the party lines up, left of the volleyball bin (leader first).
const WARDEN_MARKS := [330.0, 245.0, 160.0, 75.0]
## How far right of a victim the Warden stands to land the lunge (his blade reaches ~124 px at his
## 5'6" scale, 2.27).
const WARDEN_REACH := 109.0
## His walking speed (px/s): matched to his stride at that scale, so his feet don't slide.
const WARDEN_WALK := 78.0
## Where the bodies end up (mabel_dead / kevius_dead in the level file): each staggers 60 px aside from
## where they stood (530 and 625) as they bleed out, so they lie apart, Mabel head left, Kevius head right.
const DEAD_X := {"mabel": 470.0, "kevius": 685.0}


## Back from the lab with the Memory Unlock spell (Martin, 2026-12-26): talking to Mabel or Kevius starts
## the talk, Sanjeev casts Memory Unlock, their memories come back, and as Mabel names him time stops
## (THE WORLD). The Warden walks in from the right in full colour, speaks, cuts Kevius down, then Mabel,
## and walks off.
## Time starts again: they drop where they stand. Plays once (gym/warden); their bodies stay.
## The talk before it is Martin's (2026-12-26), staged with the party and them stepping in and turning
## as they speak, and the rally music (RALLY_MUSIC) under Sanjeev's speech to the end.
func _warden() -> void:
	if RPG.has_flag("gym/warden"):
		return
	var mabel: AnimatedSprite2D = level.npcs.get("mabel_bin2")
	var kev: AnimatedSprite2D = level.npcs.get("kevius_bin2")
	if mabel == null or kev == null:
		return
	_hold(true)
	var party: Array = [level.player] + level.followers
	var cam: Camera2D = level._camera
	var focus := Node2D.new()
	focus.position.x = cam.position.x
	level.add_child(focus)
	level.cam_focus = focus
	create_tween().tween_property(focus, "position:x", 520.0, 1.2).set_trans(Tween.TRANS_SINE)
	# the party lines up on the left facing them: Ben in front (he does the telling), Sanjeev
	# beside him, Joseph behind, anyone else at the back
	var marks := {"ben": 280.0, "sanjeev": 210.0, "joseph": 140.0}
	var spare := 70.0
	var longest := 0.0
	for m: PartyMember in party:
		var x: float = marks.get(m.id, spare)
		if not marks.has(m.id):
			spare -= 75.0
		longest = maxf(longest, absf(x - m.position.x) / walk_speed)
		_walk_to(m, x)
	# they stop passing: the ball drops out of play, and they come over to meet the party
	for k: String in level.npcs.keys():
		if k.begins_with("_ball_"):
			(level.npcs[k] as Node2D).visible = false
	for a in [mabel, kev]:
		a.process_mode = Node.PROCESS_MODE_INHERIT
	_gym_step(mabel, 560.0, 150.0)
	_gym_step(kev, 665.0, 150.0)
	await get_tree().create_timer(longest + 0.25).timeout
	for m: PartyMember in party:
		m.face(1)
	var ben := _member("ben")
	var san := _member("sanjeev")
	var jo := _member("joseph")
	var lead: PartyMember = ben if ben != null else level.player
	var music_box: Array = [null]   # the rally music, once it starts
	await _gym_scene([
		["mabel", "So, did you guys find the spell?"],
		["sanjeev", "Yes, you were right about that spell collection."],
		["sanjeev", "We found it in my old room."],
		["mabel", "That's great!"],
		["mabel", "Go ahead, unlock our memories."],
		func() -> void: await _step(lead, 20.0),   # Ben steps up
		["ben", "Hold on, wait a second guys."],
		["ben", "There's something you should know."],
		["kevius", "What is it?"],
		["ben", "We aren't who you think we are."],
		["kevius", "You're not Benjamin?"],
		["ben", "Well, yes I am Benjamin. And this is Joseph and Sanjeev."],
		["ben", "But we aren't the ones that YOU know. Or, knew."],
		["mabel", "What do you mean?"],
		["ben", "Where we're from, this whole thing didn't happen."],
		["ben", "Everyone graduated, and went on to do their own thing."],
		func() -> void: await _step(jo, 15.0),
		["joseph", "Yeah, in our time Kevius lives with Wyatt and Varun."],
		["joseph", "and Mabel…"],
		["joseph", "Honestly, I’m not sure. I just remember you being kinda washed."],
		func() -> void: _turn(san, -1),            # Sanjeev turns round on Joseph
		["sanjeev", "That was unnecessary, Joseph."],
		func() -> void: _turn(san, 1),
		["sanjeev", "But yeah he’s not lying. You fuck up your hair and you get this ugly ass nose ring, look that’s not the point."],
		func() -> void: await _step(lead, 15.0),
		["ben", "THE POINT IS."],
		["ben", "We don’t know what happened that fucked up this world so much."],
		["ben", "And we don’t know why we were “summoned” here."],
		["ben", "Especially right now."],
		func() -> void: mabel.flip_h = false,      # she turns away
		["mabel", "This is a lot to take in…"],
		["kevius", "We lived normal lives…"],
		["kevius", "It almost makes this worse…"],
		["kevius", "Knowing that we all had futures, they were just taken from us."],
		["mabel", "Yeah, I mean I don’t want to be a foid… but everyone I know is dead here."],
		["mabel", "So it’s a real catch 22…"],
		["ben", "I’m sorry."],
		["ben", "I wish we knew more."],
		func() -> void: mabel.flip_h = true,       # back round to them
		["mabel", "But you can! If you unlock our memories, we can tell you who did this, and what happened to the school!"],
		func() -> void: await _gym_step(mabel, 530.0, 160.0),
		["mabel", "And you can stop him. You can give us our lives back!"],
		["sanjeev", "Mabel…"],
		func() -> void: await _gym_step(kev, 625.0, 160.0),
		["kevius", "Yeah, she’s right!"],
		["kevius", "You can help us!"],
		func() -> void: _turn(lead, -1),           # Ben looks away
		["ben", "I’m sorry, guys. But-"],
		# Sanjeev's speech: the music comes up under it
		func() -> void: await _rally_start(san, music_box),   # he steps up and turns to Ben
		["sanjeev", "Benjamin, wait."],
		["sanjeev", "I know what you’re going to say."],
		["sanjeev", "And I’m tempted to agree with you."],
		["sanjeev", "I want to get back to our normal lives too…"],
		func() -> void: _turn(san, 1),             # and back to Mabel and Kevius
		["sanjeev", "But… we can’t leave them here."],
		["sanjeev", "We must set things right."],
		["sanjeev", "I don’t know what brought us here, but there has to be a reason for it."],
		["sanjeev", "Vishnu, Greyson, Varun, Tobin, EVERYBODY here. In the face of death, they decided it was better to die standing than live on their knees."],
		["sanjeev", "And even though every fiber of my being is telling me to tuck my wand between my legs and run, I need to get off my knees and stand up for what’s right."],
		func() -> void: await _step(jo, 20.0),
		["joseph", "YEAH!"],
		["joseph", "I don’t know where the Joseph of this timeline is, but he’s obviously fighting like hell for this world."],
		["joseph", "And if he’s willing to put his neck on the line, then I am too!"],
		["ben", "Yare, yare…"],
		["ben", "Heh, you guys are such fools…"],
		["ben", "You’re gonna get yourselves killed…"],
		func() -> void: _turn(lead, 1),            # he turns back round, grinning
		["ben", "Heh, guess it can’t be helped!"],
		func() -> void: await _step(lead, 20.0),
		["ben", "Mabel! Kevius!"],
		["ben", "Listen up!"],
		["ben", "It's decided, open your minds!"],
		["ben", "Because if we’re going to set things right in this fucked up timeline, we’re gonna need all the info that’s locked away in there!"],
	])
	# Sanjeev steps up to them and casts Memory Unlock
	if san != null:
		await _walk_to(san, mabel.position.x - 150.0, 120.0)
		san.face(1)
	await get_tree().create_timer(0.5).timeout
	var rally: AudioStreamPlayer = music_box[0]
	if rally != null:   # the music falls away as he starts the spell
		var fm := create_tween()
		fm.tween_property(rally, "volume_db", -60.0, 2.5)
		fm.tween_callback(rally.queue_free)
		music_box[0] = null
	await _memory_unlock(san, mabel, kev)
	await level.say_lines([
		["mabel", "It's all coming back to me..."],
		["kevius", "Yeah, I remember everything..."],
		["kevius", "The night he first came..."],
		["kevius", "The imprisonment..."],
		["kevius", "The torture..."],
		["kevius", "The rebellion..."],
		["mabel", "That night Coach O’Connor and Anne-Hacket brought us to the gym... we survived..."],
		["mabel", "And he-"],
		["mabel", "[b]The Warden...[/b]"],
		["mabel", "[b]THE WARDEN[/b]!"],
		["mabel", "THE SICK BASTARD THAT DID ALL THIS-"],
		["kevius", "AHHHHHHH!"],
		["kevius", "WE KNEW HIM-"],
		["kevius", "WE TRUSTED HIM-"],
	])
	# "THE WARDEN- IT WA": cut off mid-word by the time stop, and the box stays up, frozen with the world
	var box = level._talk_box
	box.locked = true
	var npc: Dictionary = level.NPC_INFO["mabel"]
	box.say(npc["name"], npc["color"], "[b]THE WARDEN[/b]- IT WA", npc["pitch"], "mabel")
	while box.typing():
		await get_tree().process_frame

	# --- time stops (THE WORLD): a sphere of inverted colour bursts out from the right, where he is,
	# swallows the screen and shrinks away, leaving everything grey and still
	var amb: AudioStreamPlayer = level._amb
	_sfx(TIME_FREEZE, 0.0)
	_sfx(HEAVY_IMPACT, -4.0)
	var veil := ColorRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.position = Vector2(-4000.0, -4000.0)
	veil.size = Vector2(float(level.area["width"]) + 8000.0, 8000.0)
	veil.z_index = FROZEN_Z
	var sh := Shader.new()
	sh.code = FROZEN_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("center", Vector2(0.98, 0.6))
	veil.material = mat
	level.add_child(veil)
	# everything stops dead: the people, the ambience, the music
	var still: Array = [mabel, kev]
	for m: PartyMember in party:
		still.append(m.sprite)
	for s: AnimatedSprite2D in still:
		s.pause()
	# the companions stop too (Martin): Kirtinator's RC car and Sanjeev's spirit hang dead still, no bob,
	# no wheel bounce, no idle loop, until time starts again
	var companions: Array = [level.spirit, level.rc_car].filter(func(c) -> bool: return c != null and is_instance_valid(c))
	for c: Node in companions:
		c.process_mode = Node.PROCESS_MODE_DISABLED
	if amb != null:
		amb.stream_paused = true
	var music: AudioStreamPlayer = music_box[0]
	if music != null and is_instance_valid(music):
		music.queue_free()
	level.shake(0.4, 6.0)
	var burst := create_tween()
	burst.tween_method(func(v: float) -> void: mat.set_shader_parameter("radius", v), 0.0, 2.2, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	burst.tween_interval(0.35)
	burst.tween_method(func(v: float) -> void:
		mat.set_shader_parameter("radius", 2.2 * v)
		mat.set_shader_parameter("amt", 1.0 - v), 1.0, 0.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await burst.finished
	var pop := create_tween()
	pop.tween_method(func(v: float) -> void: mat.set_shader_parameter("flash", v), 0.3, 0.0, 0.5)
	await get_tree().create_timer(2.0).timeout

	# --- the Warden walks in from the right (Martin) and stops behind Mabel and Kevius
	var w: AnimatedSprite2D = level.make_actor("warden")
	w.z_index = WARDEN_Z
	w.position.x = cam.position.x + 700.0
	level._party.add_child(w)
	w.frame_changed.connect(func() -> void:
		if w.animation == &"walk" and w.frame in [3, 9]:
			_sfx(ARMOR_STEP, -7.0))
	await _actor_walk(w, kev.position.x + WARDEN_REACH, WARDEN_WALK)
	w.play(&"idle")
	await get_tree().create_timer(0.8).timeout
	w.flip_h = true   # (facing them, to the left)
	await get_tree().create_timer(1.0).timeout
	box.locked = false
	box.close()
	await level.say_lines([
		["???", "So this was the result of your last stance?"],
		["???", "..."],
		["???", "How pathetic."],
		["???", "I suppose their determination could spell trouble for me."],
		["???", "If nothing else, I'm cautious."],
		["???", "Cold."],
		["???", "Calculating."],
		["???", "I suppose, I just don't know when to stop."],
	])
	await get_tree().create_timer(0.6).timeout
	# he cuts Kevius' throat, then Mabel's: each one comes out of the freeze in colour, clutching at
	# the neck, bleeding, and goes down (time is stopped for everyone else)
	var bits: Array = []   # blood left on the floor
	await _warden_cut(w, kev, func() -> void: _bleed_out(kev, "kevius", 60.0, bits))
	await get_tree().create_timer(0.5).timeout
	await _actor_walk(w, mabel.position.x + WARDEN_REACH, WARDEN_WALK)
	w.flip_h = true
	await get_tree().create_timer(0.4).timeout
	await _warden_cut(w, mabel, func() -> void: _bleed_out(mabel, "mabel", -60.0, bits))
	# he stands over them while they bleed out, and lingers on the bodies
	while mabel.animation != &"dead" or kev.animation != &"dead":
		await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout
	# a slow look round (Martin: a real animation, not a flip): down at Mabel at his feet, round over
	# his shoulder at Kevius behind him, back to her, and straight again (warden_look.png frames:
	# 0 head down, 1 turning to us, 2 turned right round looking down, 3 head level)
	w.play(&"look")
	w.pause()
	for step: Array in [[0, 1.6], [1, 0.3], [2, 1.5], [1, 0.3], [0, 0.9], [3, 1.0]]:
		w.frame = step[0]
		await get_tree().create_timer(step[1]).timeout
	await level.say_lines([["???", "..."]])
	await get_tree().create_timer(0.5).timeout
	# he walks off the way he came
	await _actor_walk(w, cam.position.x + 720.0, WARDEN_WALK)
	w.queue_free()
	await get_tree().create_timer(1.0).timeout

	# --- time starts again: THE WORLD in reverse. The sphere swells back out over the grey, colour
	# comes back behind it, and it shrinks away to the right
	_sfx(TIME_RESUME, -3.0)
	_sfx(HEAVY_IMPACT, -8.0)
	var back := create_tween()
	back.tween_method(func(v: float) -> void: mat.set_shader_parameter("radius", v), 0.0, 2.2, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	back.tween_callback(func() -> void: mat.set_shader_parameter("amt", 0.0))
	back.tween_interval(0.3)
	back.tween_method(func(v: float) -> void: mat.set_shader_parameter("radius", v), 2.2, 0.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await back.finished
	var pop2 := create_tween()
	pop2.tween_method(func(v: float) -> void: mat.set_shader_parameter("flash", v), 0.3, 0.0, 0.4)
	await pop2.finished
	veil.queue_free()
	level.shake(0.25, 4.0)
	if amb != null:
		amb.stream_paused = false
		create_tween().tween_property(amb, "volume_db", level._amb_db, 1.5)
	for m: PartyMember in party:
		m.sprite.play()
	for c: Node in companions:
		if is_instance_valid(c):
			c.process_mode = Node.PROCESS_MODE_INHERIT
	for v in [mabel, kev]:
		v.z_index = 0

	# --- the party: Ben sees it first and runs to them
	await get_tree().create_timer(0.7).timeout
	if ben != null:
		_pop(ben, "!", 300.0)
		await get_tree().create_timer(0.7).timeout
		await _walk_to(ben, (mabel.position.x + kev.position.x) / 2.0 - 10.0, 330.0)
		ben.face(-1)
		if ben.sprite.sprite_frames.has_animation(&"crouch"):
			ben.scripted = true
			ben.sprite.play(&"crouch")   # down beside her, feeling for a pulse
		await get_tree().create_timer(1.0).timeout
	await level.say_lines([
		["sanjeev", "Wha- What the fuck just happened."],
		["joseph", "MABEL! KEVIUS!"],
	])
	if ben != null:
		ben.face(1)   # and Kevius
		await get_tree().create_timer(1.0).timeout
		ben.face(-1)
	await level.say_lines([
		["ben", "..."],
		["ben", "They're gone."],
	])
	if ben != null and ben.sprite.animation == &"crouch":
		ben.sprite.play_backwards(&"crouch")   # he stands
		await ben.sprite.animation_finished
		ben.sprite.play(&"idle")
		ben.face(-1)
		await get_tree().create_timer(0.4).timeout
	await level.say_lines([
		["joseph", "WHAT HAPPENED TO THEM."],
		["joseph", "WHO DID THIS?"],
		["joseph", "THEY WERE ALIVE ONE MOMENT AND THEN..."],
		["sanjeev", "I didn't know magic this powerful existed..."],
		["sanjeev", "This was time manipulation."],
		["ben", "It was [b]The Warden[/b]. He couldn't have us learning his identity..."],
		["ben", "If we hadn't pushed-"],
		["sanjeev", "No, Benjamin. You can't think that way."],
		["sanjeev", "They're gone."],
		["ben", "..."],
		["ben", "You're right Sanjeev."],
		["ben", "There's only one thing left for us to do."],
		["joseph", "What is that...?"],
		["ben", "We're going to-"],
	])
	if ben != null:
		ben.face(-1 if ben.position.x > 300.0 else 1)
	await level.say_lines([["ben", "[font_size=60][b]KILL THE WARDEN.[/b][/font_size]"]])
	# --- a crash outside: the whole room shakes
	_sfx(HEAVY_IMPACT, 0.0)
	_sfx(RUMBLE_SFX, -2.0)
	level.shake(1.6, 16.0)
	await get_tree().create_timer(0.5).timeout
	for m: PartyMember in party:
		_pop(m, "!", 300.0)
	await get_tree().create_timer(1.3).timeout
	await level.say_lines([
		["joseph", "What was that??"],
		["sanjeev", "The sound came from the courtyard-"],
	])
	for b in bits:
		if is_instance_valid(b):
			(b as Node).queue_free()
	RPG.set_flag("gym/warden")
	# everyone runs for the courtyard door, on the right of the gym
	var door_x := 1880.0
	focus.queue_free()
	level.cam_focus = null
	ben = _member("ben")
	var longest_run := 0.0
	var order: Array = [level.player] + level.followers
	for i in order.size():
		var m: PartyMember = order[i]
		var tx := door_x - 60.0 * i
		longest_run = maxf(longest_run, absf(tx - m.position.x) / 360.0)
		_walk_to(m, tx, 360.0)
	await get_tree().create_timer(longest_run + 0.1).timeout
	await _courtyard_crater()


## Throat cut, while time is stopped for everyone else: they come out of the freeze in colour
## (drawn over the grey veil) and the bleed-out plays (tools/build_bleed.py): a hand flies to the neck
## as the blood spurts, both hands clamped on it, staggering (a step to one side), down on the knees,
## and over onto the floor, the pool spreading out under them. Then their "dead" frame (the same pose,
## lying in the full pool) takes over. Arterial spurts, drips and splats on the floor all the way.
const BLEED_NECKS := {   # the neck in each bleed frame (frame pixels; build_bleed.py prints these)
	"mabel": [Vector2(47, 38), Vector2(45, 38), Vector2(41, 45), Vector2(38, 63), Vector2(24, 90)],
	"kevius": [Vector2(47, 38), Vector2(49, 39), Vector2(54, 45), Vector2(57, 57), Vector2(61, 91)],
}
const BLEED_POOL := {"mabel": Vector2(-2, 83), "kevius": Vector2(23, 83)}   # the pool's top-left in the frame
const BLOOD_POOL_TEX := preload("res://assets/enemies/blood_pool.png")
const BLOOD_COLS := [Color8(70, 4, 8), Color8(112, 8, 14), Color8(150, 16, 22), Color8(196, 40, 44)]


func _bleed_out(who: AnimatedSprite2D, id: String, drift: float, bits: Array) -> void:
	who.z_index = WARDEN_Z - 1
	who.flip_h = false
	who.play(&"bleed")
	who.pause()
	who.frame = 0
	var state := {"on": true, "frame": 0}
	_bleed_spurts(who, id, state, bits)
	_sfx(preload("res://assets/sfx/body_fall.wav"), -20.0)
	await get_tree().create_timer(1.1).timeout
	who.frame = 1
	state["frame"] = 1
	await get_tree().create_timer(1.3).timeout
	# a stagger to one side
	who.frame = 2
	state["frame"] = 2
	var st := create_tween()
	st.tween_property(who, "position:x", who.position.x + drift, 0.9).set_trans(Tween.TRANS_SINE)
	await st.finished
	await get_tree().create_timer(0.3).timeout
	who.frame = 3
	state["frame"] = 3
	_sfx(FALL_SFX, -12.0)
	level.shake(0.12, 2.0)
	# the pool starts spreading under them
	var pool := Sprite2D.new()
	pool.texture = BLOOD_POOL_TEX
	pool.hframes = 6
	pool.frame = 0
	pool.centered = false
	pool.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pool.scale = who.scale
	pool.position = who.position + (BLEED_POOL[id] + who.offset) * who.scale.x
	pool.z_index = who.z_index - 1
	level.add_child(pool)
	bits.append(pool)
	await get_tree().create_timer(1.2).timeout
	who.frame = 4
	state["frame"] = 4
	_sfx(BODY_FALL, -3.0)
	level.shake(0.2, 4.0)
	for f in range(1, 6):
		await get_tree().create_timer(0.45).timeout
		pool.frame = f
	state["on"] = false
	await get_tree().create_timer(0.3).timeout
	who.play(&"dead")
	pool.visible = false


## The neck in the world, for the bleed frame on now.
func _neck_at(who: AnimatedSprite2D, id: String, frame: int) -> Vector2:
	var n: Vector2 = BLEED_NECKS[id][frame]
	return who.position + (n + who.offset) * who.scale.x


## Blood from the neck: hard spurts with the heartbeat while standing, weaker as they go down, and
## drips running off; where a drop hits the floor it leaves a splat that stays.
func _bleed_spurts(who: AnimatedSprite2D, id: String, state: Dictionary, bits: Array) -> void:
	var beat := 0
	var px: float = who.scale.x
	while state["on"] and is_instance_valid(who):
		var f: int = state["frame"]
		var at := _neck_at(who, id, f)
		var strength: float = [1.0, 0.85, 0.7, 0.45, 0.25][f]
		var n := int(round((16 if beat == 0 else 9) * strength)) + 2
		for i in n:
			var side := -1.0 if (i % 2 == 0) else 1.0
			var v := Vector2(side * randf_range(30.0, 240.0) * strength, randf_range(-360.0, -90.0) * strength)
			if f >= 3:
				v.y = randf_range(-90.0, 20.0)
			_blood_drop(at, v, px * (2.0 if randf() < 0.3 else 1.0), who.position.y, bits)
		for i in 3:   # drips running down
			_blood_drop(at + Vector2(randf_range(-2.0, 2.0) * px, 0.0), Vector2(randf_range(-10.0, 10.0), randf_range(0.0, 40.0)), px, who.position.y, bits)
		beat += 1
		await get_tree().create_timer(0.42 if f < 3 else 0.6).timeout


func _blood_drop(at: Vector2, v: Vector2, size: float, floor_y: float, bits: Array) -> void:
	var p := ColorRect.new()
	p.size = Vector2(size, size)
	p.color = BLOOD_COLS[randi_range(1, 3)]
	p.position = at
	p.z_index = WARDEN_Z
	level.add_child(p)
	var land := floor_y - randf_range(0.0, 3.0) * 2.75
	var g := 1100.0
	# when it reaches the floor: solve at + v t + g t^2/2 = land
	var a := 0.5 * g
	var b := v.y
	var c := at.y - land
	var t := (-b + sqrt(maxf(0.0, b * b - 4.0 * a * c))) / (2.0 * a)
	t = maxf(0.08, t)
	var tw := p.create_tween()
	tw.tween_method(func(u: float) -> void:
		p.position = at + v * u + Vector2(0.0, g) * u * u * 0.5, 0.0, t, t)
	tw.tween_callback(func() -> void:
		# a splat on the floor, a few pixels wide
		p.color = BLOOD_COLS[randi_range(0, 2)]
		p.size = Vector2(size * float(randi_range(1, 3)), 2.75)
		p.position = Vector2(p.position.x, land)
		p.z_index = WARDEN_Z - 2)
	bits.append(p)


## MEMORY UNLOCK (Martin): Sanjeev raises his wand and the spell streams out of it into Mabel's and
## Kevius' heads. They drop to their knees and convulse while the magic flows through them, a flash,
## they collapse onto the floor, lie still a moment, and get back up, themselves again.
const SPELL_SFX := preload("res://assets/sfx/spirit_chosen.wav")   # the happy jingle: picking a spirit
## Sanjeev gathering a serious spell (Memory Unlock, tracing the mind lock): tools/sfx_recorded/build_spell_cast.py
const SPELL_CAST_SFX := preload("res://assets/sfx/spell_cast.wav")
const REVEAL_SFX := preload("res://assets/sfx/reveal.wav")
const RUMBLE_SFX := preload("res://assets/sfx/rumble.wav")
const FALL_SFX := preload("res://assets/sfx/body_fall.wav")
const SPELL_COLS := [Color(0.75, 0.55, 1.0), Color(0.45, 0.85, 1.0), Color(1.0, 0.9, 0.55), Color(1, 1, 1)]
## the wand's orb in Sanjeev's cast pose, from his feet (cast frame 3: x 87, y 32 of 96x100, x2.75)
const WAND_TIP := Vector2(107.0, -181.0)


func _memory_unlock(san: PartyMember, mabel: AnimatedSprite2D, kev: AnimatedSprite2D) -> void:
	var victims: Array = [mabel, kev]
	var tip := Vector2(mabel.position.x - 200.0, mabel.position.y - 180.0)
	if san != null:
		san.scripted = true
		if san.sprite.sprite_frames.has_animation(&"cast"):
			san.sprite.play(&"cast")
		tip = san.position + Vector2(WAND_TIP.x * san.facing, WAND_TIP.y)
	_sfx(SPELL_CAST_SFX, -2.0)
	await get_tree().create_timer(0.6).timeout
	# the orb swells
	var orb := _glow_dot(tip, 10.0, SPELL_COLS[0])
	var swell := create_tween()
	swell.tween_property(orb, "scale", Vector2.ONE * 3.0, 0.7).set_trans(Tween.TRANS_BACK)
	await swell.finished
	_sfx(REVEAL_SFX, -4.0)
	var rumble := _sfx(RUMBLE_SFX, -10.0)
	level.shake(0.4, 4.0)
	# the streams: motes arc from the wand into their heads the whole time they're down
	var flowing := {"on": true}
	for v: AnimatedSprite2D in victims:
		_spell_stream(tip, v, flowing)
	await get_tree().create_timer(0.7).timeout
	# they drop to their knees and convulse while it flows through them
	var states: Array = []
	for v: AnimatedSprite2D in victims:
		var st := {"on": true, "amp": 3.0}
		states.append(st)
		v.play(&"kneel" if v.sprite_frames.has_animation(&"kneel") else &"down")
		_convulse(v, st)
	await get_tree().create_timer(3.4).timeout
	for st: Dictionary in states:
		st["amp"] = 6.0
	level.shake(0.8, 6.0)
	await get_tree().create_timer(0.9).timeout
	# the burst: everything goes white, the streams stop, they collapse
	flowing["on"] = false
	for st: Dictionary in states:
		st["on"] = false
	_sfx(FALL_SFX, -6.0)
	var white := ColorRect.new()
	white.color = Color(1, 1, 1, 0.0)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer := CanvasLayer.new()
	layer.layer = 6
	layer.add_child(white)
	white.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	var wf := create_tween()
	wf.tween_property(white, "color:a", 0.85, 0.08)
	wf.tween_property(white, "color:a", 0.0, 0.9)
	wf.tween_callback(layer.queue_free)
	var fade_orb := create_tween()
	fade_orb.tween_property(orb, "modulate:a", 0.0, 0.4)
	fade_orb.tween_callback(orb.queue_free)
	if rumble != null and is_instance_valid(rumble):
		create_tween().tween_property(rumble, "volume_db", -60.0, 1.0)
	if san != null:
		san.sprite.play(&"idle")
		san.scripted = false
	for v: AnimatedSprite2D in victims:
		v.modulate = Color.WHITE
		if v.sprite_frames.has_animation(&"collapse"):
			v.play(&"collapse")
		else:
			v.play(&"down")
	level.shake(0.3, 5.0)
	await get_tree().create_timer(2.2).timeout
	# and they get back up, themselves again
	for v: AnimatedSprite2D in victims:
		if v.sprite_frames.has_animation(&"getup"):
			v.play(&"getup")
	await get_tree().create_timer(1.2).timeout
	for v: AnimatedSprite2D in victims:
		v.play(&"stand")
		v.flip_h = true
	await get_tree().create_timer(0.6).timeout


func _glow_dot(at: Vector2, r: float, col: Color) -> Node2D:
	var n := Node2D.new()
	n.position = at
	n.z_index = 60
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for k in 3:
		var p := Polygon2D.new()
		var rr := r * (1.0 - k * 0.3)
		var pts := PackedVector2Array()
		for i in 12:
			pts.append(Vector2(cos(TAU * i / 12.0), sin(TAU * i / 12.0)) * rr)
		p.polygon = pts
		p.color = col.lerp(Color.WHITE, k * 0.4)
		p.color.a = 0.35 + k * 0.25
		p.material = add
		n.add_child(p)
	level._party.add_child(n)
	return n


## Where someone's head is (their sprite's top fifth), in the party's space.
func _head_of(v: AnimatedSprite2D) -> Vector2:
	var tex := v.sprite_frames.get_frame_texture(v.animation, v.frame)
	var h := float(tex.get_height()) * v.scale.y if tex != null else 260.0
	return v.position + Vector2(0.0, -h * 0.62)


func _spell_stream(from: Vector2, to: AnimatedSprite2D, state: Dictionary) -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	while state["on"] and is_instance_valid(to):
		for k in 2:
			var m := ColorRect.new()
			var sz := float([4, 4, 8][randi() % 3])
			m.size = Vector2(sz, sz)
			m.color = SPELL_COLS[randi() % SPELL_COLS.size()]
			m.material = add
			m.z_index = 60
			m.position = from
			level._party.add_child(m)
			var end := _head_of(to) + Vector2(randf_range(-20, 20), randf_range(-20, 30))
			var lift := randf_range(25.0, 70.0)
			var t := randf_range(0.45, 0.7)
			var tw := m.create_tween()
			tw.tween_method(func(u: float) -> void:
				var p := from.lerp(end, u)
				p.y -= sin(u * PI) * lift
				m.position = p.snapped(Vector2(4, 4)), 0.0, 1.0, t)
			tw.tween_callback(m.queue_free)
		await get_tree().create_timer(0.05).timeout


## Shaking on the spot, with the magic pulsing through them (a violet glow).
func _convulse(v: AnimatedSprite2D, state: Dictionary) -> void:
	var home := v.position
	var t := 0.0
	while state["on"] and is_instance_valid(v):
		var a: float = state["amp"]
		v.position = home + Vector2(randf_range(-a, a), randf_range(-a * 0.4, a * 0.2)).round()
		t += 0.05
		var g := 0.5 + 0.5 * sin(t * 18.0)
		v.modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.5, 1.2, 2.0), g)
		await get_tree().create_timer(0.05).timeout
	if is_instance_valid(v):
		v.position = home
		v.modulate = Color.WHITE


## The talk before the Warden: lines, with staging calls (Callables) between them.
func _gym_scene(script: Array) -> void:
	var run: Array = []
	for item in script:
		if item is Callable:
			if not run.is_empty():
				await level.say_lines(run)
				run = []
			await (item as Callable).call()
		else:
			run.append(item)
	if not run.is_empty():
		await level.say_lines(run)


## A party member steps forward (toward Mabel and Kevius, to the right) and faces them.
func _step(m: PartyMember, dx: float) -> void:
	if m == null:
		return
	await _walk_to(m, m.position.x + dx, 110.0)
	m.face(1)


func _turn(m: PartyMember, dir: int) -> void:
	if m != null:
		m.face(dir)


## Mabel or Kevius walks to x and stands facing the party (on the left).
func _gym_step(who: AnimatedSprite2D, x: float, speed: float) -> void:
	if absf(x - who.position.x) > 4.0:
		who.flip_h = x < who.position.x
		who.play(&"walk")
		var tw := create_tween()
		tw.tween_property(who, "position:x", x, absf(x - who.position.x) / speed)
		await tw.finished
	who.play(&"stand")
	who.flip_h = true


## "Brave Journey" by sterlingray (CC0, opengameart.org/content/brave-journey): fades in under
## Sanjeev's speech.
const RALLY_MUSIC := preload("res://assets/audio/brave_journey.ogg")
const RALLY_MUSIC_DB := -10.0
func _rally_start(san: PartyMember, box: Array) -> void:
	box[0] = _rally_music()
	await _step(san, 30.0)
	_turn(san, -1)


func _rally_music() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = RALLY_MUSIC
	p.volume_db = -40.0
	add_child(p)
	p.play()
	create_tween().tween_property(p, "volume_db", RALLY_MUSIC_DB, 3.0)
	var amb: AudioStreamPlayer = level._amb
	if amb != null:
		create_tween().tween_property(amb, "volume_db", level._amb_db - 14.0, 2.0)
	return p


## One slash: the wind-up, the swing (the blade whistles), and on the lunge across the throat on_hit
## starts their bleed-out.
func _warden_cut(w: AnimatedSprite2D, who: AnimatedSprite2D, on_hit: Callable) -> void:
	w.play(&"slash")
	var hit := [false]
	var on_frame := func() -> void:
		if w.animation != &"slash":
			return
		if w.frame == 5:
			_sfx(SWORD_SLASH, -2.0)
		elif w.frame == 6 and not hit[0]:
			hit[0] = true
			level.shake(0.15, 3.0)
			on_hit.call()
	w.frame_changed.connect(on_frame)
	await w.animation_finished
	w.frame_changed.disconnect(on_frame)
	w.play(&"idle")


# ------------------------------------------------------------------ the end of Chapter 1

const CRATER_TEX := preload("res://assets/gssm/crater.png")
const CROW_FRAMES := preload("res://assets/mary/crow_frames.tres")
const TITLE_LOGO := preload("res://assets/intro/title_logo.png")
const CRATER_X := 992.0   # where they woke up at the start of the chapter (the level's start)
const REGROUP_X := CRATER_X - 300.0   # the regroup after the card: the gap between Martin and the three
const CRATER_STOMACH := 6.0   # from the crater's middle to his stomach as he lies there (screen px)


## Out in the courtyard (Martin, 2026-12-26): a giant cloud of dust where they woke up. It clears: a
## crater, Martin lying in it on his back, the crow standing on his stomach. He gets up slowly, holding his
## head, looks round (dazed, serious), and stops facing them. "Guys?" Cut to black (no title card: Martin,
## 2026-12-28), the chapter's save goes out to Documents (Game.export_chapter_save), then the regroup.
func _courtyard_crater() -> void:
	var stage := {}
	level.pre_fade_in = func() -> void: stage.merge(_crater_stage())
	await level.go_to("courtyard", "gym_door")
	_hold(true)
	var party: Array = [level.player] + level.followers
	var focus := Node2D.new()
	focus.position.x = level._camera.position.x
	level.add_child(focus)
	level.cam_focus = focus
	create_tween().tween_property(focus, "position:x", CRATER_X - 200.0, 3.2).set_trans(Tween.TRANS_SINE)
	# they walk out to the middle and stop short of the dust
	var marks := [CRATER_X - 330.0, CRATER_X - 405.0, CRATER_X - 480.0, CRATER_X - 555.0]
	var longest := 0.0
	for i in party.size():
		var m: PartyMember = party[i]
		longest = maxf(longest, absf(marks[i] - m.position.x) / 230.0)
		_walk_to(m, marks[i], 230.0)
	await get_tree().create_timer(longest + 0.3).timeout
	for m: PartyMember in party:
		m.face(1)
	await get_tree().create_timer(0.8).timeout
	await level.say_lines([["joseph", "There's something in there..."]])
	# the dust clears: no more rolls up off the ground, and what's there blows apart and thins out
	stage["churn"]["on"] = false
	var dust: Array = stage["dust"]
	var clear_t := 3.2
	for d: Sprite2D in dust:
		var away := Vector2(signf(d.position.x - CRATER_X) * randf_range(120.0, 320.0), randf_range(-160.0, -40.0))
		var tw := d.create_tween().set_parallel()
		tw.tween_property(d, "position", d.position + away, clear_t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_property(d, "modulate:a", 0.0, clear_t * randf_range(0.6, 1.0)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(d, "scale", d.scale * 1.4, clear_t)
	await get_tree().create_timer(clear_t + 0.4).timeout
	for d in dust:
		(d as Node).queue_free()
	var martin: PartyMember = stage["martin"]
	var crow: AnimatedSprite2D = stage["crow"]
	await get_tree().create_timer(1.2).timeout
	for m: PartyMember in party:
		_pop(m, "!", 300.0)
	await get_tree().create_timer(0.9).timeout
	await level.say_lines([["joseph", "Holy fuck-"]])
	await get_tree().create_timer(0.8).timeout
	# he stirs: the crow hops off and flutters down onto the crater's rim
	crow.play(&"takeoff")
	var hop := create_tween()
	hop.tween_property(crow, "position", crow.position + Vector2(150.0, -110.0), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	hop.tween_callback(func() -> void: crow.play(&"fly"))
	hop.tween_property(crow, "position", Vector2(CRATER_X + 215.0, level.GROUND_Y - 44.0 * crow.scale.y - 40.0), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	hop.tween_callback(func() -> void:
		crow.flip_h = true
		crow.play(&"land"))
	await hop.finished
	await crow.animation_finished
	crow.play(&"perch")
	await get_tree().create_timer(0.6).timeout
	# he comes round slowly (Martin: serious, not a goofy moment): sits up holding his head, up onto
	# one knee, stands turned towards them; a dazed look round, and he stops facing them
	_sfx(FALL_SFX, -22.0)
	martin.sprite.frame = 1   # sat up, a hand to his head
	await get_tree().create_timer(1.8).timeout
	martin.sprite.frame = 2   # up on one knee
	create_tween().tween_property(martin, "position:y", level.GROUND_Y, 0.8)
	await get_tree().create_timer(1.6).timeout
	martin.sprite.frame = 3   # on his feet, hand still at his head
	await get_tree().create_timer(1.2).timeout
	await level.say_lines([["martin", "Ugh... my head..."]])
	martin.sprite.play(&"dazed")   # hand on his head, looking round
	martin.sprite.pause()
	for step: Array in [[1, 1.4], [0, 0.6], [2, 1.3]]:
		martin.sprite.frame = step[0]
		await get_tree().create_timer(step[1]).timeout
	martin.sprite.play(&"crater")
	martin.sprite.pause()
	martin.sprite.frame = 3   # and stops, turned towards them
	martin.face(-1)
	await get_tree().create_timer(1.6).timeout
	await level.say_lines([
		["martin", "..."],
		["martin", "Guys?"],
	])
	# cut to black (Martin, 2026-12-28: no title card here, just black, then it fades back in)
	await _cut_to_black()
	if Game.has_method("export_chapter_save"):
		Game.export_chapter_save(1)
	await _regroup(martin, party, focus)
	RPG.set_flag("courtyard/regroup")
	# The screen is black now (_walk_to_camera, its layer in get_meta("regroup_black")): the GOODWILL
	# arrival picks up from here (level.start_goodwill). Until that's in, it goes back to the main menu
	# (the story never hands the level back, so it stays busy and everyone stays held until then).
	if level.has_method("start_goodwill"):
		await level.start_goodwill()
	else:
		await get_tree().create_timer(1.2).timeout
		Game.change_scene(Game.MAIN_MENU, 1.2)


## After "Guys?" (Martin, 2026-12-28): a cut to black, then it fades back in on the courtyard.
## Martin has walked over and stands close to the other three, facing them across the gap, and they
## catch him up. (Every mention of the Warden in dialogue is in [b]bold[/b].)
func _regroup(martin: PartyMember, party: Array, focus: Node2D) -> void:
	var layer: CanvasLayer = get_meta("chapter_title")
	level._map.visible = false   # no little map over the cutscene
	# cut to black: the card goes, only the black stays
	for c in layer.get_children():
		if not c is ColorRect:
			c.queue_free()
	await get_tree().create_timer(1.8).timeout
	# set the scene under the black: the three where they stood, Martin out of the crater and up close
	var marks := [REGROUP_X - 110.0, REGROUP_X - 185.0, REGROUP_X - 260.0]
	for i in party.size():
		var m: PartyMember = party[i]
		m.position.x = marks[mini(i, marks.size() - 1)]
		m.sprite.play(&"idle")
		m.face(1)
	martin.position = Vector2(REGROUP_X + 200.0, level.GROUND_Y)
	martin.sprite.play(&"idle")
	martin.face(-1)
	focus.position.x = REGROUP_X - 40.0
	level._camera.position.x = focus.position.x
	level._camera.reset_smoothing()
	await get_tree().create_timer(0.3).timeout
	# and fade back in
	var back := create_tween()
	back.tween_property(layer.get_child(0), "color:a", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	await back.finished
	layer.queue_free()
	var amb: AudioStreamPlayer = level._amb
	if amb != null:
		amb.stream_paused = false
	await get_tree().create_timer(1.0).timeout
	await level.say_lines([
		["martin", "So, let me get this straight..."],
		["martin", "We're in a different timeline."],
		["martin", "With this, like, psycho rapist who killed everyone."],
		["martin", "Then Mabel and Kevius got slimed when they were gonna reveal his identity."],
		["martin", "But we did gather that it was someone they knew and trusted..."],
		["ben", "That pretty much sums it up."],
		["martin", "So, we're trapped in a game of Among Us?"],
		["ben", "..."],
		["ben", "Well when you put it that way it sounds stupid."],
		["joseph", "Maybe it's also like Jumanji."],
		["joseph", "Like, we can't leave until we beat the game."],
		["sanjeev", "Yeah especially that one part in the movie where the two highschoolers got their throats slit?"],
		["joseph", "I don't think that was in Jumanji..."],
		["sanjeev", "YEAH THAT'S MY POINT, RETARD."],
		["sanjeev", "THIS ISN'T FUCKING JUMANJI"],
		["joseph", "..."],
		["joseph", "I mean it's KINDA like Jumanji..."],
		["martin", "This could be fucking Rapemanji and I wouldn't give a shit, Joseph."],
		["martin", "We need to find a way to get back to our world as soon as possible."],
		["martin", "I have shit waiting for me."],
		["joseph", "Like what?"],
		["martin", "..."],
		["martin", "I don't know, my doctorate program? I guess-"],
		["ben", "If Joseph's Jumanji theory is correct..."],
		["sanjeev", "We're not treating this like an actual theory, are we?"],
		["sanjeev", "IT'S FUCKING JUMANJI."],
		["ben", "If his theory is correct, then we can go home if we defeat the [b]Warden[/b]."],
		["joseph", "Ok, then, let's go kick his ass."],
		["ben", "Ok, well. We don't really know who he is."],
		["ben", "Or where he is."],
		["martin", "I think this has Isaac written all over it to be honest."],
		["sanjeev", "..."],
		["martin", "I mean I'm just saying. It's someone Mabel and Kevius knew and trusted. He's obviously an asshole."],
		["martin", "Because, well. The killing... and stuff..."],
		["ben", "Umm yeah I don't... really know about that."],
		["sanjeev", "Oh, ok. So Joseph's Jumanji theory? GENIUS."],
		["sanjeev", "But this, this is just too much for you Benjamin. Yeah. Alright."],
		["joseph", "DUDE STOP BEING AN ASSHOLE JUMANJI IS A GOOD MOVIE!"],
		["sanjeev", "OK??? SO WAS RATATOUILLE!"],
		["sanjeev", "BUT I'M NOT COMPARING OUR CURRENT SITUATION TO IT!"],
		["joseph", "..."],
		["joseph", "So you think Isaac is being controlled by a rat?"],
		["sanjeev", "NO I DON'T BELIEVE EITHER OF THOSE RETARDED ASS THEORIES!!!"],
		["joseph", "AHA!"],
		["joseph", "SO YOU ADMIT IT'S A THEORY!"],
		["martin", "ALRIGHT ALRIGHT ALRIGHT."],
		["martin", "EVERYONE JUST STOP."],
		["sanjeev", "..."],
		["sanjeev", "You're right, I'm sorry."],
		["martin", "Ok, good."],
		["martin", "Now, did you get a look at the [b]Warden[/b]? Was he a fat ass with facial hair that looks like pubes?"],
		["sanjeev", "[font_size=64]THE [b]WARDEN[/b] ISN'T ISAAC!!![/font_size]"],
	])
	await _mind_lock_cast(party + [martin])
	await level.say_lines([
		["ben", "What was that."],
		["sanjeev", "..."],
		["sanjeev", "It was a spell..."],
		["sanjeev", "Same MANA signature as the time manipulation spell inside...."],
		["ben", "You mean... the [b]Warden[/b] cast that?"],
		["sanjeev", "Yes."],
		["sanjeev", "And it was massive."],
		["sanjeev", "It feels vaguely like the Memory Lock spell Coach O' Connor had on Mabel and Kevius..."],
		["sanjeev", "But... stronger."],
		["ben", "What memories was he trying to lock?"],
		["sanjeev", "I don't know, but it didn't affect us..."],
		["joseph", "Then why would he cast it?"],
		["ben", "..."],
		["ben", "There must be others..."],
		["martin", "Sanjeev, can you trace the spell?"],
		["sanjeev", "Let me give it a try."],
	])
	var san := _member("sanjeev")
	var san_home := san.position.x if san != null else 0.0
	await _trace_attempt(san)
	await level.say_lines([
		["sanjeev", "I'm not quite strong enough to figure out where it's coming from..."],
		["sanjeev", "But..."],
		["sanjeev", "I am picking up on something..."],
		["sanjeev", "The spell was cast over a wide area, but there's small residuals from where it actually took effect."],
		["ben", "Other people!"],
		["sanjeev", "Yes."],
		["martin", "YES! THE DUKE WIZARD DOES IT AGAIN!"],
		["ben", "Where are they???"],
		["sanjeev", "I'm only powerful enough to pin the residual closest to us right now..."],
	])
	await _trace_pin(san, san_home)
	await level.say_lines([
		["sanjeev", "They're at Goodwill."],
		["martin", "Oh. Ok."],
		["martin", "That's easy enough."],
	])
	# he walks over and joins them, at the front of the line (Martin, 2026-12-28)
	await _walk_to(martin, REGROUP_X - 30.0, 120.0)
	martin.face(-1)
	await get_tree().create_timer(0.3).timeout
	await level.say_lines([
		["martin", "Umm... ok let's start walking?"],
		["joseph", "Sounds like a plan."],
	])
	await _walk_to_camera(party + [martin])


## Sanjeev tries to trace the mind lock (Martin, 2026-12-28): he raises his staff (the cast pose) and
## the orb lights up in the Warden's colours, pulling a thin stream of motes off to the right, where the
## ring came from. It strains (three pulses, each one fainter, the staff shaking), sputters and goes out.
func _trace_attempt(san: PartyMember) -> void:
	if san == null:
		return
	san.scripted = true
	# he steps out into the gap between them and Martin, facing the way the ring came from
	var home := san.position.x
	await _walk_to(san, REGROUP_X + 10.0, 110.0)
	san.face(1)
	await get_tree().create_timer(0.4).timeout
	if san.sprite.sprite_frames.has_animation(&"cast"):
		san.sprite.play(&"cast")
	_sfx(SPELL_CAST_SFX, -6.0)
	await get_tree().create_timer(0.6).timeout
	var tip := san.position + Vector2(WAND_TIP.x * san.facing, WAND_TIP.y)
	var col := Color(0.7, 0.8, 1.25)   # the Warden's signature (RING_SHADER's tint)
	var orb := _glow_dot(tip, 9.0, col)
	orb.scale = Vector2.ONE * 0.2
	var grow := create_tween()
	grow.tween_property(orb, "scale", Vector2.ONE * 2.2, 0.6).set_trans(Tween.TRANS_BACK)
	await grow.finished
	var hum := _sfx(TIME_FREEZE, -16.0)
	hum.pitch_scale = 0.7
	# he reaches for it: motes pulled off the orb towards the right, a little shorter each time
	for k in 3:
		var reach := 520.0 - k * 150.0
		for i in 9:
			var mote := _glow_dot(tip, 3.0, col)
			var to := tip + Vector2(reach * randf_range(0.75, 1.0), randf_range(-70.0, 40.0))
			var tw := mote.create_tween().set_parallel()
			tw.tween_property(mote, "position", to, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(mote, "modulate:a", 0.0, 0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
			tw.chain().tween_callback(mote.queue_free)
			# the staff shakes with the strain
			san.sprite.offset.x = randf_range(-1.5, 1.5)
			await get_tree().create_timer(0.09).timeout
		var pulse := create_tween()
		pulse.tween_property(orb, "scale", Vector2.ONE * (2.8 - k * 0.6), 0.15)
		pulse.tween_property(orb, "scale", Vector2.ONE * (1.8 - k * 0.5), 0.35)
		await get_tree().create_timer(0.5).timeout
	san.sprite.offset.x = 0.0
	# it sputters and goes out
	for i in 4:
		orb.modulate.a = 0.25 if i % 2 == 0 else 0.8
		await get_tree().create_timer(0.08).timeout
	var out := create_tween().set_parallel()
	out.tween_property(orb, "scale", Vector2.ONE * 0.1, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	out.tween_property(orb, "modulate:a", 0.0, 0.35)
	await out.finished
	orb.queue_free()
	if is_instance_valid(hum):
		hum.stop()
	await get_tree().create_timer(0.5).timeout
	san.sprite.play(&"idle")
	await get_tree().create_timer(0.6).timeout


## The payoff (Martin, 2026-12-28): Sanjeev, still out in the gap, goes all in to pin the nearest
## residual. Everything dims but his orb; light pours into it from all round, the ground trembles, and it
## bursts: a white flash, a gold shockwave and a beam that shoots off to the right, the way the spell
## came, with the one pinned spot riding it off the screen. Then it all settles back to normal and he
## walks back to his place.
func _trace_pin(san: PartyMember, home: float) -> void:
	if san == null:
		return
	san.scripted = true
	san.face(1)
	if san.sprite.sprite_frames.has_animation(&"cast"):
		san.sprite.play(&"cast")
	await get_tree().create_timer(0.5).timeout
	var tip := san.position + Vector2(WAND_TIP.x * san.facing, WAND_TIP.y)
	# the world dims round him; only the orb (z 60) stays bright
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.0)
	dim.position = Vector2(-4000.0, -4000.0)
	dim.size = Vector2(float(level.area["width"]) + 8000.0, 8000.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.z_index = 55
	level._party.add_child(dim)
	create_tween().tween_property(dim, "color:a", 0.62, 1.0)
	_sfx(SPELL_CAST_SFX, -2.0)
	var orb := _glow_dot(tip, 10.0, SPELL_COLS[2])
	orb.scale = Vector2.ONE * 0.2
	var grow := create_tween()
	grow.tween_property(orb, "scale", Vector2.ONE * 3.0, 0.8).set_trans(Tween.TRANS_BACK)
	await grow.finished
	# light pours in from all round, the orb swelling with it, the ground trembling harder
	var hum := _sfx(TIME_FREEZE, -10.0)
	hum.pitch_scale = 1.3
	var rumble := _sfx(RUMBLE_SFX, -8.0)
	level.shake(2.6, 3.0)
	create_tween().tween_property(orb, "scale", Vector2.ONE * 5.5, 2.6).set_trans(Tween.TRANS_SINE)
	for i in 34:
		var a := randf() * TAU
		var from := tip + Vector2(cos(a), sin(a)) * randf_range(240.0, 420.0)
		var mote := _glow_dot(from, 4.0, SPELL_COLS[i % 3])
		var tw := mote.create_tween()
		tw.tween_property(mote, "position", tip, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(mote.queue_free)
		san.sprite.offset.x = randf_range(-2.0, 2.0)
		await get_tree().create_timer(0.075).timeout
	san.sprite.offset.x = 0.0
	await get_tree().create_timer(0.3).timeout
	# BURST: white flash, a gold shockwave, and the beam off to the right
	_sfx(HEAVY_IMPACT, 0.0)
	_sfx(REVEAL_SFX, -2.0)
	level.shake(0.6, 12.0)
	var flash_layer := CanvasLayer.new()
	flash_layer.layer = 100
	add_child(flash_layer)
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.85)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_layer.add_child(flash)
	var fl := create_tween()
	fl.tween_property(flash, "color:a", 0.0, 0.5)
	fl.tween_callback(flash_layer.queue_free)
	var wave := Line2D.new()
	var pts := PackedVector2Array()
	for i in 41:
		pts.append(Vector2(cos(TAU * i / 40.0), sin(TAU * i / 40.0)) * 20.0)
	wave.points = pts
	wave.width = 6.0
	wave.default_color = Color(1.0, 0.9, 0.55, 0.9)
	wave.position = tip
	wave.z_index = 61
	level._party.add_child(wave)
	var ww := wave.create_tween().set_parallel()
	ww.tween_property(wave, "scale", Vector2.ONE * 40.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ww.tween_property(wave, "width", 0.5, 1.1)
	ww.tween_property(wave, "modulate:a", 0.0, 1.1)
	ww.chain().tween_callback(wave.queue_free)
	var beam := Line2D.new()
	beam.points = PackedVector2Array([Vector2.ZERO, Vector2(2400.0, -60.0)])
	beam.width = 26.0
	beam.default_color = Color(0.75, 0.9, 1.0, 0.95)
	beam.position = tip
	beam.z_index = 61
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam.material = add
	level._party.add_child(beam)
	var core := beam.duplicate() as Line2D
	core.width = 8.0
	core.default_color = Color(1, 1, 1, 1)
	level._party.add_child(core)
	# the pinned spot rides the beam off to the right
	var pin := _glow_dot(tip, 9.0, SPELL_COLS[2])
	pin.scale = Vector2.ONE * 2.0
	var zip := pin.create_tween()
	zip.tween_property(pin, "position", tip + Vector2(1400.0, -35.0), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	zip.tween_callback(pin.queue_free)
	var orb_out := create_tween().set_parallel()
	orb_out.tween_property(orb, "scale", Vector2.ONE * 1.2, 0.4)
	await get_tree().create_timer(1.0).timeout
	var bf := create_tween().set_parallel()
	bf.tween_property(beam, "width", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	bf.tween_property(core, "width", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	await bf.finished
	beam.queue_free()
	core.queue_free()
	# and it all settles back to normal
	var settle := create_tween().set_parallel()
	settle.tween_property(orb, "scale", Vector2.ONE * 0.1, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	settle.tween_property(orb, "modulate:a", 0.0, 0.5)
	settle.tween_property(dim, "color:a", 0.0, 1.2)
	if is_instance_valid(hum):
		settle.tween_property(hum, "volume_db", -60.0, 1.0)
	if is_instance_valid(rumble):
		settle.tween_property(rumble, "volume_db", -60.0, 1.0)
	await settle.finished
	orb.queue_free()
	dim.queue_free()
	if is_instance_valid(hum):
		hum.stop()
	san.sprite.play(&"idle")
	await get_tree().create_timer(0.8).timeout
	await _walk_to(san, home, 110.0)
	san.face(1)
	await get_tree().create_timer(0.4).timeout


## "Then just have everyone walk towards the screen and then fade out" (Martin, 2026-12-28): they set
## off together, all facing right, walking towards the camera and off to the right some (growing and
## coming down the screen as they get closer), and it fades to black. The Goodwill arrival picks up from
## that black.
func _walk_to_camera(people: Array) -> void:
	var mid := 0.0
	for m: PartyMember in people:
		mid += m.position.x / people.size()
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(black)
	var t := 3.6
	for m: PartyMember in people:
		m.scripted = true
		m.face(1)
		m.sprite.play(&"walk")
		var tw := m.create_tween().set_parallel()
		tw.tween_property(m, "scale", Vector2.ONE * 1.9, t)
		tw.tween_property(m, "position", Vector2(mid + (m.position.x - mid) * 1.6 + 320.0, m.position.y + 110.0), t)
	create_tween().tween_property(black, "color:a", 1.0, 1.6).set_delay(t - 1.6)
	var amb: AudioStreamPlayer = level._amb
	if amb != null:
		create_tween().tween_property(amb, "volume_db", -60.0, t)
	await get_tree().create_timer(t + 0.8).timeout
	set_meta("regroup_black", layer)


## The mind lock (Martin, 2026-12-28; docs/STORY.md): straight after the talk, a hard cut to the campus
## from above. Far off, at his base (off the bottom of the shot), the Warden casts it: a flash
## on the horizon, then a ring of his magic (the same turned-inside-out colours as his time stop: the
## same MANA signature) rolls out across the whole campus, the ground rumbling as it goes. Cut back to
## the courtyard as it reaches them: it sweeps up the screen through the four of them, the screen shaking.
## Then it's gone, and quiet.
const OVERHEAD_REGROUP := preload("res://assets/gssm/intro/overhead_regroup.png")
const WHOOSH_SFX := preload("res://assets/sfx/whoosh.wav")
const RING_SHADER := """shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 center = vec2(0.5);
uniform float radius = 0.0;
uniform float width = 0.1;
uniform float glow = 0.0;
void fragment() {
	vec2 d = (SCREEN_UV - center) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float r = length(d);
	float x = (r - radius) / width;   // 0 at the ring's front edge, -1 at its back edge
	// the air ripples just ahead of it and in its wake
	float wob = sin(x * 14.0 - TIME * 24.0) * 0.006 * exp(-abs(x + 0.5) * 1.2) * step(0.001, radius);
	vec2 uv = SCREEN_UV + normalize(d + vec2(1e-5)) * wob;
	vec3 c = texture(screen_tex, uv).rgb;
	if (x > -1.0 && x < 0.0) {
		c = vec3(1.0) - c;
		c = mix(c, c * vec3(0.7, 0.8, 1.25), 0.5);
	}
	float rim = (smoothstep(0.16, 0.0, abs(x)) + 0.6 * smoothstep(0.16, 0.0, abs(x + 1.0))) * step(0.001, radius);
	float flare = glow * exp(-r * 1.6);
	COLOR = vec4(c + rim * vec3(0.85, 0.9, 1.0) + flare * vec3(0.8, 0.85, 1.0), 1.0);
}"""


func _ring_rect(parent: Node, center: Vector2, width: float) -> ShaderMaterial:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = RING_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("center", center)
	mat.set_shader_parameter("width", width)
	mat.set_shader_parameter("radius", 0.0)
	mat.set_shader_parameter("glow", 0.0)   # set before tweening: an unset uniform can't be tweened
	rect.material = mat
	parent.add_child(rect)
	return mat


func _mind_lock_cast(people: Array) -> void:
	var amb: AudioStreamPlayer = level._amb
	await get_tree().create_timer(0.9).timeout
	# hard cut: the campus from above, all of it, still and quiet
	var layer := CanvasLayer.new()
	layer.layer = 110
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	var bg := Sprite2D.new()
	bg.texture = OVERHEAD_REGROUP
	bg.centered = false
	bg.scale = Vector2(4.0, 4.0)   # 256 x 150, x4 = the whole screen
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.add_child(bg)
	if amb != null:
		amb.volume_db = level._amb_db - 10.0
	# the base is far off in front, past the bottom of the shot (Martin, 2026-12-28: it comes from the
	# bottom, not the back)
	var mat := _ring_rect(layer, Vector2(0.5, 1.55), 0.16)
	await get_tree().create_timer(1.4).timeout
	# he casts it: a low swell and a flare on the horizon
	var hum := _sfx(TIME_FREEZE, -6.0)
	hum.pitch_scale = 0.55
	var flare := create_tween()
	flare.tween_property(mat, "shader_parameter/glow", 2.4, 0.9).set_trans(Tween.TRANS_SINE)
	flare.tween_property(mat, "shader_parameter/glow", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.8).timeout
	_sfx(HEAVY_IMPACT, -6.0)
	_sfx(RUMBLE_SFX, 0.0)
	# the ring rolls out across the campus, the ground shaking harder as it comes over the school
	var roll := create_tween()
	roll.tween_property(mat, "shader_parameter/radius", 2.4, 4.2).from(0.25)
	var t := 0.0
	while t < 4.2:
		var k := 3.0 + 9.0 * sin(clampf(t / 4.2, 0.0, 1.0) * PI)
		layer.offset = Vector2(randf_range(-k, k), randf_range(-k, k) * 0.6)
		await get_tree().process_frame
		t += get_process_delta_time()
	layer.offset = Vector2.ZERO
	# cut back to the courtyard as it reaches them: it comes up from the front (the bottom of the screen)
	layer.queue_free()
	var near := CanvasLayer.new()
	near.layer = 110
	add_child(near)
	# far off below: its front edge comes in at the bottom of the screen (radius 2.15) and its back edge
	# leaves past the top (3.55), the curve so wide it's nearly a straight line
	var mat2 := _ring_rect(near, Vector2(0.5, 3.2), 0.3)
	mat2.set_shader_parameter("radius", 2.15)
	_sfx(WHOOSH_SFX, 0.0)
	_sfx(RUMBLE_SFX, -2.0)
	var sweep := create_tween()
	sweep.tween_property(mat2, "shader_parameter/radius", 3.55, 1.6)
	level.shake(2.4, 14.0)
	await get_tree().create_timer(0.45).timeout
	for m: PartyMember in people:
		_pop(m, "!", 300.0)
	if sweep.is_valid() and sweep.is_running():   # it may already be over after a slow frame
		await sweep.finished
	near.queue_free()
	if amb != null:
		create_tween().tween_property(amb, "volume_db", level._amb_db, 2.5)
	await get_tree().create_timer(2.6).timeout


## The end of Chapter 1: a hard cut to black that holds (no title card). The ambience stops; the
## layer is left in get_meta("chapter_title") for _regroup to fade back in from.
func _cut_to_black() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(black)
	var amb: AudioStreamPlayer = level._amb
	if amb != null:
		amb.stream_paused = true
	await get_tree().create_timer(1.5).timeout
	set_meta("chapter_title", layer)


## A blinking PRESS ANY KEY at the bottom of the title card; returns on the next key, button or click.
func _press_any_key(layer: CanvasLayer) -> void:
	var vp := get_viewport().get_visible_rect().size
	var lbl := Label.new()
	lbl.text = "PRESS ANY KEY"
	lbl.add_theme_font_override("font", load("res://assets/fonts/PressStart2P-Regular.ttf"))
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(0.7, 0.68, 0.64))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.size = Vector2(vp.x, 30.0)
	lbl.position = Vector2(0.0, vp.y - 70.0)
	layer.add_child(lbl)
	var blink := lbl.create_tween().set_loops()
	blink.tween_property(lbl, "modulate:a", 0.15, 0.8).set_trans(Tween.TRANS_SINE)
	blink.tween_property(lbl, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	while Input.is_anything_pressed():   # let go of whatever was held through the ending first
		await get_tree().process_frame
	while not Input.is_anything_pressed():
		await get_tree().process_frame
	blink.kill()


## Builds the courtyard while the screen is still black: the crater, Martin face down in it with the
## crow on his back, and the dust cloud over all of it.
func _crater_stage() -> Dictionary:
	var out := {}
	var crater := Sprite2D.new()
	crater.texture = CRATER_TEX
	crater.centered = false
	crater.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	crater.scale = Vector2(4.0, 4.0)
	crater.position = Vector2(CRATER_X - 75.0 * 4.0, level.GROUND_Y - 26.0 * 4.0)   # build_crater.py: centre x 75, floor row 26
	level.add_child(crater)
	level.move_child(crater, level._party.get_index())   # on the ground, under everyone
	var m := PartyMember.new()
	m.id = "martin"
	m.name = "MartinCrater"
	m.scripted = true
	m.controllable = false
	m.position = Vector2(CRATER_X, level.GROUND_Y + 8.0)   # down in the pit
	level._party.add_child(m)
	m.sprite.play(&"crater")   # tools/build_martin_crater.py: 0 on his back, out cold
	m.sprite.pause()
	m.sprite.frame = 0
	m.face(-1)   # head towards the party
	out["martin"] = m
	# the crow, standing on his stomach
	var crow := AnimatedSprite2D.new()
	crow.sprite_frames = CROW_FRAMES
	crow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	crow.scale = Vector2(0.45, 0.45)
	crow.position = m.position + Vector2(CRATER_STOMACH, -40.0)
	crow.flip_h = false
	crow.z_index = 2
	level.add_child(crow)
	crow.play(&"perch")
	out["crow"] = crow
	# the dust: a towering cloud of soft puffs, darker and denser low down, billowing
	var puff := _dust_puff_tex()
	var dust: Array = []
	for i in 56:
		var d := Sprite2D.new()
		d.texture = puff
		var low := randf()   # 0 at the top of the cloud, 1 on the ground
		var sc := randf_range(2.6, 4.6) * (0.75 + 0.5 * low)
		d.scale = Vector2(sc, sc * randf_range(0.8, 1.0))
		var spread := 300.0 * (0.55 + 0.45 * low)
		d.position = Vector2(CRATER_X + randf_range(-spread, spread), level.GROUND_Y - 20.0 - (1.0 - low) * 330.0)
		var shade := lerpf(0.95, 0.68, low) * randf_range(0.92, 1.05)
		d.modulate = Color(0.66 * shade, 0.6 * shade, 0.52 * shade, 1.0)
		d.z_index = 5
		level.add_child(d)
		# the mass heaves: each puff swells, turns and drifts about its place
		d.rotation = randf() * TAU
		var bob := d.create_tween().set_loops()
		var dp := Vector2(randf_range(-40.0, 40.0), randf_range(-36.0, 10.0))
		var bt := randf_range(1.2, 2.2)
		bob.tween_property(d, "position", d.position + dp, bt).set_trans(Tween.TRANS_SINE)
		bob.parallel().tween_property(d, "scale", d.scale * randf_range(1.12, 1.3), bt).set_trans(Tween.TRANS_SINE)
		bob.parallel().tween_property(d, "rotation", d.rotation + randf_range(-0.6, 0.6), bt)
		bob.tween_property(d, "position", d.position, bt).set_trans(Tween.TRANS_SINE)
		bob.parallel().tween_property(d, "scale", d.scale, bt).set_trans(Tween.TRANS_SINE)
		bob.parallel().tween_property(d, "rotation", d.rotation, bt)
		dust.append(d)
	out["dust"] = dust
	out["churn"] = {"on": true}
	_dust_churn(out["churn"], puff)
	return out


## The cloud keeps rolling: new puffs boil up off the crater floor, swell and turn as they climb and
## spread, and thin out at the top, until on["on"] goes false.
func _dust_churn(on: Dictionary, puff: Texture2D) -> void:
	while on["on"]:
		var d := Sprite2D.new()
		d.texture = puff
		var sc := randf_range(1.4, 2.4)
		d.scale = Vector2(sc, sc)
		d.rotation = randf() * TAU
		d.position = Vector2(CRATER_X + randf_range(-210.0, 210.0), level.GROUND_Y - randf_range(10.0, 60.0))
		var shade := randf_range(0.7, 0.92)
		d.modulate = Color(0.66 * shade, 0.6 * shade, 0.52 * shade, 0.0)
		d.z_index = 6
		level.add_child(d)
		var life := randf_range(3.2, 5.0)
		var rise := Vector2(signf(d.position.x - CRATER_X) * randf_range(30.0, 140.0), -randf_range(160.0, 330.0))
		var tw := d.create_tween().set_parallel()
		tw.tween_property(d, "position", d.position + rise, life).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(d, "scale", d.scale * randf_range(1.8, 2.6), life)
		tw.tween_property(d, "rotation", d.rotation + randf_range(-1.2, 1.2), life)
		tw.tween_property(d, "modulate:a", 0.85, life * 0.25)
		tw.tween_property(d, "modulate:a", 0.0, life * 0.5).set_delay(life * 0.5)
		tw.chain().tween_callback(d.queue_free)
		await get_tree().create_timer(0.07).timeout


## A soft round dust puff (64 px, solid in the middle, fading out at the edge).
func _dust_puff_tex() -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.95))
	g.add_point(0.75, Color(1, 1, 1, 0.5))
	tex.gradient = g
	return tex


## The end of a chapter: a hard cut to black, MARTIN QUEST4EVER slams in with a boom, and under it
## CHAPTER n fades in, slowly.
func _chapter_title(n: int) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(black)
	var amb: AudioStreamPlayer = level._amb
	if amb != null:
		amb.stream_paused = true
	var vp := get_viewport().get_visible_rect().size
	await get_tree().create_timer(2.2).timeout
	var logo := TextureRect.new()
	var at := AtlasTexture.new()
	at.atlas = TITLE_LOGO
	at.region = Rect2(30, 36, 352, 228)   # the logo, out of its 1024 x 600 title layer
	logo.texture = at
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	logo.stretch_mode = TextureRect.STRETCH_SCALE
	var lsz := Vector2(352, 228) * 1.6
	logo.size = lsz
	logo.pivot_offset = lsz / 2.0
	logo.position = Vector2((vp.x - lsz.x) / 2.0, vp.y * 0.38 - lsz.y / 2.0)
	logo.scale = Vector2(2.2, 2.2)
	logo.modulate.a = 0.0
	layer.add_child(logo)
	_sfx(HEAVY_IMPACT, 0.0)
	var slam := create_tween().set_parallel()
	slam.tween_property(logo, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	slam.tween_property(logo, "modulate:a", 1.0, 0.12)
	await slam.finished
	var shake := create_tween()
	for i in 6:
		shake.tween_property(logo, "position:x", logo.position.x + (8.0 if i % 2 == 0 else -8.0) * (1.0 - i / 6.0), 0.04)
	shake.tween_property(logo, "position:x", logo.position.x, 0.04)
	await get_tree().create_timer(2.0).timeout
	var ch := Label.new()
	ch.text = "CHAPTER %d" % n
	ch.add_theme_font_override("font", load("res://assets/fonts/PressStart2P-Regular.ttf"))
	ch.add_theme_font_size_override("font_size", 34)
	ch.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ch.size = Vector2(vp.x, 50.0)
	ch.position = Vector2(0.0, vp.y * 0.38 + lsz.y / 2.0 + 30.0)
	ch.modulate.a = 0.0
	layer.add_child(ch)
	var fade := create_tween()
	fade.tween_property(ch, "modulate:a", 1.0, 3.5).set_trans(Tween.TRANS_SINE)
	await fade.finished
	await get_tree().create_timer(3.0).timeout
	set_meta("chapter_title", layer)
