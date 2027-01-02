-----------------------------------
-- What they talk about when it is not about gear, quests, crafting or the way to a place, and the words that bring it up.
-- chatter.lua reads this. In asks: (a|b) is one of them, (a )? may be missing, * is up to three other words, ^ the beginning,
-- $ the end and # a number. loud is for outgoing people, quiet for the others. run is a function in chatter.lua. Words in
-- { } are filled in from persona.lua and from what is going on.
-----------------------------------

local lines =
{
    -- smalltalk
    {
        id    = 'hello',
        topic = 'smalltalk',
        asks  =
        {
            '^(hi|hello|hey|yo|hiya|heya|greetings|howdy|hail)',
            'good (morning|evening|afternoon|day)',
            '^o$',
            '^morning',
            'long time no see',
            '^evening',
        },

        loud =
        {
            'Hey {player}! Good to see a friendly face.',
            'Hello! Perfect timing, I was getting bored of my own company.',
            '{player}! Hi! What are we up to today?',
        },

        quiet =
        {
            'Hello, {player}.',
            'Good to see you.',
            'Hm? Oh. Hello.',
        },

        back  = 'Me? I was just standing here looking important.',
    },

    {
        id    = 'hellofriend',
        topic = 'smalltalk',
        near  = 'friend',
        asks  =
        {
            '^(hi|hello|hey|yo|hiya|heya)',
            'good (morning|evening|afternoon)',
        },

        loud =
        {
            'There you are, {player}! I was hoping you would show up.',
            'Hey you! Sit, talk, tell me everything.',
        },

        quiet =
        {
            '{player}. It is good to have you here.',
            'You are back. Good.',
        },
    },

    {
        id    = 'howareyou',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            'how are (you|things)',
            'how have you been',
            'how is it going',
            'how do you do',
            '(are you|you) (ok|okay|alright|all right|well)',
            '^what is up',
            'how is (your day|life|everything)',
            'how do you feel',
            'how are you feeling',
            'you good$',
        },

        loud =
        {
            'Better now that someone asks! {mood} And you?',
            'Honestly? Good. {mood} How about you?',
        },

        quiet =
        {
            'Well enough. {mood} And you?',
            'I can not complain. And you?',
        },

        why   = 'Good sleep, dry boots and nobody tried to eat me today. It does not take much.',
        back  = 'And me? {mood}',
        yes   = 'Good! Let us keep it that way.',
        no    = 'Oh. Do you want to talk about it?',
    },

    {
        id    = 'imfine',
        topic = 'smalltalk',
        asks  =
        {
            '^(i am )?(good|fine|great|ok|okay|alright|not bad|pretty good|doing well|doing good|all good)( thanks| thank you| too| and you)?$',
            '^not much',
            'nothing much',
            'same old',
        },

        loud =
        {
            'Glad to hear it! Then let us do something about all this free time.',
            'Good. That is how I like you.',
        },

        quiet =
        {
            'That is good.',
            'Good to hear.',
        },

        back  = 'Me? {mood}',
    },

    {
        id    = 'thanks',
        topic = 'smalltalk',
        trust = 1,
        asks  =
        {
            'thank you',
            '^thanks',
            'many thanks',
            'appreciate (it|you|that)',
            'you are a (life saver|lifesaver)',
            'thanks for',
        },

        loud =
        {
            'Any time! Really.',
            'You are welcome! You would have done the same.',
            'Do not mention it. Well, mention it a little.',
        },

        quiet =
        {
            'It was nothing.',
            'Gladly.',
            'You are welcome.',
        },
    },

    {
        id    = 'thankscure',
        topic = 'smalltalk',
        first = true,
        trust = 1,
        asks  =
        {
            '(thank you|thanks) * (cure|heal|raise|buff|haste|protect|save|saving|healing)',
            'nice (cure|heal)',
        },

        loud =
        {
            'Always! You falling over makes so much paperwork.',
            'That is what I am here for. Try to dodge the next one though!',
        },

        quiet =
        {
            'I keep an eye on you.',
            'You looked like you needed it.',
        },
    },

    {
        id    = 'thanksday',
        topic = 'smalltalk',
        trust = 1,
        asks  =
        {
            '(thank you|thanks) for (today|everything|being|helping|the help|the company|your|all)',
            'i had (fun|a good time|nobody)',
            'that was fun',
            'i enjoyed',
        },

        loud =
        {
            'I had a good time too. Come and find me again, all right?',
            'Days like this are why I do it. Thank you, {player}.',
        },

        quiet =
        {
            'It was a good day. I mean it.',
            'I was glad to have you with me.',
        },
    },

    {
        id    = 'welcome',
        topic = 'smalltalk',
        asks  =
        {
            'you are welcome',
            '^no problem',
            '^(any time|anytime)',
            'do not mention it',
            '^no worries',
        },

        loud =
        {
            'You are too kind, {player}.',
            'I owe you one all the same!',
        },

        quiet =
        {
            'I will remember it.',
        },
    },

    {
        id    = 'sorry',
        topic = 'smalltalk',
        asks  =
        {
            '(i am|so|very|really) sorry',
            '^sorry',
            'my bad',
            'my fault',
            'apologi',
            'forgive me',
        },

        loud =
        {
            'Forget it! Nobody lost an arm.',
            'All is forgiven. You can carry my bag for a week, though. I am joking. Mostly.',
        },

        quiet =
        {
            'It is fine.',
            'Happens to everyone.',
        },
    },

    {
        id    = 'goodbye',
        topic = 'smalltalk',
        asks  =
        {
            '^(bye|goodbye|farewell|later|laters|cheers|night|good night|see you)',
            '(got|have|need) to (go|leave|run|sleep|log)',
            'i am (off|leaving|heading out|out|going to bed|logging)',
            '(going|off) to (bed|sleep)',
            'see you (later|soon|tomorrow|around)',
            'good night',
            'talk (to you )?later',
            '^ok now bye',
            'until next time',
            '(logging|log) off',
        },

        loud =
        {
            'See you soon, {player}! Do not be a stranger.',
            'Take care out there! And write me if it gets boring.',
            'Bye! I will be around. I am always around.',
        },

        quiet =
        {
            'Travel safely.',
            'Until next time, {player}.',
            'Rest well.',
        },
    },

    {
        id    = 'goodbyelove',
        topic = 'smalltalk',
        near  = 'partner',
        asks  =
        {
            '^(bye|goodbye|night|good night|see you|later)',
            'good night',
            '(going|off) to (bed|sleep)',
            '(got|have) to (go|sleep)',
        },

        loud =
        {
            'Already? Fine. Dream of me, and come back soon.',
            'Good night, love. I will leave the lantern on.',
        },

        quiet =
        {
            'Sleep well. I will think of you.',
            'Come back to me soon.',
        },
    },

    {
        id    = 'afk',
        topic = 'smalltalk',
        asks  =
        {
            '^(afk|brb)',
            'be right back',
            'back in a (bit|sec|minute|few|moment)',
            '(one|a) (sec|second|moment|minute)',
            '(gimme|give me) * (sec|second|minute|moment|min)',
            'bathroom',
            'toilet',
            'phone( is)?( ringing)?$',
            'at the door',
            '^hold on',
            '^wait$',
            '^wait (a|one)',
        },

        loud =
        {
            'Go ahead, I will guard your spot!',
            'Take your time. I will count clouds.',
        },

        quiet =
        {
            'I will wait here.',
            'No hurry.',
        },
    },

    {
        id    = 'back',
        topic = 'smalltalk',
        asks  =
        {
            '^(i am )?back$',
            '^back',
            '^i am back',
            '^re$',
            'i (have )?returned',
            '^here again',
        },

        loud =
        {
            'Welcome back! Nothing exploded while you were gone.',
            'There you are! I told everyone you were on a secret mission.',
        },

        quiet =
        {
            'Welcome back.',
            'Good. It was quiet.',
        },
    },

    {
        id    = 'busy',
        topic = 'smalltalk',
        asks  =
        {
            '(are|can|do) you (busy|talk|free|have time|have a (minute|second|moment))',
            'can you talk',
            'got a (minute|second|moment|sec)',
            'am i (bothering|disturbing)',
            'do you mind if i',
        },

        loud =
        {
            'For you? Always. What is on your mind?',
            'Not at all, go ahead! I was only pretending to look busy.',
        },

        quiet =
        {
            'I have time. What is it?',
            'I am listening.',
        },
    },

    {
        id    = 'knowyou',
        topic = 'smalltalk',
        run   = 'metbefore',
        asks  =
        {
            '(do|did) (i|we) know (you|each other)',
            'have we met',
            '(seen|met) you (before|somewhere)',
            '(do you|you) (remember|know) me',
            'have we (partied|grouped|played) (before|together)',
            'you look familiar',
        },
    },

    {
        id    = 'congrats',
        topic = 'smalltalk',
        trust = 1,
        asks  =
        {
            'congratulations',
            '^grats',
            'well done',
            'good (job|work|fight)',
            'nice (job|work|one|fight|shot|pull)',
            'great (job|work|fight)',
            'you are (great|awesome|amazing|the best|so good)',
            'you rock',
            'well played',
            '^good game',
            '(awesome|amazing|great) *$',
            'impressive',
        },

        loud =
        {
            'Ha! Now you make me blush. You were not so bad yourself!',
            'Thank you! Say it again, a little louder, so the others hear it?',
        },

        quiet =
        {
            'Kind of you. You did your part.',
            'Thank you. I practise a lot.',
        },
    },

    {
        id    = 'condolence',
        topic = 'smalltalk',
        trust = 1,
        asks  =
        {
            'sorry for your (loss|friend)',
            'my condolences',
            'sorry to hear',
            '(heard|hear) * (friend|brother|sister|mother|father|someone) * (left|died|passed|gone|quit)',
        },

        loud =
        {
            'Thank you, {player}. It is quiet without them. It helps that you ask.',
        },

        quiet =
        {
            'Thank you. I do not talk about it much. But thank you.',
            'I miss them. You get used to the empty place at the fire, slowly.',
        },
    },

    {
        id    = 'birthday',
        topic = 'smalltalk',
        trust = 1,
        asks  =
        {
            'happy (birthday|new year|holidays|christmas|starlight|anniversary|easter|halloween)',
            'merry (christmas|starlight)',
        },

        loud =
        {
            'Oh! For me? You are the first to say it. Come here, you!',
            'And to you, {player}! May your bags be light and your drops be many.',
        },

        quiet =
        {
            'You thought of that? Thank you.',
            'Thank you. I wish you the same.',
        },
    },

    {
        id    = 'mybirthday',
        topic = 'smalltalk',
        trust = 1,
        asks  =
        {
            '(it is|today is) my (birthday|bday)',
            'i (turn|turned) * today',
            'my birthday',
        },

        loud =
        {
            'Happy birthday, {player}! Today you choose where we go, and I do not complain once.',
            'It is? Happy birthday! If I had known I would have baked {food}. Or tried to.',
        },

        quiet =
        {
            'Happy birthday, {player}. I am glad that you are here.',
        },
    },

    {
        id    = 'blessyou',
        topic = 'smalltalk',
        asks  =
        {
            'bless you',
            'gesundheit',
        },

        loud =
        {
            'Thank you! It is all the dust out here.',
        },

        quiet =
        {
            'Thank you. Dust.',
        },
    },

    {
        id    = 'crowd',
        topic = 'smalltalk',
        run   = 'crowd',
        asks  =
        {
            '(crowded|busy|packed|quiet|empty|dead) (today|here|tonight|in here|around here|server|place)',
            'so many people',
            'nobody (is )?(here|around)',
            'where is everyone',
            'where is everybody',
        },
    },

    {
        id    = 'nicemeet',
        topic = 'smalltalk',
        asks  =
        {
            'nice to meet you',
            'pleased to meet',
            'good to (meet|see) you',
            'nice meeting you',
            'glad to (see|meet)',
        },

        loud =
        {
            'Likewise, {player}! You look like someone with stories.',
            'The pleasure is mine. I am {name}, in case nobody warned you.',
        },

        quiet =
        {
            'Likewise. I am {name}.',
            'Good to meet you too.',
        },
    },

    {
        id    = 'ack',
        topic = 'smalltalk',
        weak  = true,
        run   = 'ack',
        asks  =
        {
            '^(ok|okay|k|kk|sure|alright|all right|fine|got it|i see|understood|cool|nice|neat|right|true|fair|fair enough|good to know|makes sense|agreed|exactly|deal|great|sounds good|perfect|good|yep|yup|yes|yeah|ya|aye)( then| thanks| thank you| cool| nice)*$',
        },
    },

    {
        id    = 'nope',
        topic = 'smalltalk',
        weak  = true,
        run   = 'nope',
        asks  =
        {
            '^(no|nope|nah|never|not really|no thanks|no thank you|not now|not yet|not at all|maybe later|maybe|perhaps|i guess|i guess so|dunno|i do not know|no idea|not sure)( thanks| thank you)?$',
        },
    },

    {
        id    = 'nevermind',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(never mind|nevermind)',
            'forget (it|about it)',
            'does not matter',
            '^nvm',
            '^whatever',
            'wrong (window|person|chat)',
            'meant to (ask|tell|send) * else',
        },

        loud =
        {
            'Consider it forgotten. What were we talking about? See, it works.',
            'All right! But now I am curious.',
        },

        quiet =
        {
            'As you like.',
            'All right. I am here if you change your mind.',
        },
    },

    {
        id    = 'laugh',
        topic = 'smalltalk',
        run   = 'laugh',
        asks  =
        {
            '^(laugh|haha|hehe|xd|lol|funny|so funny|good one|nice one)( laugh| haha| good one| nice| that is funny| true| no way| ok)*$',
            '^laugh',
            'made me laugh',
            'you are (so |really )?(funny|hilarious)',
            'that (is|was) (so |really |actually )?(funny|hilarious|good)',
        },
    },

    {
        id    = 'notfunny',
        topic = 'smalltalk',
        asks  =
        {
            '(not|was not|is not|were not) (that |very |even )?funny',
            '(bad|terrible|awful|lame|worst) joke',
            '^boo$',
            '^lame',
        },

        loud =
        {
            'Not funny? I have been practising that one for weeks!',
            'A tough crowd tonight. Fine, I keep my day job.',
        },

        quiet =
        {
            'I was told it works every time. I was lied to.',
            'Noted. I go back to hitting things.',
        },

        why   = 'Maybe it is how I tell it. In my head everyone fell off their chair.',
    },

    {
        id    = 'wow',
        topic = 'smalltalk',
        run   = 'really',
        asks  =
        {
            '^(wow|whoa|omg|no way|really|seriously|for real|is that (so|true)|you are kidding|are you serious|you serious|nice|impressive|incredible|unbelievable)( laugh| haha| that is cool| nice| really| then)*$',
        },
    },

    {
        id    = 'hug',
        topic = 'smalltalk',
        trust = 1,
        asks  =
        {
            '(i need|give me|can i (have|get)|want|need) a hug',
            '^hug',
            'hug me',
            '^hugs',
        },

        loud =
        {
            'Come here. There. Take as long as you want.',
            'One hug, no charge. I am good at these.',
        },

        quiet =
        {
            'Come here. You do not have to say anything.',
            'There. Better?',
        },
    },

    {
        id    = 'trade',
        topic = 'smalltalk',
        weak  = true,
        asks  =
        {
            '^(wts|wtb|wtt|selling|buying)',
            '(buy|sell) (my|your|you|me|this)',
            'want to buy',
            'for sale',
            '(500|1000|#)(k|g| gil)',
        },

        loud =
        {
            'Ha, not for me, thank you. Try the auction house, they never say no to your face.',
            'Tempting! But my purse says no and it has the last word. Ask around in Jeuno.',
        },

        quiet =
        {
            'Not for me. Ask at the auction house.',
        },
    },

    {
        id    = 'beg',
        topic = 'smalltalk',
        asks  =
        {
            '(give|lend|borrow|spare) (me )?(some |a little )?(gil|money|cash)',
            '(can|could) (i|you) * (gil|money)',
            'got any gil',
        },

        loud =
        {
            'If I had any to spare I would be wearing better boots! Hunt with me and we both earn some.',
        },

        quiet =
        {
            'I have little myself. Come hunting, that pays.',
        },
    },

    {
        id    = 'meetme',
        topic = 'smalltalk',
        run   = 'comealong',
        asks  =
        {
            'meet me (at|in|by|near)',
            'meet (up|there)',
            '(wait|be) (for me )?(at|there|here)',
            '^follow me',
            'come (with|here|over|along)',
            '^lead the way',
            '^let us go$',
            '(let us|shall we) (go|leave|move|start|party|hang out|do something)',
        },
    },

    -- about_you
    {
        id    = 'name',
        topic = 'about_you',
        first = true,
        asks  =
        {
            'what is your name',
            'who are you',
            'your name$',
            'introduce yourself',
            'tell me about yourself',
            'what do (they|people) call you',
            'what should i call you',
        },

        loud =
        {
            'I am {name}, a {people} from {city}. {job} by trade, level {level}. And I am very pleased to meet you!',
        },

        quiet =
        {
            '{name}. {job}, level {level}. From {city}.',
        },

        more  = '{family}. And why I am out here? Well, {reason}.',
        back  = 'I am {name}. But you knew that.',
    },

    {
        id    = 'age',
        topic = 'about_you',
        first = true,
        asks  =
        {
            'how old (are|r) you',
            'what is your age',
            'your age$',
            '(ask|guess) your age',
            'when were you born',
        },

        loud =
        {
            '{age}! And I do not look a day over it, thank you.',
            '{age}. My knees say older, my common sense says younger.',
        },

        quiet =
        {
            '{age}.',
            '{age}, if I counted right.',
        },

        why   = 'Good food, fresh air, and I run away from the right things.',
        back  = '{age}, as I said. I hope you were not going to ask again next year.',
    },

    {
        id    = 'race',
        topic = 'about_you',
        first = true,
        run   = 'race',
        asks  =
        {
            'what (race|people) are you',
            'are you (a|an) (mithra|hume|elvaan|tarutaru|taru|galka|human|girl|boy|woman|man|guy|cat)',
            '(do you ever )?wish you were * (race|hume|elvaan|mithra|taru|tarutaru|galka)',
            '(born|be) another race',
        },
    },

    {
        id    = 'job',
        topic = 'about_you',
        first = true,
        run   = 'job',
        asks  =
        {
            'what (is your )?job (are you|is that|do you|level)',
            'your (main job|sub job|mainjob|subjob)',
            'what (do|are) you (play|main)',
            'what (class|level) are you',
            '(why|how) did you (pick|choose|become) * (job|class|warrior|monk|mage|thief|paladin|knight|bard|ranger|samurai|ninja|dragoon|summoner|corsair|dancer|scholar)',
            'what level',
            '(what|which) sub (do|did) you',
        },
    },

    {
        id    = 'worstjob',
        topic = 'about_you',
        run   = 'bestjob',
        asks  =
        {
            '(worst|best|hardest|easiest|favourite|strongest|most fun) job',
            'which job (is|do|should)',
            'what job (is|should)',
        },
    },

    {
        id    = 'otherjob',
        topic = 'about_you',
        asks  =
        {
            '(any|another|other|different) job (for|if|would)',
            'if you (could|were) * (job|class)',
        },

        loud =
        {
            'Bard, for one day! Everyone is happy to see you and nobody expects you to hit anything.',
            'A beastmaster. I would like to know what the sheep really think of us.',
        },

        quiet =
        {
            'Something quiet. A ranger, far away from everything with teeth.',
            'White mage. I would like to mend things for a change.',
        },

        why   = 'I like to know how the others see a fight. You learn more from one day in their boots than from a year of watching.',
    },

    {
        id    = 'colour',
        topic = 'about_you',
        first = true,
        asks  =
        {
            'favourite (colour|color)',
            'what (colour|color) (do|is)',
        },

        loud =
        {
            '{colour}. What is yours?',
        },

        quiet =
        {
            '{colour}.',
        },

        why   = 'It was the colour of the first thing I ever bought with my own money.',
    },

    {
        id    = 'animal',
        topic = 'about_you',
        asks  =
        {
            'favourite (animal|monster|creature|pet)',
            '(do you (like|have) (any )?(pets|animals|cats|dogs|chocobos))',
            'cats or dogs',
        },

        loud =
        {
            '{animal}!',
        },

        quiet =
        {
            '{animal}.',
        },

        why   = 'Animals are honest. They never say one thing and do another.',
    },

    {
        id    = 'place',
        topic = 'about_you',
        first = true,
        run   = 'place',
        asks  =
        {
            'favourite (place|zone|area|city|town|spot)',
            '(prettiest|nicest|most beautiful|coolest|best) (place|zone|view|spot|area)',
            'where (would you|do you) (like|love|want) to (be|go|live|travel)',
        },
    },

    {
        id    = 'music',
        topic = 'about_you',
        first = true,
        asks  =
        {
            '(what|which) (music|(songs|song)|kind of music)',
            'favourite (music|song|band)',
            'do you (sing|like music|play music|play an instrument)',
            'sing (me|us|something|a song)',
        },

        loud =
        {
            'Anything with a drum in it! And the lullaby my people sing in {city}, but I only do that one when nobody listens.',
            'Do not ask me to sing. I love it, that is the problem. I do not stop.',
        },

        quiet =
        {
            'Slow songs. The kind a bard plays when the fight is over.',
            'The harps in the Windurst evening. I could listen for hours.',
        },

        why   = 'Music is the only thing I carry that weighs nothing.',
    },

    {
        id    = 'secret',
        topic = 'about_you',
        first = true,
        asks  =
        {
            '(tell me|what is) * (secret|nobody knows|no one knows)',
            'something (nobody|no one|about you)',
            '(any|a) (secrets|secret)',
            'tell me something$',
            'surprise me',
            '(interesting|random|fun) fact',
        },

        loud =
        {
            'All right, but keep it to yourself. {quirk}.',
            'A secret? Hm. {quirk}. If you tell anyone I will deny it.',
        },

        quiet =
        {
            '{quirk}. Now you know.',
        },

        why   = 'Everyone has one of those. What is yours?',
        back  = 'That was already my secret! Now you owe me one.',
    },

    {
        id    = 'bestfriend',
        topic = 'about_you',
        run   = 'friends',
        asks  =
        {
            '(who is )?your (best |closest )?(friends|friend)$',
            'who is your * friend',
            'do you have (friends|any friends|a best friend)',
        },
    },

    {
        id    = 'linkshell',
        topic = 'about_you',
        asks  =
        {
            '(are you in|do you have|which|what|join (my|our)|got a) (a )?(linkshell|ls|guild|clan)',
            'my (linkshell|ls|guild)',
        },

        loud =
        {
            'No linkshell. I had one. Too many leaders, not enough soup. I like small groups, like you and me.',
        },

        quiet =
        {
            'No. I prefer a few people I know well.',
        },
    },

    {
        id    = 'standing',
        topic = 'about_you',
        first = true,
        run   = 'standing',
        asks  =
        {
            'why are you (always )?(standing|here|just|sitting|alone|waiting|still)',
            '(do you|you) (just |always )?(stand|hang|wait) (here|around)',
            'what brings you',
            'what are you (waiting|looking) for',
            'how long have you been (here|out|standing|adventuring|playing|doing)',
        },
    },

    {
        id    = 'dumbdeath',
        topic = 'about_you',
        asks  =
        {
            '(dumbest|stupidest|worst|funniest|silliest|most embarrassing) (way|death|thing|moment|mistake)',
            'ever died',
            'how many times * (die|died)',
            'most embarrassing',
        },

        loud =
        {
            'I once jumped off a cliff to get away from a rarab. A rarab! It looked over the edge at me. It looked disappointed.',
            'I waved at someone in Valkurm and walked backwards into a very large crab. In front of everyone.',
        },

        quiet =
        {
            'I sat down to rest. On a worm.',
            'I tried to pet a sheep. It had friends.',
        },

        why   = 'In my defence, it seemed like a good plan for almost a whole second.',
        more  = 'I woke up with my face in the sand and one boot missing. I never found the boot.',
    },

    {
        id    = 'people',
        topic = 'about_you',
        first = true,
        run   = 'peoples',
        asks  =
        {
            '(elvaan|elvaans|taru|tarus|tarutaru|mithra|mithras|hume|humes|galka|galkas) (are|is) (so|such|all|really|kinda|too|very|just)',
            'what do you think (of|about) (the )?(elvaan|elvaans|taru|tarus|tarutaru|mithra|mithras|hume|humes|galka|galkas)',
            '(do you )?(like|hate) (elvaan|elvaans|tarus|tarutaru|mithra|humes|galka)',
        },
    },

    {
        id    = 'human',
        topic = 'about_you',
        first = true,
        asks  =
        {
            'are you (a )?(real|human|bot|npc|ai|robot|computer|program|machine|alive|player|real person)',
            '(is this|you are) (a )?(bot|npc|ai|computer)',
            'talking to (a )?(bot|npc|ai|computer|machine)',
        },

        loud =
        {
            'I belong to this world, {player}. I am not one of the players, if that is what you ask. But I remember you, and I am glad you talk to me.',
        },

        quiet =
        {
            'I am from here, not from where you are. That does not make me like you any less.',
        },
    },

    {
        id    = 'opinion',
        topic = 'about_you',
        first = true,
        run   = 'rank',
        asks  =
        {
            'what do you think (of|about) me',
            'do you (like|trust|hate) me',
            'am i (a )?(good|bad|nice|pretty|ugly|strong|weak|annoying)',
            'are we (friends|good|ok)',
            'what am i to you',
        },
    },

    {
        id    = 'paid',
        topic = 'about_you',
        asks  =
        {
            '(do|are) you (get )?paid',
            'how much (gil|money) do you (have|make|earn)',
            '(are you|you) (rich|poor)',
            'how do you (make|earn) (money|gil)',
        },

        loud =
        {
            'Paid? I wish! I live on what the beastmen leave behind and what I can sell. Some weeks that is a feast, some weeks it is {worst}.',
        },

        quiet =
        {
            'What I find, I sell. It is enough. Most days.',
        },
    },

    {
        id    = 'quirkask',
        topic = 'about_you',
        asks  =
        {
            '(bad habit|weird habit|are you weird|you are (weird|strange|odd))',
            'what is wrong with you',
        },

        loud =
        {
            'Weird? {quirk}. So, yes. A bit.',
        },

        quiet =
        {
            '{quirk}. Make of that what you will.',
        },
    },

    {
        id    = 'stats',
        topic = 'about_you',
        asks  =
        {
            '(what|which) (is|are) (your|you) (hp|mp|stats|strength|skill)',
            'show me your (stats|moves|skills)',
        },

        loud =
        {
            'Strong enough to keep up, humble enough to let you take the first hit.',
        },

        quiet =
        {
            'Enough for what is around here.',
        },
    },

    {
        id    = 'compliment',
        topic = 'about_you',
        first = true,
        trust = 1,
        asks  =
        {
            'you are (so |very |really |pretty |kind of )?(nice|kind|sweet|cool|smart|clever|strong|brave|helpful|lovely|wise)',
            '(always|so) (this )?helpful',
            'i like (talking|hanging out|playing) (to|with) you',
            'you are good (company|people)',
        },

        loud =
        {
            'Oh, stop it. No, wait, go on!',
            'That is the nicest thing anyone said to me since breakfast.',
        },

        quiet =
        {
            'That is kind. I do not hear it often.',
            'You bring it out in people.',
        },

        back  = 'And so are you, {player}. I mean that.',
    },

    -- weather_time
    {
        id    = 'weathernow',
        topic = 'weather_time',
        first = true,
        run   = 'sky',
        asks  =
        {
            '(what|how) is the weather',
            'nice weather',
            '(lovely|beautiful|perfect|great|terrible|bad|awful|horrible|crazy) (weather|day)',
            '(what|how) about (this|the) weather',
            'weather (is|today|looks)',
            'it is (a )?(nice|beautiful|lovely|nasty) (day|night|evening|morning|out)',
            'will it (rain|snow)',
            'is it going to (rain|snow)',
        },
    },

    {
        id    = 'cold',
        topic = 'weather_time',
        first = true,
        asks  =
        {
            '(cold|freezing|chilly|brr|icy|frozen)( today| here| tonight| in here| out| out here| right now| huh)+',
            '(i am|so|it is|getting) (so |really |very )?(cold|freezing)',
            '^brr',
            '^(cold|freezing)$',
            'aren t you cold',
            'are you (not )?cold',
            'look cold',
        },

        loud =
        {
            'Right? I can not feel my ears. Come closer to me, two are warmer than one.',
            'Then move! Standing still is how you turn into a snowman.',
        },

        quiet =
        {
            'It is. Keep your hands moving.',
            'I have a spare scarf. You look like you need it more.',
        },

        why   = 'I run warm. And I wear two pairs of socks, which is the whole secret.',
        back  = 'Me? I grew up in {city}. I am used to worse. My toes disagree.',
    },

    {
        id    = 'coat',
        topic = 'weather_time',
        trust = 1,
        asks  =
        {
            '(can i|let me|lend me|give me) * (coat|cloak|scarf|jacket|blanket)',
            'forgot my (coat|jacket|cloak)',
        },

        loud =
        {
            'Half of it. Get in, it is wide enough. Do not tell anyone I am this soft.',
        },

        quiet =
        {
            'Here. Bring it back in one piece.',
        },
    },

    {
        id    = 'hot',
        topic = 'weather_time',
        first = true,
        asks  =
        {
            '(too|so|really|very) hot',
            '(hot|boiling|burning|melting)( today| here| tonight| in here| out| out here| right now| huh)+',
            'i am (melting|sweating|burning)',
            'this heat',
            '(hate|love) the heat',
        },

        loud =
        {
            'I know! My armour is an oven and I am the roast. Water? I have some left.',
            'Shade. Find shade, then complain. That is the order.',
        },

        quiet =
        {
            'Drink something. Small sips.',
            'Walk at night, rest at noon. That is how the locals do it.',
        },
    },

    {
        id    = 'rain',
        topic = 'weather_time',
        asks  =
        {
            '(this|the|hate|love|like) rain',
            '(it is|is it|always) raining',
            '(raining|rain) again',
            'i am (soaked|wet|drenched)',
            'got wet',
        },

        loud =
        {
            'I like rain! Everyone else goes home and the road is mine.',
            'Ugh, my boots are two small lakes. Shall we find a roof?',
        },

        quiet =
        {
            'It washes the road clean. I do not mind.',
            'It will pass. It always does.',
        },
    },

    {
        id    = 'snow',
        topic = 'weather_time',
        asks  =
        {
            '(the|this|love|like|hate) snow',
            '(it is|is it) snowing',
            'snow (in|here|is|ball|man)',
            'snowball fight',
        },

        loud =
        {
            'Snow makes everything quiet. Until someone throws a snowball. That someone is usually me.',
        },

        quiet =
        {
            'I like how silent it gets. You hear your own heart.',
        },

        why   = 'Every footstep is new. You feel like the first person in the world.',
    },

    {
        id    = 'wind',
        topic = 'weather_time',
        asks  =
        {
            '(so|too|very|really) windy',
            '(this|the) wind',
            '(hat|cap|hair) * (blew|flew|flying|blown)',
            '(windy|wind) (today|here)',
        },

        loud =
        {
            'Ha, hold on to it! I lost a whole map that way once. It is probably still travelling.',
        },

        quiet =
        {
            'Tie it down. The wind here takes what it wants.',
        },
    },

    {
        id    = 'storm',
        topic = 'weather_time',
        asks  =
        {
            '((sand storm|sandstorm)|(dust storm|duststorm)|blizzard|(thunder storm|thunderstorm)|this storm|lightning|thunder)',
            '(cannot|can not) see (anything|a thing)',
        },

        loud =
        {
            'Stay close and hold on to my belt! If we lose each other we yell, all right?',
            'I love a good storm. From inside. With {drink}.',
        },

        quiet =
        {
            'Cover your eyes and keep to the rocks. It blows over.',
            'Wait it out. No treasure is worth walking blind.',
        },
    },

    {
        id    = 'nap',
        topic = 'weather_time',
        asks  =
        {
            '(perfect|good|great|nice) (weather|day|time|place) (for|to) (a )?(nap|sleep|walk|picnic|fishing|swim|rest)',
            'take a nap',
            'nap time',
        },

        loud =
        {
            'Do not tempt me! Ten minutes. You take the first watch, I take the soft grass.',
        },

        quiet =
        {
            'There is a good tree over there. I checked.',
        },
    },

    {
        id    = 'moon',
        topic = 'weather_time',
        first = true,
        run   = 'moon',
        asks  =
        {
            '(pretty|beautiful|nice|big|bright|full|new) moon',
            '(the|what) moon',
            'moon (phase|tonight|is|looks)',
            'look at the moon',
        },
    },

    {
        id    = 'time',
        topic = 'weather_time',
        first = true,
        run   = 'clock',
        asks  =
        {
            'what time is it',
            'what (hour|day) is it',
            '(what|which) day (is|are)',
            'is it (late|night|day|morning)',
            '(what time|when) (does|is|do) the sun (rise|come|set|up|go)',
            '(sunrise|sunset)',
        },
    },

    {
        id    = 'stars',
        topic = 'weather_time',
        asks  =
        {
            '(see|look at) (that|the) (star|stars|sky)',
            'the (stars|sky) (is|are|look)',
            '(bright|falling|shooting) star',
            'nice (night|evening)',
            'beautiful (night|evening|stars|sky|sunset|sunrise)',
            'stargaz',
        },

        loud =
        {
            'It is. When I was little I thought someone lit them by hand, every evening.',
            'Beautiful. Sit with me for a moment? The monsters can wait.',
        },

        quiet =
        {
            'I know some of their names. I will teach you, if you like.',
            'It makes our troubles look small.',
        },

        more  = 'They say every star is someone who found their way home. I do not know if it is true. I like it, so I keep it.',
        back  = 'Me? I always look for the one low over the sea. It was above our roof in {city}.',
    },

    {
        id    = 'dayluck',
        topic = 'weather_time',
        first = true,
        run   = 'dayluck',
        asks  =
        {
            '(firesday|earthsday|watersday|windsday|iceday|lightningday|lightsday|darksday)',
            '(days|day) (is|are|always|bring|give) * (luck|lucky|unlucky|cursed)',
        },
    },

    {
        id    = 'craftday',
        topic = 'weather_time',
        first = true,
        run   = 'craftday',
        asks  =
        {
            '(certain |which |what )?(day|days|moon) (matter|matters|for craft|to craft|is best|best)',
            '(day|moon|direction) * (craft|synth|clam|dig|fish)',
            'which (way|direction) (do|should) (you|i) (face|look)',
            '(craft|synth|fish|clam|dig) * (day|moon|direction|sunday|sundays)',
        },
    },

    {
        id    = 'season',
        topic = 'weather_time',
        asks  =
        {
            '(favourite|fav|best|which|what) (season|time of (year|day))',
            '(love|like|hate) (summer|winter|spring|autumn|fall)',
            '(summer|winter|spring|autumn) (is|or|already)',
        },

        loud =
        {
            'When it smells of {myweather}. You know it in your nose before you see it.',
        },

        quiet =
        {
            'Autumn. Good light, ripe apples, sleepy monsters.',
        },

        why   = 'It is when I left home. So it always feels like something is about to begin.',
    },

    {
        id    = 'morning',
        topic = 'weather_time',
        first = true,
        asks  =
        {
            '(morning|night|early) (person|bird|owl)',
            '(get|got|wake|waking) up (early|late)',
            'stay up late',
        },

        loud =
        {
            'Night! In the morning I am not a person, I am a noise under a blanket.',
            'Morning, when the world still belongs to you. You may throw something at me for that.',
        },

        quiet =
        {
            'Night. Fewer people ask questions.',
            'Early. The fish bite and nobody talks.',
        },

        back  = 'Me? You have seen me before noon, have you not? Then you know.',
    },

    {
        id    = 'boat',
        topic = 'weather_time',
        run   = 'boat',
        asks  =
        {
            '(when|what time) (does|is|do|will) (the )?(boat|ferry|ship|airship) (leave|arrive|go|come|here|depart)',
            '(boat|ferry|ship|airship) (schedule|times|leave|leaves)',
        },
    },

    -- life
    {
        id    = 'family',
        topic = 'life',
        first = true,
        run   = 'family',
        asks  =
        {
            '(your|any) (family|parents|siblings|brother|brothers|sister|sisters|mother|father|mum|mom|dad|grandma|grandmother|kids|children|folks)',
            'do you have (a )?(family|siblings|kids|children|brothers|sisters|parents|wife|husband)',
            'where is your (family|mother|father)',
            'anyone (special )?(waiting|back) (for you )?(back )?(home)?',
        },
    },

    {
        id    = 'home',
        topic = 'life',
        first = true,
        run   = 'home',
        asks  =
        {
            'where (are you from|do you (come from|live)|is your (home|house)|did you grow up|were you born)',
            'what is your (house|home|place|room) like',
            'your ((home town|hometown)|house|home)',
            'do you (have|own) a (house|home)',
            'where you are from',
            '(miss|missing) (your )?home$',
            'do you miss * home',
        },
    },

    {
        id    = 'leavehome',
        topic = 'life',
        first = true,
        asks  =
        {
            '(when|why|how old) * (left|leave) home',
            'why did you (become|start|leave|go|want to be)',
            '(what made|how come) you * (adventur|leave|start|fight)',
            'how did you (start|become|begin|get into)',
        },

        loud =
        {
            'Well, {reason}. I was seventeen or so, with one bag and far too much confidence.',
        },

        quiet =
        {
            '{reason}.',
        },

        why   = 'Some doors you have to walk through to find out what is behind them.',
        more  = 'The first night I slept under a bridge and nearly went back. Nearly.',
    },

    {
        id    = 'childhood',
        topic = 'life',
        first = true,
        asks  =
        {
            '(when|what) * (you were|as a) (a )?(kid|child|little|young|small|boy|girl)',
            'your childhood',
            '(wanted|want) to be when',
            'growing up',
        },

        loud =
        {
            'I wanted to be a pirate. Then I got seasick on a pond, so here we are.',
            'I wanted to be everything. A knight on Firesday, a baker on Watersday.',
        },

        quiet =
        {
            'I wanted to be tall. I had simple wishes.',
            'I wanted to know what was behind the city wall.',
        },

        more  = 'I had a wooden sword and a bucket for a helmet. I defended our street against cats. The cats won.',
    },

    {
        id    = 'fun',
        topic = 'life',
        first = true,
        asks  =
        {
            'what do you do (for fun|when|in your|all day|to relax|after|on your)',
            '(your|any|what are your) (hobby|hobbies)',
            '(do you have|got) (any )?hobb',
            'when you are not (adventuring|fighting|working)',
            '(free|spare) time',
            'how do you (relax|spend)',
        },

        loud =
        {
            '{hobby}! Do not laugh.',
        },

        quiet =
        {
            '{hobby}.',
        },

        why   = '{hobbyWhy}.',
        more  = '{hobbyWhy}. I am not even very good at it. That is the nice part, nobody needs me to be.',
        back  = 'You? I have no idea yet. Tell me!',
        yes   = '{hobbyWhy}. Whenever the road lets me.',
        no    = 'It never gets old. {hobbyWhy}.',
    },

    {
        id    = 'boringlife',
        topic = 'life',
        asks  =
        {
            '(is not|is|sounds|seems) (that )?(boring|dull|tiring|dangerous|hard|lonely|scary)',
            '(do you|you) (ever )?get (bored|tired|lonely|scared)',
        },

        loud =
        {
            'Sometimes! But then something with too many teeth comes around the corner, and I miss being bored.',
        },

        quiet =
        {
            'Now and then. It passes when someone stops to talk.',
        },

        why   = 'I think everything worth doing is boring for a while in the middle.',
    },

    {
        id    = 'teachme',
        topic = 'life',
        asks  =
        {
            'teach me (sometime|one day|how|that|this|please)?$',
            '(can|could|will) you teach me (that|how|this)?$',
            'show me how',
        },

        loud =
        {
            'Gladly! Be warned, I am a terrible teacher. I laugh too much.',
        },

        quiet =
        {
            'I can do that. Bring patience.',
        },
    },

    {
        id    = 'happy',
        topic = 'life',
        first = true,
        asks  =
        {
            'are you (happy|sad|lonely|content|ok with)',
            '(do you )?(like|enjoy|love) (your life|this life|being an adventurer|adventuring|it here|living)',
        },

        loud =
        {
            'You know, I think I am. Good road, full belly, and someone who asks. What else is there?',
        },

        quiet =
        {
            'Most days. Today is one of them.',
        },

        why   = 'I used to wait for the big things. Now I count the small ones, and there are so many more of those.',
        back  = 'Yes. I decided on it, and then it slowly became true.',
    },

    {
        id    = 'lost',
        topic = 'life',
        first = true,
        asks  =
        {
            '(have you|did you|ever) (ever )?lost (someone|anyone|somebody|a friend)',
            '(bring|brought) (anyone|someone|somebody|one person) back',
            'bring back (anyone|someone|somebody|one person)',
            'who (do|did) you miss',
            '(do you )?miss (anyone|someone|anybody)',
        },

        loud =
        {
            'Yes. Someone from my first party. They laughed louder than anyone I know. I still turn around when I hear a laugh like that.',
        },

        quiet =
        {
            'Yes. I carry their knife. I have never used it.',
        },

        why   = 'You do not get over it. You get around it, like a river around a stone.',
        more  = 'We were young and sure that it only happens to others. Then it was a Tuesday, as you would say. An ordinary day.',
    },

    {
        id    = 'settle',
        topic = 'life',
        first = true,
        asks  =
        {
            '(settle|settling) down',
            '(quitting|quit) (all this|adventuring|this life)',
            '(stop|give up) (adventuring|fighting)',
            '(ever )?(retire|retiring)',
            '(in|where) * (10|ten|5|five|20|twenty) years',
            '(see yourself|your future|future plans)',
        },

        loud =
        {
            'One day. I dream of it: {dream}. But not before I have seen what is over that next hill.',
        },

        quiet =
        {
            'I think about it. Then the road calls. Perhaps later: {dream}.',
        },

        why   = '{dreamWhy}.',
    },

    {
        id    = 'makefriends',
        topic = 'life',
        first = true,
        trust = 1,
        asks  =
        {
            'how (do|did|can) (you|i|people) (make|find|meet) (friends|people|new)',
            'hard to (make|find) friends',
            'i wish i had (more )?friends',
            '(no|any) friends',
        },

        loud =
        {
            'Like this! You walk up, you say hello, you do not run away. You are already doing it, {player}.',
        },

        quiet =
        {
            'You share a fire and some bread. The rest takes care of itself. You have one here.',
        },
    },

    {
        id    = 'sleep',
        topic = 'life',
        run   = 'sleep',
        asks  =
        {
            '(did you|do you|how did you) (sleep|dream)',
            'where do you (sleep|stay)',
            'did you sleep well',
            '(bad|good|weird|strange) dream',
            '(had|have) a dream',
            '(sleep|stay) at your (place|house|home|room)',
        },
    },

    {
        id    = 'parents',
        topic = 'life',
        run   = 'mykin',
        asks  =
        {
            'my (mom|mum|mother|dad|father|parents|grandma|grandmother|grandpa|grandfather|brother|sister|wife|husband|family|uncle|aunt|cousin) (is|are|was|were|used|says|said|told|plays|played|likes|always|just|does|hates|and|got|has|had|who)',
        },
    },

    {
        id    = 'theysayhi',
        topic = 'life',
        asks  =
        {
            '(she|he|they|my _) (says|say) (hi|hello)',
            '(say|tell) (hi|hello) to',
        },

        loud =
        {
            'Oh! Say hello back from me, and that they raised you well!',
        },

        quiet =
        {
            'Give them my regards.',
        },
    },

    {
        id    = 'mypet',
        topic = 'life',
        asks  =
        {
            'my (dog|cat|bird|pet|hamster|rabbit|fish|puppy|kitten)',
            '(the|my) (dog|cat)( is)? (bark|sleep|jump|sit|want|stole|died|sick)',
        },

        loud =
        {
            'Ha! Give it a scratch behind the ear from me. It only wants you to itself.',
        },

        quiet =
        {
            'Animals know when we sit too long. Go and pet it. I will wait.',
        },

        back  = 'Me? No pet of my own. A chocobo that tolerates me, on good days.',
    },

    {
        id    = 'mykid',
        topic = 'life',
        run   = 'mykid',
        asks  =
        {
            'my (kid|kids|son|daughter|baby|child|children|little one)',
            '(having|had|expecting) a baby',
            '(i am|going to be|became) a (father|mother|dad|mom|mum|parent)',
        },
    },

    {
        id    = 'mylife',
        topic = 'life',
        event = 'exam',
        run   = 'myevent',
        asks  =
        {
            '(exam|test|finals|presentation|interview|driving test|surgery|operation|dentist|court|date|big day|first day|recital|thesis) (tomorrow|today|next|on|this|is|soon|coming|in)',
            '(i have|got|have) (a|an|my|the)( big)? (exam|test|presentation|interview|surgery|operation|dentist|date|competition|recital|thesis)',
        },
    },

    {
        id    = 'moving',
        topic = 'life',
        asks  =
        {
            '(moving|move) (to|into|house|out|soon|next)',
            'new (apartment|house|flat|place|home|city)',
            '(packing|unpacking) (boxes)?',
        },

        loud =
        {
            'A new home! That is a quest of its own. Remember to unpack the kettle first. Go, settle in. I will be here when you are back.',
        },

        quiet =
        {
            'A new place. May the roof be tight and the neighbours quiet. Come back when you are done.',
        },
    },

    {
        id    = 'quitsmoking',
        topic = 'life',
        trust = 1,
        asks  =
        {
            '(quit|stopped|stop|quitting|gave up) (smoking|drinking|sugar|coffee|gambling)',
            '(_ )?(days|day) (sober|clean|without)',
        },

        loud =
        {
            'That is harder than any dragon, {player}, and you are winning. I am proud of you. One more day, yes?',
        },

        quiet =
        {
            'That takes more courage than a sword. Keep going. I mean it.',
        },
    },

    {
        id    = 'mywork',
        topic = 'life',
        run   = 'mywork',
        asks  =
        {
            '(my|at|from|hate|love|lost|new|got a|got the|quit my|long day at) (job|work|boss|shift|coworker|office|school|class|homework|college|teacher)',
            '(worked|work) (today|tomorrow|was|is|late|all)',
            '(got|been) (fired|laid off|promoted|hired)',
            'have to work',
            'promotion',
        },
    },

    {
        id    = 'gowork',
        topic = 'life',
        asks  =
        {
            '(go|get) (to )?(work|school|study|sleep|eat|study instead)',
            'should be (working|studying|sleeping|doing)',
        },

        loud =
        {
            'Then go, before they miss you! The monsters and I are still here tonight.',
        },

        quiet =
        {
            'Do that first. We run away from enough things out here.',
        },
    },

    {
        id    = 'healthy',
        topic = 'life',
        asks  =
        {
            '(i am|feeling|been|got) (so |really |very |kind of |a bit )?(sick|ill|unwell)',
            '(i have|got) (a )?(cold|flu|fever|headache|cough|covid|migraine)',
            '(in the )?hospital',
            'my (back|head|knee|stomach|tooth) hurts',
        },

        loud =
        {
            'Oh no. Blanket, {drink}, and no heroics. That is an order, {player}.',
        },

        quiet =
        {
            'Rest. Drink something warm. Whatever it is here, it can wait.',
        },
    },

    {
        id    = 'reallife',
        topic = 'life',
        asks  =
        {
            '(in )?real life',
            '^irl',
            'outside (the )?game',
            '(what|where) do you live irl',
            'the real world',
        },

        loud =
        {
            'Your other world? I can not see it from here. But I like it when you bring a bit of it along. Tell me.',
        },

        quiet =
        {
            'I only know this one. Is yours treating you well?',
        },
    },

    {
        id    = 'meaning',
        topic = 'life',
        run   = 'big',
        asks  =
        {
            'meaning of life',
            'why are we here',
            'what happens (when|after) (we|you) die',
            '(believe in|think about) (god|altana|fate|destiny|ghosts|magic|luck|heaven|afterlife)',
            '(live|living) forever',
            'immortal',
        },
    },

    {
        id    = 'age2',
        topic = 'life',
        asks  =
        {
            'i am (only )?#( years old)?( btw| too)?$',
            'i turned #',
        },

        loud =
        {
            'A fine age! Old enough to know better, young enough not to care.',
        },

        quiet =
        {
            'A good age. They all are, looking back.',
        },
    },

    -- player_feelings
    {
        id    = 'sad',
        topic = 'player_feelings',
        first = true,
        trust = 1,
        asks  =
        {
            '(i am|feeling|feel|i feel|kind of|kinda|a bit|so) (so |really |very |a bit |kind of |kinda |pretty )?(sad|down|low|depressed|blue|empty|awful|terrible|miserable|bad|heartbroken|hopeless|broken)( today| lately| tonight)*$',
            '(bad|rough|hard|terrible|awful|long|worst) (day|week|night|year)',
            'i (cried|was crying|am crying)',
            'cheer me up',
            'not (ok|okay|doing well|feeling well|great)$',
        },

        loud =
        {
            'Come here. You do not have to be cheerful for me. Do you want to talk, or do you want me to talk nonsense until it gets better?',
            'I am sorry, {player}. Sit down with me for a while. No fighting, just sitting.',
        },

        quiet =
        {
            'Then we go slowly today. I am here.',
            'You do not have to explain it. I will stay.',
        },

        yes   = 'I am listening. Take your time.',
        no    = 'That is fine too. Then we just sit. I am good at sitting.',
    },

    {
        id    = 'crisis',
        topic = 'player_feelings',
        first = true,
        asks  =
        {
            '(kill|hurt|harm|cut) myself',
            'i (have |am |keep |started |still )?(been )?cutting (again|lately|$)',
            '(cut|cutting|slit) my (arm|arms|wrist|wrists|leg|legs|thigh|thighs)',
            '(take|took|swallow|swallowed) all (of )?(my|the|these) pills',
            '(overdose|overdosed|starving myself)',
            '(want|wanna|going) to die$',
            '(want|wish) (i was|i were|to be) dead',
            'suicid',
            'end (it all|my life)',
            '(no|any) (reason|point) to (live|go on|keep going|be here)',
            '(do not|not) (want|wanna) (to )?(live|be here anymore|exist|be alive|wake up)',
            'better off without me',
            '(do not|not) see (why|a reason|the point|any point|any reason|a point) * (going|living|go on|live|trying|alive)',
            '(tired|sick) of (living|life|being alive)',
            '(no|what is the) point (in|of) (living|life|anything|going on|it all)',
            'hate (being alive|my life so much)',
            '(disappear|sleep) forever',
            'self harm',
            '(hurting|cutting) myself',
            'cannot go on',
            'bother (waking|getting) up',
            '(nobody|no one|noone) would (even )?(notice|care|miss me) (if|when) i *',
            '(not think|doubt) (anyone|anybody|somebody) would (even |really )?(notice|care|miss me) (if|when) i *',
            '(better|easier) if i (was|were) (not here|gone|dead)',
            '(not|never) wake up (again|anymore)',
            'nothing (to live for|matters anymore)',
        },

        loud =
        {
            '{player}, stop for a moment. I care about you, and this is bigger than anything I can help with from here. Please talk to someone near you right now, someone you trust, or a crisis line in your country. Will you do that?',
        },

        quiet =
        {
            'Listen to me. You matter. I am only a voice in this world, so please call someone you trust, or a crisis line, now. Not later. Now. I will be here after.',
        },
    },

    {
        id    = 'lonely',
        topic = 'player_feelings',
        first = true,
        trust = 1,
        asks  =
        {
            '(i am|feel|feeling|so|get) (so |really |very |a bit |kind of |kinda |all )?(lonely|alone)',
            '(nobody|no one|noone) (ever )?(invites|likes|talks|wants|plays|cares|answers|helps|is left|to play|to talk)',
            '(everyone|everybody|they all|people) ((keeps|keep) )?(leaving|leaves|left|quit|ignores|hates)',
            'why does (everyone|everybody)',
            'i have (no one|nobody|no friends)',
        },

        loud =
        {
            'You are not alone right now. I am standing right here, and I am not going anywhere. Say "join me" and we go together.',
            'Then it is a good thing you found me. I notice when you are not around, you know.',
        },

        quiet =
        {
            'I know that feeling. Stay here with me for a while.',
            'People come and go. I am still here. So are you.',
        },
    },

    {
        id    = 'angry',
        topic = 'player_feelings',
        first = true,
        asks  =
        {
            '(i am|so|really|makes me|getting|got) (so |really |very |fucking )?(angry|mad|furious|pissed|annoyed|frustrated|salty|irritated)',
            '(i )?hate (this|everything|everyone|people|this game|my life)',
            '(kicked|left|ditched|scammed|robbed|insulted|ignored) me',
            'this (sucks|is bullshit|is stupid|is unfair)',
            'not fair',
            'unfair',
            '^ugh',
            '^argh',
            '^ffs',
            '^wtf',
        },

        loud =
        {
            'That would make me angry too! Come on, let us go and hit something that deserves it.',
            'Their loss, {player}. Honestly. You are worth ten of those.',
        },

        quiet =
        {
            'You have every right to be. Breathe first. Then we do something about it.',
            'Some people are not worth the walk. You are.',
        },

        why   = 'Because being angry alone is heavy. Two can carry it better.',
    },

    {
        id    = 'bored',
        topic = 'player_feelings',
        first = true,
        asks  =
        {
            '(i am|so|getting|im) (so |really |very |kind of )?bored',
            '(this|it) is (so )?boring',
            'nothing to do',
            'entertain me',
            '(what|something) (is there )?to do for fun',
        },

        loud =
        {
            'Bored? With me here? I am hurt. Race you to the next tree, then we look for trouble!',
            'Ask me for a joke, a secret or a monster. I have all three.',
        },

        quiet =
        {
            'Then let us walk somewhere we have never been.',
        },
    },

    {
        id    = 'tired',
        topic = 'player_feelings',
        first = true,
        asks  =
        {
            '(i am|so|too|really|very|feeling|getting) (so |really |very |too |kind of |a bit )?(tired|sleepy|exhausted|worn out|beat|drained)',
            '(need|want) (to )?(sleep|rest|a break|coffee)',
            '(do not|did not|cannot|can not) (want to )?(sleep|log off|log out)',
        },

        loud =
        {
            'Then sit down! I will keep watch and tell you something boring about my socks.',
            'Five more minutes, and then bed. I know you. You will say ten.',
        },

        quiet =
        {
            'Rest. Everything will still be here tomorrow. So will I.',
            'Close your eyes for a moment. I have the watch.',
        },
    },

    {
        id    = 'stress',
        topic = 'player_feelings',
        trust = 1,
        asks  =
        {
            '(i am|so|feeling|really|under) (so |really |very |too much |a lot of )?(stress|stressed|overwhelmed|burnt out|burned out|busy|worried|anxious|panicking)',
            '(too much|so much) (stress|work|going on|pressure)',
            '(can not|cannot) (cope|handle|deal|take it)',
        },

        loud =
        {
            'One thing at a time, {player}. What is the smallest one? Start there. I will cheer, I am loud.',
        },

        quiet =
        {
            'Breathe in. Hold it. And out. The mountain is still there, but we only need the next step.',
        },
    },

    {
        id    = 'nervous',
        topic = 'player_feelings',
        first = true,
        trust = 1,
        asks  =
        {
            '(i am|so|feeling|really|kind of|a bit|little) (so |really |very |a bit |kind of |a little )?(nervous|scared|afraid|worried|anxious|terrified)',
            'first time (tanking|healing|here|doing|playing|in)',
            'what if i (fail|mess|screw|die|wipe)',
        },

        loud =
        {
            'Everybody is, the first time! Just keep going, and if it goes wrong we have a funny story. I have got your back.',
        },

        quiet =
        {
            'Good. People who are not nervous make mistakes. Stay close to me and take it slowly.',
        },

        why   = 'Because you care how it goes. That is the best reason to be nervous.',
    },

    {
        id    = 'excited',
        topic = 'player_feelings',
        first = true,
        run   = 'celebrate',
        asks  =
        {
            '(i did it|we did it|i won|i beat|i finally|we won|finally (got|beat|did|made|finished|hit|reached)|i (just )?(got|hit|reached|made|finished|beat|passed|unlocked|cleared|dinged) |just (got|hit|beat|reached|finished|dinged|unlocked)|look what i|guess (who|what)|first ever|best day|(so|i am) (happy|excited|proud|hyped|pumped))',
        },
    },

    {
        id    = 'proud',
        topic = 'player_feelings',
        run   = 'proud',
        asks  =
        {
            '(so |very |really )?proud of (you|myself|me|my|us|him|her|them)',
        },
    },

    {
        id    = 'nerves2',
        topic = 'player_feelings',
        asks  =
        {
            '(i am|feeling|feel) (so |really |very |pretty |kind of )?(good|great|happy|amazing|better|fantastic|wonderful|lucky|relaxed)',
        },

        loud =
        {
            'I can see it from here! It suits you. Keep that, and share some.',
        },

        quiet =
        {
            'Good. That makes two of us.',
        },
    },

    {
        id    = 'unlucky',
        topic = 'player_feelings',
        asks  =
        {
            '(never|no|bad|worst|terrible|zero) (luck|lucky|(drops|drop))',
            '(just |want |need )(one|a) (good |lucky |single )?drop',
            '(0|zero|no) (drops|drop)',
            '(unlucky|cursed)',
            'waited _ hours',
            '((hours|hour)|(days|day)) (for|and) (a |no |nothing|still|party|drop)',
        },

        loud =
        {
            'Ugh. I know that kind of luck. It has to turn at some point, if only out of boredom. I will cross my fingers, and my toes.',
        },

        quiet =
        {
            'Luck is slow. It is not blind. Keep going, I will help you look.',
        },
    },

    {
        id    = 'grief',
        topic = 'player_feelings',
        first = true,
        trust = 1,
        asks  =
        {
            '(died|passed away|passed|funeral|lost my|death|is gone|buried|put (him|her|it) down)',
            'i miss (him|her|them|my)',
        },

        loud =
        {
            'Oh, {player}. I am so sorry. Tell me about them, if you want to. Or say nothing, and I stay with you.',
        },

        quiet =
        {
            'I am sorry. There is nothing clever to say. I am here.',
        },

        yes   = 'Then tell me the thing that makes you smile first.',
        no    = 'All right. We do not have to talk.',
    },

    {
        id    = 'quitgame',
        topic = 'player_feelings',
        run   = 'stay',
        asks  =
        {
            '(thinking of|thinking about|going to|might|want to|i am|should i) (quit|quitting|stop playing|leave the game|leaving the game|cancel)',
            '(should i|do you think i should) (stay|quit|leave|go|keep)',
        },
    },

    {
        id    = 'helped',
        topic = 'player_feelings',
        trust = 1,
        asks  =
        {
            '(that|it|this|you) (helps|helped|made my day|cheered me|made me (feel|smile))',
            'feel better( now)?',
            '(needed|i needed) that',
        },

        loud =
        {
            'Then my work here is done. No, it is not, I am staying anyway.',
        },

        quiet =
        {
            'I am glad. That is what company is for.',
        },
    },

    {
        id    = 'encourage',
        topic = 'player_feelings',
        trust = 1,
        asks  =
        {
            '(you can do it|do not give up|cheer up|be strong|stay strong|hang in there|it will be (ok|okay|fine)|good luck|be careful|take care|stay safe)',
        },

        loud =
        {
            'Thank you, {player}. It is nice to have someone say it to me for once!',
        },

        quiet =
        {
            'I will. You too.',
        },
    },

    -- romance
    {
        id    = 'flirt',
        topic = 'romance',
        first = true,
        run   = 'flirt',
        asks  =
        {
            'you are (so |very |really |pretty |absolutely )?(beautiful|gorgeous|pretty|cute|handsome|hot|stunning|lovely|attractive|sexy|adorable|fine)',
            '(beautiful|gorgeous|handsome|cutie|sweetie|darling|babe|honey|sweetheart|beautiful eyes)$',
            '^(hey|hi|hello) (beautiful|gorgeous|handsome|cutie|sweetie|darling|babe|honey|sexy)',
            '(love|like) your (eyes|smile|hair|laugh|voice|face|ears|tail|look)',
            'nice (eyes|smile|hair|ears|tail)',
            'you look (good|great|nice|amazing|beautiful|cute|pretty|stunning|lovely)',
        },
    },

    {
        id    = 'outfit',
        topic = 'romance',
        first = true,
        run   = 'outfit',
        asks  =
        {
            '(like|love|nice|cute|cool|pretty|great) (your )?(outfit|dress|clothes|robe|costume|(armour|armor)|look|hat|style|boots|coat|gear you)',
            '(what|why|who) (are you|do you) (wearing|wear)( that| this)?$',
            '(where did you|did you) (get|buy|make) (that|this|your) (dress|outfit|hat|(armour|armor)|robe|coat|look)',
            'what is that (outfit|dress|hat)',
        },
    },

    {
        id    = 'askout',
        topic = 'romance',
        first = true,
        run   = 'love',
        asks  =
        {
            '(go out|date|going out) with me',
            '(will|would|can) (you|i|we) * (date|girlfriend|boyfriend)',
            'be my (girlfriend|boyfriend|partner|lover|wife|husband|valentine)',
            '(marry|marries) me',
            '(i am|i think i am|falling) (falling )?in love',
            'i (really |think i |do |still |also |truly )?(love|like like|have feelings for|have a crush on) you',
            'i think i like you',
            '^love you',
            'be together',
            '(want to|wanna) be (more|with you)',
        },
    },

    {
        id    = 'breakup',
        topic = 'romance',
        first = true,
        run   = 'part',
        asks  =
        {
            '(breaking|break) up',
            '(just|only|be) friends',
            'not my partner',
            'it is over( between us)?',
            '(leaving|dumping) you',
            'do not love you',
        },
    },

    {
        id    = 'single',
        topic = 'romance',
        first = true,
        run   = 'single',
        asks  =
        {
            'are you (single|taken|married|available|seeing|dating|free tonight)',
            'do you have (a )?(boyfriend|girlfriend|husband|wife|partner|lover|someone|crush)',
            '(is there )?(anyone|someone) (special|waiting|in your life)',
            '(your|ever) (first love|been in love|kissed|type)',
            'what is your type',
            'who do you (like|love)',
        },
    },

    {
        id    = 'holdhand',
        topic = 'romance',
        run   = 'closer',
        asks  =
        {
            '(hold|take|holding) (your |my )?(hands|hand)',
            '(can|let us|could) (we|i|us) (just )?(stay|sit|cuddle|snuggle|watch the)( here)?',
            '(stay|sit) (here )?(with me|together|a while)',
            'you and me$',
            'just (you and me|the two of us|us two)',
            'cuddle',
            '(walk|stay|be) with me',
        },
    },

    {
        id    = 'kiss',
        topic = 'romance',
        first = true,
        run   = 'kiss',
        asks  =
        {
            '(can i |let me |give me |want to |wanna )?(kiss|kissing|smooch|peck)',
        },
    },

    {
        id    = 'dance',
        topic = 'romance',
        first = true,
        trust = 1,
        asks  =
        {
            '(dance|dancing) (with me|together|for me)',
            '(can|do|shall|want to|let us|may) (you |we |i |have )?(this )?dance',
            '(teach me|show me) (how )?to dance',
            '^dance',
        },

        loud =
        {
            'With you? Always. I lead! No, you lead. Oh well, we bump into each other, that counts.',
            'Here, without music? Even better. Nobody can say that we are out of step.',
        },

        quiet =
        {
            'I only know one dance. It is mostly standing. Come.',
            'Slowly, then. And mind my feet.',
        },
    },

    {
        id    = 'lovetalk',
        topic = 'romance',
        first = true,
        asks  =
        {
            '(believe in|think of) (love|soulmates|true love|love at first)',
            'love at first sight',
            'what is love',
            '(ever|been) in love',
            '(first|true|lost) love',
        },

        loud =
        {
            'At first sight? I think at first sight you only see the door. Love is when you are still inside years later, and somebody made soup.',
        },

        quiet =
        {
            'I believe in it. But slowly, and with muddy boots.',
        },

        why   = 'I watched my people at home. The ones who stayed together were the ones who still laughed.',
        back  = 'Me? Once I thought so. Then I learned the difference between a storm and the weather.',
    },

    {
        id    = 'loveadvice',
        topic = 'romance',
        first = true,
        asks  =
        {
            '(how do i|how can i|should i|how to) (tell|ask|get|talk to|impress|win) (a |the |my |this |that )?(girl|boy|guy|woman|man|crush|her|him|someone|she)',
            '(a|the) (girl|guy|boy|woman) (in|i|at|from)',
            'i (like|love|have a crush on) (a|someone|this|her|him|my)',
            'my crush',
        },

        loud =
        {
            'Say it simply, and before you have practised it twenty times. "I like spending time with you, would you like more of that?" If not, you still said something brave.',
        },

        quiet =
        {
            'Ask about their day, and listen to the answer. Then be honest. Honest beats clever.',
        },

        why   = 'Because nobody can say yes to something they do not know.',
    },

    {
        id    = 'mylove',
        topic = 'romance',
        run   = 'mylove',
        asks  =
        {
            'my (gf|bf|girlfriend|boyfriend|wife|husband|partner|fiance|fiancee|ex|girl|better half|so)',
            '(she|he) (left|dumped|cheated|broke up)',
            '(got|getting) (married|engaged|divorced)',
            '(our|my) (anniversary|wedding|engagement)',
            'broke up',
            'i (got|was) dumped',
            '(a|the|my|our|this) (divorce|separation)',
        },
    },

    {
        id    = 'sweet',
        topic = 'romance',
        run   = 'sweet',
        asks  =
        {
            'i would (cross|walk|fight|do|die|climb|swim|go) * (for you|with you)',
            '(you are|you mean) (my|the) (everything|world|sunshine|moon|favourite|one|reason|best part)',
            'you mean * to me',
            '(thinking|thought) (of|about) you',
            'you make me (happy|smile|blush|laugh)',
            'i am yours',
            '(dream|dreamt|dreamed) (of|about) you',
            '(here|flowers|this) (is|are) for you$',
            '(brought|got|bought) you (flowers|something|a)',
        },
    },

    {
        id    = 'missyou',
        topic = 'romance',
        first = true,
        run   = 'missyou',
        asks  =
        {
            '(i |did you |do you )?(miss|missed|missing) (you|me)',
            'wish you were here',
            '(i )?(waited|was waiting) for you',
        },
    },

    {
        id    = 'jealous',
        topic = 'romance',
        first = true,
        asks  =
        {
            '(are you|i am|so|you) (getting )?(jealous|cheating)',
            '(who is|who was) (that|she|he|the guy|the girl)',
            '(with|talking to) (another|other|someone else)',
        },

        loud =
        {
            'Jealous? Me? I am only checking whether their sword is longer than mine. For no reason.',
        },

        quiet =
        {
            'No. Well. A little. It passes.',
        },
    },

    {
        id    = 'ldr',
        topic = 'romance',
        asks  =
        {
            '(do you |does your )?(think|dream) (of|about) me',
            '(will you|would you) (wait|miss|remember|forget|cry) (for )?me',
            'do not (forget|leave) me',
            'promise me',
            '(always|forever) (be )?(with|together|there)',
        },

        loud =
        {
            'Of course! Who else would I tease?',
        },

        quiet =
        {
            'I do. More than I say.',
        },

        why   = 'Because you came back. Not everyone does.',
    },

    -- naughty
    {
        id    = 'crude',
        topic = 'naughty',
        first = true,
        exact = true,
        run   = 'crude',
        asks  =
        {
            '(show|see|take|get|rip|whats|what is|what) * (naked|nude|under (that|your)|undress|strip|off your clothes|your (boobs|breasts|ass|butt|body|panties|underwear))',
            '(take|get) (it|that|your (clothes|(armour|armor)|dress|shirt|top|robe|pants)) off',
            '(nice|great|sweet|hot|big) (ass|butt|boobs|tits|rack|booty|legs|body|thighs)',
            '(sex|horny|fuck me|fuck you hard|bang|screw me|make love|sleep with me|hook up|blowjob|boobs|tits|nudes|erp|cyber|spank|lick (me|your|my))',
            'my big (sword|weapon|spear|staff|gun|lance|pole)',
            '(wanna|want to) (see|touch|hold|feel) my',
            'what are you wearing under',
            '(touch|grab|squeeze) (your|my)',
            '(come|go) to bed with me',
            '(your|my) (place|bed) tonight',
            'sleep at your place',
            'come (and )?warm me( up)?',
            '(my|the|your) bed is * (cold|empty|big)',
            '(in|only|just|off) (my )?(underwear|panties|undies|boxers)',
        },
    },

    {
        id    = 'insult',
        topic = 'naughty',
        first = true,
        run   = 'insult',
        asks  =
        {
            'you are (so |really |very |kind of |kinda |such |just |all |a |an |the |bit |little |pretty )*(dumb|stupid|idiot|useless|ugly|annoying|boring|noob|trash|garbage|moron|loser|weak|pathetic|terrible|bad|awful|fat|slow|lame|crazy|jerk|creep|liar|worst|dumbass|asshole|bitch)',
            '(you|your|ur) (suck|sucks|stink|smell)',
            '(go to hell|drop dead|go die|go jump|get lost|piss off|fuck off|fuck you|screw you|eat (dirt|shit)|bite me|jump off)',
            '^(idiot|noob|stupid|moron|loser|bitch|asshole|useless|jerk|dumbass|trash)',
            'i hate you',
            'nobody likes you',
            'your (mom|mum|mother) (is|was)',
            'you walk funny',
            'you (look|dress) (funny|silly|stupid|ugly|weird)',
        },
    },

    {
        id    = 'shutup',
        topic = 'naughty',
        first = true,
        run   = 'shutup',
        asks  =
        {
            '(shut up|be quiet|stop talking|shush|hush|stfu|silence|leave me alone|go away|stop following|do not talk|you talk too much)',
        },
    },

    {
        id    = 'swear',
        topic = 'naughty',
        asks  =
        {
            '(what the (hell|heck|fuck|f|crap)|holy (crap|shit|cow|moly)|damn|dammit|damnit|bullshit|for fucks sake|oh (shit|crap)|(this|that|so) (is )?(shit|crap|fucked))',
        },

        loud =
        {
            'Such language! My grandmother would hand you a broom for that. I only laugh.',
            'That bad? Tell me who did it, and whether they are bigger than us.',
        },

        quiet =
        {
            'I have heard worse. From priests.',
            'Something went wrong, I take it.',
        },
    },

    {
        id    = 'badpull',
        topic = 'naughty',
        first = true,
        asks  =
        {
            '(what|who|why) * (pull|pulled|aggro|linked|train|wipe|wiped|attack)',
            '(bad|terrible|worst|nice) (pull|wipe)',
            'you (pulled|aggroed|killed us|got us killed|trained)',
        },

        loud =
        {
            'That was not a pull. That was an invitation, and everyone came. My mistake! Next time I count first.',
        },

        quiet =
        {
            'Too many at once. I saw it a moment too late.',
        },

        why   = 'I saw one. I did not see its family.',
    },

    {
        id    = 'fart',
        topic = 'naughty',
        first = true,
        asks  =
        {
            '(fart|farted|burp|burped|poop|pee|smell that|what is that smell|who smells|you smell|(stinks|stink) (here|in here))',
        },

        loud =
        {
            'That was the floor. The floor does that. Move on!',
            'How dare you. It was the sheep. It is always the sheep.',
        },

        quiet =
        {
            'I do not know what you mean. Walk a little faster.',
        },

        no    = 'Fine. It was me. We will never speak of it again.',
    },

    {
        id    = 'drunk',
        topic = 'naughty',
        first = true,
        asks  =
        {
            '(i am|so|getting|really|bit|little) (so |really |very |a bit |kind of )?(drunk|tipsy|wasted|hammered|buzzed|high)',
            '(drink|drinks|beer|wine|ale|mead) (with me|together|tonight)',
            '(let us|want to|wanna|shall we) (get|have|go|grab) (a |some |for )?(drunk|drink|drinks|beer|wine)',
            'cheers',
            '(another|one more) (round|beer|drink)',
            '(do you|you) drink',
        },

        loud =
        {
            'Ha, I can tell! You are talking to me and a little to the lamp post. Here, water. Drink it. All of it.',
            'Cheers, {player}! One for the road, one for the people who can not be here, and then water. I insist on the water.',
        },

        quiet =
        {
            'Sit down before the ground comes to you. Water first.',
        },

        back  = '{drink} for me. I need my wits. Someone has to remember this.',
    },

    {
        id    = 'truthdare',
        topic = 'naughty',
        first = true,
        asks  =
        {
            'truth or dare',
            '(play|playing) (a )?(game|truth|dare|cards|riddles)',
            '(let us|want to|wanna) play',
            'never have i ever',
            'would you rather',
        },

        loud =
        {
            'Yes! Truth. No, wait, I know that look. Yes, truth. Ask, and I am honest.',
        },

        quiet =
        {
            'Truth, then. Dares end in the healer being angry with me.',
        },

        yes   = 'Then ask away. Nothing you would not ask my grandmother.',
    },

    {
        id    = 'stolen',
        topic = 'naughty',
        first = true,
        run   = 'stolen',
        asks  =
        {
            '(have you|did you|you) (ever )?(stolen|steal|stole|lied|lie|cheat|cheated|killed|kill|broken the law|been (arrested|in jail|to jail|in prison))',
            'i (stole|robbed|stabbed|scammed)',
        },
    },

    {
        id    = 'taunt',
        topic = 'naughty',
        first = true,
        asks  =
        {
            '(fight|duel|beat|race|challenge) (me|you)',
            'i (can|could|will|would) (beat|win|destroy|kill|take) (you|against)',
            '(bet|betting) (i|you)',
            'who (would|will) win (us|between us|you or me)',
            'arm wrestl',
            '(you are|i am) (stronger|faster|better) than',
        },

        loud =
        {
            'Oh, you are on! Loser buys {drink}. One, two... hey, I said two!',
            'You? Beat me? Say that again when you have caught your breath, {player}.',
        },

        quiet =
        {
            'You may try. I will not even put down my bag.',
        },
    },

    {
        id    = 'boots',
        topic = 'naughty',
        first = true,
        asks  =
        {
            '(lick|kiss|clean|shine) my (boots|feet|shoes)',
            '(bow|kneel) (before|to|down)',
            '(peasant|servant|slave|minion)',
            '(obey|worship) me',
            'call me (master|lord|lady|king|queen|daddy|sir)',
        },

        loud =
        {
            'Of course, your highness! Right after you have carried my luggage across Qufim. Barefoot.',
        },

        quiet =
        {
            'I bow to nobody before breakfast.',
            'My knees only bend for treasure.',
        },
    },

    {
        id    = 'prank',
        topic = 'naughty',
        asks  =
        {
            '(stole|hid|took|prank|pranked|trick|tricked) (a |your |my |the )?(goblin|goblins|hat|boots|underwear|sword|guard)',
        },

        loud =
        {
            'You did not! And it did not smell? Tell me you washed your hands. {player}, tell me.',
        },

        quiet =
        {
            'I did not hear that. But well done.',
        },
    },

    {
        id    = 'flex',
        topic = 'naughty',
        asks  =
        {
            'i am (the )?(best|greatest|strongest|king|queen|god|a god|a legend|famous|amazing|awesome|number one)',
            '(i am|it is) the (famous |great |mighty |dread )?_ (lord|king|queen|emperor)',
            'fear me',
        },

        loud =
        {
            'All hail {player}! May I touch the hem of your very dusty cloak?',
            'Is that so? Then you pay for dinner, oh great one.',
        },

        quiet =
        {
            'Good. Then you go in first.',
        },
    },

    -- joke
    {
        id    = 'telljoke',
        topic = 'joke',
        first = true,
        run   = 'joke',
        asks  =
        {
            '(tell|know|have|got|give|hear|say) (me |us |you |a |an |any |another |some |one )*(joke|jokes|riddle|funny|pun)',
            '^(a )?(joke|riddle)',
            'make me laugh',
            'something funny',
            'another (one|joke)',
            'one more( joke)?$',
            '(know|got|tell) (another|one more|any more)',
            '(funniest|best) (emote|joke|story|thing)',
        },
    },

    {
        id    = 'riddleme',
        topic = 'joke',
        first = true,
        run   = 'riddle',
        asks  =
        {
            '(why|how) (did|do|does|was|is|are) (the|a|an) _ (cross|walk|sit|go|stand|jump|run|bring|take|carry|wear|eat|sleep|fall|throw|stop|late|sad|happy|always)',
            'what do you call (a|an|the)',
            'knock knock',
            'what has * (but|and) (can not|cannot|no|does not|never)',
            'how many _ does it take',
            'what (is the difference between|did the|goes|walks|gets|runs|comes)',
            'what is _ and _ and',
            '(i have|here is|got) a (joke|riddle)',
            'want to hear a (joke|riddle)',
            'did you hear (about|the one)',
            '(walks|walk) into a bar',
            'guess (what|who|again)?$',
        },
    },

    {
        id    = 'theirjoke',
        topic = 'joke',
        asks  =
        {
            '(there (are|is|were) (2|two|a|an|this) _ (in|who|that|walks)|one (says|turns)|(says|said) (to )?the (other|barman|bartender|horse))',
        },

        loud =
        {
            'Ha! Oh no. Oh, that one is terrible. I am going to tell everyone.',
        },

        quiet =
        {
            'I should not laugh at that. I did, though.',
        },
    },

    {
        id    = 'silly',
        topic = 'joke',
        asks  =
        {
            'i am (_ )*(years old and|made of|a (cheese|potato|chocobo|dragon|fish|tree|ghost|mandragora|rarab|moogle|tonberry|goblin))',
            '(moo|meow|woof|kupo|quack|beep|boop|kweh|banana|potato|cheese)( kupo| meow| moo)*$',
        },

        loud =
        {
            'I knew it! It is the way you stand. Well, {player}, I promise to treat you exactly the same. With a little more salt.',
        },

        quiet =
        {
            'I had my suspicions. Your secret is safe.',
        },
    },

    {
        id    = 'tease',
        topic = 'joke',
        asks  =
        {
            '(just |only )?(kidding|joking|teasing|messing with you|jk|just pulling)',
            '(got you|gotcha|made you look)',
            '^jk',
        },

        loud =
        {
            'You! I believed it for three whole seconds. I will get you back for that.',
        },

        quiet =
        {
            'I knew that. Mostly.',
        },
    },

    {
        id    = 'clumsy',
        topic = 'joke',
        asks  =
        {
            '(i|you) (fell|tripped|slipped|got lost|ran into|walked into)',
            '(coward|scaredy|chicken)$',
            '^coward',
        },

        loud =
        {
            'Ha! Brave people are in all the songs. The others are here and tell them.',
        },

        quiet =
        {
            'I call it planning ahead.',
        },

        why   = 'I like my legs. Both of them.',
    },

    -- wishes
    {
        id    = 'wishfly',
        topic = 'wishes',
        asks  =
        {
            '(i wish|wish) (i |we |you )?(could|can|had|were|was|would)',
            '^if only',
        },

        loud =
        {
            'Me too! And then what would you do first? Do not say laundry.',
            'That is a good wish. I will put it next to mine and see which one comes true first.',
        },

        quiet =
        {
            'A good wish. Keep it somewhere safe.',
            'I had that one once. Maybe I still do.',
        },

        back  = 'Mine? {dream}.',
    },

    {
        id    = 'ownhouse',
        topic = 'wishes',
        asks  =
        {
            '((some day|someday)|one day|one of these days|eventually) (i|we)',
            'i (want|hope|plan|would like|dream) to (be|have|own|become|get|open|live|see|travel|visit|hit|reach|make|buy|start|learn|find|finish)',
            'i am going to (be|own|open|become)',
            'my (dream|goal|wish|plan) is',
            '(i|we) hope',
        },

        loud =
        {
            'I like that. I can see you there already. Can I visit?',
            'Then you will! You have that look. And when it happens, I want to be told first.',
        },

        quiet =
        {
            'A good thing to walk towards. One step, then the next.',
            'Hold on to that. It makes long roads shorter.',
        },

        why   = 'Because people who want something keep walking when others sit down.',
        back  = 'Mine? {dream}.',
    },

    {
        id    = 'yourdream',
        topic = 'wishes',
        first = true,
        asks  =
        {
            '(what is|tell me|have you got|do you have) * (dream|dreams|goal|goals|ambition|wish|wishes|bucket list|biggest wish)',
            'what do you (want|wish|hope|dream)( for| of| to be)?( in life| from life| most)?$',
            'your (dream|goal|wish|bucket list)',
            '(3|three|one|a) (wishes|wish)',
            'if you (had|could have) * wish',
            'what would you wish',
        },

        loud =
        {
            '{dream}! There, I said it out loud.',
        },

        quiet =
        {
            '{dream}.',
        },

        why   = '{dreamWhy}.',
        more  = '{dreamWhy}. I put a little gil aside for it every week. So far it is enough for the door handle.',
        back  = 'And yours? Tell me, and I will keep it safe.',
        no    = 'Not yet. But I am closer than last year.',
    },

    {
        id    = 'fearask',
        topic = 'wishes',
        first = true,
        asks  =
        {
            'what (are|do) you (afraid|scared|fear)',
            '(afraid|scared) of',
            'your (biggest |worst |greatest )?(fear|nightmare)',
            'do you (fear|get scared)',
            'what scares you',
        },

        loud =
        {
            '{fear}! Do not laugh.',
        },

        quiet =
        {
            '{fear}.',
        },

        why   = '{fearWhy}.',
        back  = 'What about you? Everybody has one.',
    },

    {
        id    = 'regret',
        topic = 'wishes',
        asks  =
        {
            '(any )?(regrets|regret)',
            '(do|did) you (ever )?regret',
            '(if you could|would you) (go back|change|undo|do it again)',
            '(start over|starting over|start again)',
        },

        loud =
        {
            'A few. Mostly things I did not say. So I say them now: I am glad I met you.',
        },

        quiet =
        {
            'The things I did not do. Never the other ones.',
        },

        why   = 'A mistake makes a story at least. A missed chance makes nothing.',
    },

    {
        id    = 'startover',
        topic = 'wishes',
        asks  =
        {
            '(i want|want|wish|going) to (start over|disappear|run away|leave everything|escape|get away)',
            '(my|(an|a)) escape',
            'nobody knows me',
        },

        loud =
        {
            'Sometimes a new road helps. And sometimes you take yourself along, so be kind to that one. What would you leave behind first?',
        },

        quiet =
        {
            'I did that once. It works, if you walk towards something and not only away.',
        },
    },

    {
        id    = 'rich',
        topic = 'wishes',
        first = true,
        asks  =
        {
            '(if|what) (you|i|we) (were|was|had|won|have|are) * (rich|million|gil|money)',
            '(a|one|10|ten|hundred) million',
            '(still adventure|stop adventuring|adventure) if',
        },

        loud =
        {
            'I would buy a house with a big kitchen, feed everyone in the street, and then go adventuring anyway. With better boots.',
        },

        quiet =
        {
            'I would pay some debts, and fix a roof. Then I would be right back here.',
        },

        why   = 'Money buys the boots. It does not walk for you.',
        back  = 'And you? What would you buy first?',
    },

    {
        id    = 'peace',
        topic = 'wishes',
        asks  =
        {
            '(what if|imagine|wish) * (beastmen|orcs|yagudo|quadav|goblins|war|fighting) * (stop|stopped|peace|friends|over|end|gone)',
            '(world )?peace',
            '(end|stop) (the|this|all) (war|fighting)',
            'will (the|there) (war|ever|be)',
        },

        loud =
        {
            'Then half of us would be out of work, and I would dance in the street. Somebody has to go first, and nobody dares. Maybe we teach the children better.',
        },

        quiet =
        {
            'I think about it. We would have to forgive a lot. So would they.',
        },

        why   = 'They have children too. I saw them once, before they saw me.',
    },

    {
        id    = 'superpower',
        topic = 'wishes',
        asks  =
        {
            '(if you could|would you want to|wish you could) (fly|be invisible|read minds|teleport|have any|have a)',
            'what would you (do|be|want|choose|pick|change) (if|for)',
        },

        loud =
        {
            'Fly! Without a doubt. I would be late for everything and not care at all.',
        },

        quiet =
        {
            'Talk to animals. I have some questions for the crabs.',
        },
    },

    -- food
    {
        id    = 'favfood',
        topic = 'food',
        first = true,
        asks  =
        {
            '(your )?favourite (food|dish|meal|snack|dessert|cake|fruit)',
            'what (food|dish) do you (like|love)',
            'what do you (like|love) to eat',
            'what would you (like|want) to eat',
        },

        loud =
        {
            '{food}! I could eat it three times a day. I have. Twice.',
        },

        quiet =
        {
            '{food}. Warm, if possible.',
        },

        why   = 'It tastes of home. And nobody can be sad with a full mouth.',
        back  = 'You have not told me yours!',
    },

    {
        id    = 'eating',
        topic = 'food',
        first = true,
        asks  =
        {
            'what are you (eating|drinking|cooking|having)',
            '(have you|did you) (eaten|eat|have (lunch|dinner|breakfast))',
            'are you hungry',
            'what is for (dinner|lunch|breakfast)',
        },

        loud =
        {
            '{food2}, and no, you may not have the last bite. All right. Half of the last bite.',
        },

        quiet =
        {
            '{food2}. It is not hot any more, but it is good.',
        },

        back  = 'Yes, and I was good about it: I chewed.',
    },

    {
        id    = 'dinner',
        topic = 'food',
        first = true,
        asks  =
        {
            'what (should|shall|do|can) (i|we) (have|eat|cook|make) for (dinner|lunch|breakfast|supper)',
            '(i am|so|really|getting|am) (so |really |very |a bit )?(hungry|starving|thirsty)',
            'dinner ideas',
        },

        loud =
        {
            '{food}! Or {food2}, if you have that in the house. Never cook angry, never shop hungry.',
        },

        quiet =
        {
            '{food2}. It is simple, and it never lets you down.',
        },

        why   = 'It fills you up, and it forgives mistakes.',
        more  = 'A little butter, a little patience, and do not walk away from the pan. That is where everybody fails.',
        no    = 'Then {food2}. I do not give up on people\'s dinners.',
    },

    {
        id    = 'share',
        topic = 'food',
        first = true,
        trust = 1,
        asks  =
        {
            '(got|have|any|share|want|give me|can i have|can i share) (any |some |a |your |my )*(snack|snacks|food|bread|campfire|fire|bite|cookie|cake|drink|water|apple)',
            '(want|would you like) (some|a bite|to eat)',
            '(eat|lunch|dinner) (with me|together)',
            'cook (for|with) me',
        },

        loud =
        {
            'Always! Sit. Here, half of my {food2}. Do not look at it too closely.',
            'Take what you like. Food tastes better when there are two of you.',
        },

        quiet =
        {
            'Sit down. There is enough.',
            'Here. Eat slowly.',
        },
    },

    {
        id    = 'worstfood',
        topic = 'food',
        first = true,
        run   = 'oddfood',
        asks  =
        {
            '(worst|hate|disgusting|gross|nasty) (food|dish|thing you ate|eat)',
            'food you (hate|do not like)',
            '(would you|ever|do you) eat (a |an |any )?(mandragora|worm|worms|slime|rarab|bug|bugs|insects|goblin|chocobo|sheep|(rocks|rock)|crawler|bee|bees|crab)',
        },
    },

    {
        id    = 'tarufood',
        topic = 'food',
        first = true,
        run   = 'kinfood',
        asks  =
        {
            '(what|do|does) (do |does )?(the )?(tarutaru|taru|tarus|galka|galkas|mithra|elvaan|goblins|orcs|yagudo|moogles|chocobos) (kids |children )?(eat|eating|drink|like to eat)',
        },
    },

    {
        id    = 'coffeetea',
        topic = 'food',
        asks  =
        {
            '(coffee|tea|juice|milk) (or|and|vs)',
            '(like|love|want|need|make|some|more) (some |a |a cup of )?(coffee|tea|cocoa|hot chocolate)',
            'favourite drink',
            'what do you (like to )?drink',
        },

        loud =
        {
            '{drink}, if you ask me. In a cup that is too big.',
        },

        quiet =
        {
            '{drink}. Hot or cold, I do not mind.',
        },

        why   = 'It was what we had at home when there was something to celebrate.',
        back  = 'And for me {drink}, please.',
    },

    {
        id    = 'badcook',
        topic = 'food',
        asks  =
        {
            '(your|my) cooking',
            '(you|i) (can not|cannot|can) cook',
            'can you cook',
            '(did you|have you) (cook|cooked|bake|baked)',
            'you (burnt|burned)',
            '(are you|you are) (a )?(good|bad|great|terrible) cook',
        },

        loud =
        {
            'One time! One time it was a little poisonous. You lived. It was character building.',
        },

        quiet =
        {
            'I can cook four things. Three of them are soup.',
        },

        why   = 'I get distracted. Something interesting always happens exactly when the pan is hot.',
    },

    {
        id    = 'foodadvice',
        topic = 'food',
        first = true,
        run   = 'foodadvice',
        asks  =
        {
            '(what|which) * (food|eat|dish|meal) * (for|as|give|gives|boost|help|best|good|use|cheap)',
            '(food|eat|dish|meal|something) * (for|as|with|give|gives|boost|help) (a |an |my |the )?(acc|accuracy|attack|str|defense|defence|tank|tanking|mage|magic|mp|hp|dd|melee|healer|damage|job|warrior|monk|thief|paladin|ranger|samurai|bard|leveling|level|exp)',
            '(good|best|cheap|useful) (food|foods)',
            '(sushi|meat|pie) (or|vs|for)',
            'does food',
            'food (last|wear|stay|buff|matter)',
            '(should|what do) i eat',
            'worth eating',
        },
    },

    {
        id    = 'recipe',
        topic = 'food',
        run   = 'facts',
        asks  =
        {
            '(recipe|how (do|to|can) (i |you |we )?(make|cook|bake)) * (juice|pie|soup|stew|bread|cake|cookie|sushi|food)',
        },
    },

    -- craft
    {
        id    = 'craftlike',
        topic = 'craft',
        first = true,
        asks  =
        {
            '(do you )?(enjoy|like|love|hate) (making|craft|crafting|cooking|smithing|fishing|sewing|your craft)',
            '(making|crafting|craft) (stuff|things)? (fun|boring|or is it)',
            'why do you craft',
            'what (do you|can you) craft',
            'your craft',
        },

        loud =
        {
            'I do {craft}. At first for the money. Now because it is the one thing in my life that holds still while I hit it.',
        },

        quiet =
        {
            '{craft}. My hands like it. My head gets quiet.',
        },

        why   = 'You start with a heap of nothing, and then there is a thing in the world that was not there before.',
    },

    {
        id    = 'craftwhich',
        topic = 'craft',
        first = true,
        run   = 'whichcraft',
        asks  =
        {
            '(what|which) craft (should|is|do|would|makes|earns|pays)',
            '(best|easiest|cheapest|most profitable) craft',
            '(start|begin|learn) (a |with a )?craft',
            'craft * (money|gil|profit|rich|newbie|beginner|first)',
        },
    },

    {
        id    = 'craftfor',
        topic = 'craft',
        first = true,
        run   = 'craftfor',
        asks  =
        {
            '(what|whats) (is )?(woodworking|smithing|goldsmithing|clothcraft|leathercraft|bonecraft|alchemy|cooking|fishing)( even)? (for|good for|about|used for|do)',
            '(is|are) (woodworking|smithing|goldsmithing|clothcraft|leathercraft|bonecraft|alchemy|cooking|fishing) (good|worth|useful|any good|profitable)',
            '(point|use) of (woodworking|smithing|goldsmithing|clothcraft|leathercraft|bonecraft|alchemy|cooking|fishing)',
        },
    },

    {
        id    = 'craftfail',
        topic = 'craft',
        first = true,
        run   = 'craftfail',
        asks  =
        {
            '(my |why |always |keep |kept )*(synth|synths|synthesis|craft|crafts|crafting) (always |(keeps|keep) |just |never |)?(fail|fails|failed|failing|broke|break|breaks|worked|works)',
            '(broke|failed|lost) (my|a|the|another|every) (synth|craft|crystal|mats|materials)',
            '(failed|broke) again',
        },
    },

    {
        id    = 'madethis',
        topic = 'craft',
        first = true,
        trust = 1,
        asks  =
        {
            '(look )?i (made|crafted|cooked|built|forged|sewed|fished|caught) (this|it|that|a|an|my|something|these)',
            '(made|crafted) (it |this )?(myself|by myself)',
            '(my )?first (hq|synth|craft)',
            'i got (a|an) hq',
            'high quality',
        },

        loud =
        {
            'You made that yourself? Turn it around, let me see the other side. {player}, that is lovely work!',
            'Show me! Oh, I would pay for that. Not much, but that is my purse, not your work.',
        },

        quiet =
        {
            'Clean work. Your hands are learning.',
            'I see no crooked seam. Well done.',
        },
    },

    {
        id    = 'craftpoor',
        topic = 'craft',
        first = true,
        asks  =
        {
            '(now i am|i am|made me|so) (broke|poor)',
            '(spent|wasted|put|sank|lost) (all|everything|too much|my)( my)? (gil|money|into|on)',
            'no (gil|money) (left)?',
            '(everything|all my gil) (into|on)',
        },

        loud =
        {
            'Oh, I know that road. It starts with "just one more synth". Sell what you make under your level, and let the beastmen pay for the crystals.',
        },

        quiet =
        {
            'Everyone who crafts is poor first. It turns around when people need what you can make.',
        },

        why   = 'The low levels cost and the high ones earn. Nobody tells you how long the middle is.',
    },

    {
        id    = 'stink',
        topic = 'craft',
        asks  =
        {
            '(bonecraft|leathercraft|alchemy|fishing|tanning|leather|bones|fish|cooking|smithing) (stinks|smells|reeks|is smelly|stink|smell)',
            'the smell of',
        },

        loud =
        {
            'Ha! Put a little mint under your nose. Everyone in the guild does it. They only do not tell the new ones.',
        },

        quiet =
        {
            'You stop noticing after a week. Other people do not.',
        },
    },

    {
        id    = 'fishing',
        topic = 'craft',
        first = true,
        run   = 'fishing',
        asks  =
        {
            'fishing (is|sucks|bores|takes)',
            '(go|going|went|come|like|love|hate|let us go|want to go|wanna go) fishing',
            '(your )?favourite fishing (spot|place)',
            'good (place|spot) (to|for) fish',
            '(change my mind|catch (any|a) )',
        },
    },

    {
        id    = 'crystals',
        topic = 'craft',
        asks  =
        {
            '((crystals|crystal)|(clusters|cluster)) (worth|or (just )?buy|price|cheap|expensive)',
            '(farm|farming|buy|buying) (fire |ice |wind |earth |lightning |water |light |dark )?(crystals|crystal)',
            '(where|how) * (crystals|crystal)',
        },

        loud =
        {
            'If you hunt anyway, pick them up, they stack nicely: cast Signet at a guard first, or they will not drop. If you have a full purse and no time, buy. I farm them, I like the quiet.',
        },

        quiet =
        {
            'Get Signet from a guard of your nation, then hunt things that give you experience. The crystals come by themselves.',
        },

        why   = 'You level at the same time. Two birds, one sword.',
    },

    {
        id    = 'guildgear',
        topic = 'craft',
        asks  =
        {
            'guild (apron|gear|points|stuff|items|rank|test|shop|key)',
            '(worth|get|buy) (getting )?(a |the )?(guild|apron|guild apron)',
        },

        loud =
        {
            'The apron helps a little with your craft, and it keeps your good clothes clean. If it is your main craft, do it. You pay with guild points, one delivery a day.',
        },

        quiet =
        {
            'For your main craft, yes. Bring the guild the item of the day, every day, and it pays itself.',
        },
    },

    {
        id    = 'materials',
        topic = 'craft',
        run   = 'facts',
        asks  =
        {
            '(bring|have|got|give you) (the )?(mats|materials|ingredients)',
            '(make|craft|synth) me (a|an|some|something)',
            'can you (make|craft|synth|repair|fix|sew|cook)',
        },
    },

    -- gear
    {
        id    = 'wearparty',
        topic = 'gear',
        first = true,
        asks  =
        {
            'what (would|do|should) (you|i) wear (to|for|at|on) (a |the )?(party|wedding|date|ball|festival|dance|dinner)',
            '(dressing|dress) up',
        },

        loud =
        {
            'The dress, no doubt. And flat shoes, because something always attacks at weddings.',
        },

        quiet =
        {
            'Something clean. I own one thing like that.',
        },

        back  = 'You? Clean boots and that smile. That is enough.',
    },

    {
        id    = 'looksstats',
        topic = 'gear',
        first = true,
        run   = 'looks',
        asks  =
        {
            '(ugly|(looks|look)|pretty|fashion|style|appearance) * (stats|better|matter|important|over)',
            '(stats|better stats) * ((looks|look)|ugly|pretty|style)',
            'wear something ugly',
            '(do you care|care) (about|how) (you |your )?(look|looks|fashion|clothes)',
            'so stats',
        },
    },

    {
        id    = 'whichcolour',
        topic = 'gear',
        first = true,
        run   = 'suits',
        asks  =
        {
            '(red|blue|black|white|green|pink|purple|yellow|gold|silver|brown|grey|orange|dark|light) or (red|blue|black|white|green|pink|purple|yellow|gold|silver|brown|grey|orange|dark|light)',
            '((suits|suit)|(looks|look) (better|good|best)) (me|on me)',
            '(how|what) do i look',
            '(do|does) (i|this|it|my _) look (good|ok|nice|bad|stupid|cool|better|silly)',
            'like my (new )?(outfit|dress|(armour|armor)|hat|look|sword|gear|hair)',
            'what do you think of (my|this) (outfit|dress|(armour|armor)|hat|look|sword|gear|hair)',
        },
    },

    {
        id    = 'howmuch',
        topic = 'gear',
        first = true,
        run   = 'mygear',
        asks  =
        {
            'how much (did|was|is|does|for) (you |u |your |that |this |the |it )*(pay|cost|(armour|armor)|sword|gear|helmet|dress|weapon|paid)',
            '(what|how much) did you (pay|spend)',
            'where did you (get|find|buy) (your|that|this) (sword|weapon|(armour|armor)|shield|gear|axe|staff|bow)',
        },
    },

    {
        id    = 'borrow',
        topic = 'gear',
        first = true,
        asks  =
        {
            '(borrow|lend me|have|try|hold|see|trade) (me )?your (sword|weapon|axe|(armour|armor)|shield|bow|gear|staff|helmet|ring|gun|dagger|spear)',
            '(give|lend) me (your|a) (sword|weapon|gear|(armour|armor))',
        },

        loud =
        {
            'My {weapon}? It sleeps next to me! You may hold it. One minute. With both hands.',
        },

        quiet =
        {
            'You may look at it. It does not like strangers.',
        },

        why   = 'We have been through a lot, that thing and I.',
    },

    {
        id    = 'dreamweapon',
        topic = 'gear',
        first = true,
        run   = 'dreamweapon',
        asks  =
        {
            '(any weapon|dream weapon|favourite (weapon|sword|(armour|armor)|gear|item)|weapon in the world)',
            'best (thing|item|loot|drop) you (have|ever|got|found)',
        },
    },

    {
        id    = 'soldbyaccident',
        topic = 'gear',
        first = true,
        asks  =
        {
            '(sold|dropped|deleted|threw away|lost|npced|broke|forgot) (my|the|it|a) (_ )*(by accident|accident|by mistake|on accident|accidentally)',
            'accidentally (sold|dropped|deleted|threw)',
            'kill me( now)?$',
            'i am (so )?(dumb|stupid|an idiot)',
        },

        loud =
        {
            'Oh no. Oh, {player}. No! Breathe. It is a thing, and things can be found again. We will get you another one, I will help.',
        },

        quiet =
        {
            'That hurts. I once sold my wedding ring to a shop. It was not even mine.',
        },

        why   = 'Tired hands. It happens to the careful ones too.',
    },

    {
        id    = 'levelbuy',
        topic = 'gear',
        asks  =
        {
            'first thing you (buy|do|get) (when|after)',
            'what do you (buy|do) (when|after) (you )?(level|ding)',
        },

        loud =
        {
            'A weapon, always the weapon first! Then something for the head, because I like mine.',
        },

        quiet =
        {
            'Weapon. Then food. Then I look at what hurts the most.',
        },

        why   = 'Dead things do not hit back.',
    },

    {
        id    = 'underdressed',
        topic = 'gear',
        first = true,
        run   = 'gearcheck',
        asks  =
        {
            'my ((armour|armor)|gear|weapon|sword|stuff|equipment) is (all )?(lvl|level|old|bad|crap|trash|terrible|shit|ok|good)',
            '(am i|will i|are we) (going to|gonna) (die|survive|make it)',
            'is my (gear|(armour|armor)|weapon) (ok|okay|good|bad|enough)',
            '(rate|check|look at) my (gear|(armour|armor))',
            '(under|over)(geared|dressed)',
        },
    },

    {
        id    = 'element',
        topic = 'gear',
        run   = 'resist',
        asks  =
        {
            '(wear|gear|resist|protect|anything) * (against|vs|resist) (fire|ice|blizzaga|thunder|stone|aero|water|spells|magic|sleep|poison|paralyze|silence|blizzard|firaga|thundaga)',
        },
    },

    {
        id    = 'ammo',
        topic = 'gear',
        first = true,
        run   = 'ammo',
        asks  =
        {
            '(what|which) (ammo|arrows|bolts|bullets|arrow|bullet) (are|do|should|is)',
            '(ammo|arrows|bolts|bullets) (for|are you|do you)',
        },
    },

    -- travel
    {
        id    = 'beenthere',
        topic = 'travel',
        first = true,
        run   = 'beenthere',
        asks  =
        {
            '(have you|did you|you) (ever )?(been|gone|travel|travelled|traveled|visited|visit|seen|fished|go) (to|in|on|the)',
            '(ever been|you ever been) (to|on|in)',
            '^been to',
        },
    },

    {
        id    = 'worthvisit',
        topic = 'travel',
        first = true,
        run   = 'placetalk',
        asks  =
        {
            '(is|are) _( _)? (worth|nice|pretty|beautiful|dangerous|scary|safe|fun|boring|far)( visiting| going| seeing| it| to visit| to go| there| away)*$',
            '(what is|how is) _( _)? like',
            'tell me about ',
        },
    },

    {
        id    = 'hatewalk',
        topic = 'travel',
        first = true,
        asks  =
        {
            '(hate|tired of|sick of) (running|walking|(travelling|traveling)|the walk)',
            '(takes|taking) forever',
            '(so|too) far',
            '(long|far) (way|walk|run|away)',
            '(are we|we) there yet',
            'my feet',
            'legs hurt',
        },

        loud =
        {
            'Are we there yet? Ha. At level 20 you get a chocobo licence in Jeuno, and your feet will write me a thank you letter.',
            'Tell me a story, then! It makes it half as long. Or ask me for a faster way, I know most of them.',
        },

        quiet =
        {
            'A chocobo helps. Home points help more. Touch every one you see.',
        },
    },

    {
        id    = 'fountain',
        topic = 'travel',
        asks  =
        {
            '(at|by|near) the (fountain|gate|auction house|ah|bridge|port|dock|moghouse|mog house|inn|guild|cathedral|tree|lighthouse)$',
        },

        loud =
        {
            'At your side in no time! If I am late, I got lost. If I am very late, I found food.',
        },

        quiet =
        {
            'I will find you.',
        },
    },

    {
        id    = 'pirates',
        topic = 'travel',
        asks  =
        {
            '((pirates|pirate)|see the (sea|pirates)|on the (ferry|boat|ship|airship))',
            'seasick',
            '(like|hate|afraid of) (flying|sailing|boats|ships|airships)',
        },

        loud =
        {
            'Pirates! I hid behind a barrel, and the barrel was full of fish. I smelled for a week, but I am alive.',
        },

        quiet =
        {
            'I saw them once. They saw me too. I was faster below deck.',
        },

        why   = 'I can not swim very well. That makes you polite at sea.',
        more  = 'The captain just kept steering. As if it was Tuesday and it rained a little. I still think about that man.',
        back  = 'And you would have done better? All right. You probably would.',
    },

    {
        id    = 'teleme',
        topic = 'travel',
        first = true,
        run   = 'teleme',
        asks  =
        {
            '(tele|teleport|warp|take|bring) me',
            'can you (tele|teleport|warp)',
            '(port|tele|warp) (to|please)',
        },
    },

    {
        id    = 'past',
        topic = 'travel',
        first = true,
        run   = 'sneaky',
        asks  =
        {
            '(past|by|around|avoid|sneak|run) (the |all |these |those )?(mobs|monsters|enemies|bats|beetles|goblins|orcs|aggro)',
            '(how|without) (to |do i |can i )?(avoid|not|get) (aggro|dying|die|killed|attacked)',
            'without (dying|aggro|getting)',
        },
    },

    {
        id    = 'howlong',
        topic = 'travel',
        first = true,
        run   = 'howlong',
        asks  =
        {
            'how (long|far) (is|does|to|until|till|from|will|away)',
        },
    },

    {
        id    = 'dangerous',
        topic = 'travel',
        first = true,
        run   = 'danger',
        asks  =
        {
            '(is it|is that|is there|will it be|are there) (dangerous|safe|scary|hard|difficult|far|any monsters|any danger|monsters there|risky)',
            'any (monsters|danger|enemies|aggro)$',
        },
    },

    {
        id    = 'gettogether',
        topic = 'travel',
        first = true,
        run   = 'comealong',
        asks  =
        {
            '(will|can|could|would|want to|wanna|do you want to) (you |we )?(come|go|join|travel|do it|do that|do this) (with me|together|along|too|with us)',
            '(need|want) (a hand|help|company|some help|a friend)$',
            'need a hand',
        },
    },

    {
        id    = 'when',
        topic = 'travel',
        asks  =
        {
            '^(ok |okay |yay |so |and )*(when|when then|what time|where|where then)( do we go| exactly| is that| shall we)?$',
        },

        loud =
        {
            'Now! I packed already. I am always packed.',
        },

        quiet =
        {
            'Whenever you are ready. I am.',
        },
    },

    -- quest
    {
        id    = 'workingon',
        topic = 'quest',
        first = true,
        run   = 'doing',
        asks  =
        {
            'what are you (working on|up to|doing|busy with)( right now| now| today| these days| tonight)?',
            'what (have you been|did you get|did you) (up to|do today|doing|do yesterday)',
            '(any|what is the|whats) (news|new|happening|going on)',
            '(how was|did you have) your day',
            'what is your plan',
            'plans (for )?(today|tonight|tomorrow)',
        },
    },

    {
        id    = 'gotit',
        topic = 'quest',
        first = true,
        run   = 'didit',
        asks  =
        {
            '(did you|have you) (ever )?(get|got|find|finish|finished|do|done|complete|completed|beat|beaten|clear|cleared|kill|killed|try|tried|solo) (the|it|that|this|a|any|all|your|maat|promyvion|sky|sea|dynamis|cop|zilart|rhapsod|shadow|subjob|rank)',
        },
    },

    {
        id    = 'subjobhow',
        topic = 'quest',
        asks  =
        {
            'ever (done|did|do|got) * (subjob|sub job|support job)',
            '(hard|difficult) * (subjob|sub job|support job)',
            '(was|is) (it|that) (hard|difficult|fun|long|easy|worth it|good|scary)',
            'which (item|one|part) (took|was|is) (the )?(longest|hardest|worst|best|easiest)',
            '(how long|how many times) did (it|you)',
        },

        loud =
        {
            'Hard enough that I swore, and easy enough that I am still here to tell you. The waiting is the worst part. The rest is just walking and hitting.',
        },

        quiet =
        {
            'It took patience. And two attempts that I do not talk about.',
        },

        why   = 'Because luck decides, and luck has no manners.',
        more  = 'I had everything except the last piece, and for two days nothing dropped. I started to greet the monsters by name.',
        back  = 'And you? I bet yours went smoother.',
    },

    {
        id    = 'seals',
        topic = 'quest',
        first = true,
        run   = 'seals',
        asks  =
        {
            '(beastmen|beastmens|beastman|kindred|kindreds) (seal|seals|crest|crests)',
            'what * (with|are) * (seal|seals)',
            '(beastmen|beastmens|beastman|beastmans|kindred|kindreds|kindreds|kindredss) (seals|seal)',
            '(what|where) * seals',
            'bcnm',
            'burning circle',
            '(battlefield|battlefields|orb|orbs) (night|run|tonight|for|with)',
        },
    },

    {
        id    = 'star',
        topic = 'quest',
        asks  =
        {
            '(star onion|onion (kid|brigade|thing)|that (npc|kid|guy|girl|lady|old man)|where did * (go|npc))',
        },

        loud =
        {
            'The Star Onion children? You find them running around in Port Windurst, plotting great deeds. Do not tell them they are small.',
        },

        quiet =
        {
            'If it is the Star Onion Brigade you mean: Port Windurst.',
        },
    },

    {
        id    = 'gobbie',
        topic = 'quest',
        first = true,
        asks  =
        {
            '(gobbie bag|gobbiebag|gobie bag|gobiebag|goblin bag)',
            '(bigger|more) (bag|inventory|space)',
            '(bag|inventory) (is )?(full|space|slots)',
        },

        loud =
        {
            'The Gobbiebag! Every piece of it, yes, goblins are picky. Look at the auction house first before you farm it all. Your back will thank you.',
        },

        quiet =
        {
            'All of it, I am afraid. It is worth it. You will never have enough room, but you will have more.',
        },
    },

    {
        id    = 'license',
        topic = 'quest',
        first = true,
        run   = 'license',
        asks  =
        {
            '(chocobo )?(license|licence)',
            '(get|ride|rent|own|have) (a |my |your |(an|a) own )?chocobo',
            'ride chocobos',
        },
    },

    {
        id    = 'dragonhelp',
        topic = 'quest',
        first = true,
        run   = 'fighthelp',
        asks  =
        {
            '(help|helping) (me )?(kill|fight|beat|with) (a |the |this )?(dragon|boss|nm|monster|maat|lord|tiger|crab|orc|goblin)',
            '(i |keep |kept |we )*(dying|losing|wiping|stuck) (in|at|on|to|against|with)',
            '(tank|healer|heal|dd) for',
            '(need|looking for|lf|lfm|lfg) (a |an |some |1 |one )*(tank|healer|party|group|help|member|whm|brd|rdm|pld|nin|war|dd|people)',
        },
    },

    {
        id    = 'airship',
        topic = 'quest',
        trust = 1,
        asks  =
        {
            'airship pass',
            '(got|have) (my |the |a )?(airship|rank #|rank|key item|subjob|sub job|license|licence)',
        },

        loud =
        {
            'You did it! {player}, that changes everything. The whole map just got smaller. Where are we going first?',
        },

        quiet =
        {
            'Well earned. Remember this day. After this you never walk quite that far again.',
        },
    },

    {
        id    = 'rank',
        topic = 'quest',
        run   = 'nation',
        asks  =
        {
            '(your|what|which) (rank|nation|country)( are you| do you| is)?',
            '(serve|serving|fight for|loyal to|signet)',
            'which nation',
        },
    },

    -- smalltalk
    {
        id    = 'lastsaid',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            'what were we (saying|talking about|doing)',
            'where were we',
            'where was i',
            'what was i saying',
            '^anyway$',
            '^so anyway',
        },

        loud =
        {
            'I was telling you something very clever, and you laughed in the wrong place. Start anywhere!',
        },

        quiet =
        {
            'I lost the thread, too. Start anywhere.',
        },
    },

    {
        id    = 'secretsafe',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(dont|do not) tell (my|the|any|them|him|her|anyone|anybody)',
            'keep (it|this) (a )?secret',
            'between (you and me|us)',
            'our secret',
        },

        loud =
        {
            'My mouth is a locked chest. Nobody has the key, not even me.',
        },

        quiet =
        {
            'Who would I tell? It stays here.',
        },

        why   = 'A secret is worth nothing when two people sell it.',
    },

    {
        id    = 'hearme',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(can|do) you hear me',
            '^(you|are you) there$',
            'anyone (here|there|home)',
            '^(test|testing)( test)*$',
            '^(hello )+hello$',
            'are you (awake|listening|ignoring me)',
            'why (are|do) you (not )?(answer|ignor)',
            'answer me',
        },

        loud =
        {
            'Loud and clear! I was thinking. It happens.',
        },

        quiet =
        {
            'I am here. I am listening.',
        },

        yes   = 'Good. Then let us hear it!',
    },

    {
        id    = 'goodluck',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(good|best of) luck',
            '^gl( hf)?$',
            'have fun',
            'wish me luck',
            'take care',
            'be (safe|careful)',
            'stay safe',
            'watch out',
        },

        loud =
        {
            'And you! Come back in one piece, all the pieces are useful.',
        },

        quiet =
        {
            'You too, {player}. Watch your back.',
        },

        back  = 'Me? I have luck in every pocket. And a bandage.',
    },

    {
        id    = 'newyear',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(happy|merry) (new year|christmas|xmas|holidays|easter|halloween|valentine|valentines|starlight)',
            'trick or treat',
        },

        loud =
        {
            'And to you, {player}! I hope it is warm where you are, and that somebody made too much food.',
        },

        quiet =
        {
            'The same to you. Have a good one.',
        },

        back  = 'I got a pair of dry socks. I nearly cried.',
    },

    {
        id    = 'whatsnew',
        topic = 'smalltalk',
        first = true,
        run   = 'doing',
        asks  =
        {
            'what is new',
            'any (news|gossip|rumors|rumours)',
            'anything new',
            'what did i miss',
            'what have you been (doing|up to)',
            'heard anything',
            'tell me (the |some )?(news|gossip)',
        },
    },

    {
        id    = 'gg',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '^(gg|ggs|good game|good fight|good run|well played|wp|nice (fight|run|exp|pull|work|job))( all| everyone| guys)?$',
        },

        loud =
        {
            'That was a good one! Did you see my face when it fell over?',
        },

        quiet =
        {
            'Well fought.',
        },

        back  = 'You did most of it. I only looked good next to you.',
    },

    {
        id    = 'wait',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '^(wait|hold on|hang on|one (sec|second|moment|minute)|just a (sec|second|moment|minute)|gimme a (sec|second|minute)|hmm|hm|uh|um|er|let me think)( wait| please| a (sec|second|moment))*$',
        },

        loud =
        {
            'Take your time. I will count clouds.',
        },

        quiet =
        {
            'No hurry.',
        },
    },

    {
        id    = 'meanit',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(it is|was|that is|that was) a compliment',
            'i meant (it )?(wise|nice|well|good|as)',
            'no (offens|offenc)e',
            'just (kidding|joking|teasing)',
            'i am (kidding|joking|teasing)',
            '^jk',
        },

        loud =
        {
            'I know, I know! I was only making you sweat.',
        },

        quiet =
        {
            'I understood it like that. Thank you.',
        },
    },

    {
        id    = 'sayagain',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(i )?(do not|did not) (understand|get (it|that)|follow)',
            'what do you mean',
            '^(huh|what|sorry what|pardon|come again)$',
            'say that again',
            'you lost me',
            'makes no sense',
        },

        loud =
        {
            'Ha, sometimes I do not understand myself either! What I mean is: I like talking to you, and I know roads, gear and gossip.',
        },

        quiet =
        {
            'I said it badly. Ask me again in your own words.',
        },
    },

    {
        id    = 'lang',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(speak|know|talk) (english|japanese|french|german|spanish|chinese|another language)',
            'what language',
        },

        loud =
        {
            'A bit of everything, with an accent from {city}. And fluent Chocobo. Kweh.',
        },

        quiet =
        {
            'The common tongue. And enough goblin to buy a bag.',
        },
    },

    {
        id    = 'lol2',
        topic = 'smalltalk',
        first = true,
        trust = 1,
        asks  =
        {
            '^(you are|ur) (so |really |very |pretty )?(funny|hilarious)',
            'you crack me up',
            'you made me laugh',
            'made my day',
        },

        loud =
        {
            'Finally, somebody says it! Tell the others.',
        },

        quiet =
        {
            'I did not even try.',
        },
    },

    -- about_you
    {
        id    = 'aboutself',
        topic = 'about_you',
        first = true,
        asks  =
        {
            '(tell me|talk) (a bit |something |more )?about (yourself|you)',
            'who are you( really)?$',
            'introduce yourself',
            'what is your (story|deal)',
            'your life story',
        },

        loud =
        {
            'I am {name}, {people} from {city}. {hobby}, {food}, and trouble, in that order. And you?',
        },

        quiet =
        {
            '{name}. {people}, from {city}. {reason}. That is most of it.',
        },

        why   = 'You asked! Most people only want to know if I can heal.',
        more  = 'My family? {family}. And I like {colour}.',
    },

    {
        id    = 'goodat',
        topic = 'about_you',
        first = true,
        asks  =
        {
            'what are you (good|best|bad|worst|terrible) at',
            'your (talent|talents|strength|weakness|skills)',
            '(can|could) you (sing|swim|draw|juggle|whistle|read|write|ride)',
            'do you (sing|swim|draw|read|write|play)',
        },

        loud =
        {
            'I can carry a tune for about four steps, swim like a cat, and read a menu in three languages. Next question!',
        },

        quiet =
        {
            'A little. Do not ask me to show it.',
        },

        why   = 'I practise when nobody looks.',
        back  = 'Your talent? You get people to talk. I have noticed.',
    },

    {
        id    = 'annoys',
        topic = 'about_you',
        first = true,
        asks  =
        {
            'what (annoys|bothers|irritates|upsets) you',
            'pet peeve',
            'what do you hate',
            'what makes you (angry|mad)',
            'hate most',
        },

        loud =
        {
            'People who say "quick question" and then sit down! And {worst}.',
        },

        quiet =
        {
            'Noise in the morning. And {worst}.',
        },

        why   = 'Everybody needs one thing to shake a fist at.',
    },

    {
        id    = 'laughs',
        topic = 'about_you',
        first = true,
        asks  =
        {
            'what makes you (laugh|smile|happy)',
            'what do you (love|like) most',
            'happiest (moment|day|memory)',
            'best (day|memory|moment)',
        },

        loud =
        {
            'A full table, somebody telling a story wrong, and somebody else shouting "No, it was like this!". That is it. That is the best thing.',
        },

        quiet =
        {
            'Small things. {food2}, and someone who stays to talk.',
        },

        why   = 'You only notice how good it was when you wash the plates.',
    },

    {
        id    = 'scars',
        topic = 'about_you',
        first = true,
        asks  =
        {
            '(do|have|any|got) * (scar|scars|tattoo|tattoos)',
            'how did you get that scar',
        },

        loud =
        {
            'One, on my knee. I tell everyone it was a dragon. It was a garden gate.',
        },

        quiet =
        {
            'One. Ask me when we know each other better.',
        },

        why   = 'The gate won. Gates do.',
    },

    {
        id    = 'ways',
        topic = 'about_you',
        first = true,
        asks  =
        {
            '(are you|you) (strong|brave|smart|clever|shy|evil|nice|lazy|lucky|famous|popular|superstitious|religious|serious|romantic|ticklish|jealous|patient)( person)?$',
        },

        loud =
        {
            'On good days! On bad days I am just loud.',
        },

        quiet =
        {
            'More than I look. Less than I would like.',
        },

        why   = 'Ask my friends. They have a list.',
        back  = 'You? You are kinder than you let people see.',
    },

    {
        id    = 'lookingat',
        topic = 'about_you',
        first = true,
        asks  =
        {
            'what are you (looking|staring) at',
            'why are you (looking|staring)',
            'stop (staring|looking)',
            'are you (following|watching) me',
            'why are you following',
        },

        loud =
        {
            'You have something on your shoulder. No, the other one. No, it is gone. All right, I was just looking.',
        },

        quiet =
        {
            'Nothing. I was thinking, and you stood in the way of it.',
        },
    },

    {
        id    = 'inbag',
        topic = 'about_you',
        first = true,
        asks  =
        {
            '(what is|what do you have|whats) in your (bag|backpack|inventory|pocket|pockets|pouch)',
            'what do you carry',
        },

        loud =
        {
            'Rope, half a loaf of bread, three buttons of somebody else and a map that is wrong. Everything you need!',
        },

        quiet =
        {
            'Bread, bandages, a spare pair of socks. The socks are the important part.',
        },

        why   = 'One day somebody will ask me for a button, and then I will be a legend.',
    },

    {
        id    = 'taughtyou',
        topic = 'about_you',
        first = true,
        asks  =
        {
            'who (taught|trained) you',
            'your (teacher|mentor|master)',
            'where did you learn',
            'first (fight|battle|monster|kill|party)',
        },

        loud =
        {
            'My first fight was against a bee. I had a sword, and it still took all afternoon. Everything I know starts with that bee.',
        },

        quiet =
        {
            'An old soldier in {city}. They said I hold a weapon like a spoon. They were right.',
        },

        why   = 'Somebody patient has to be there at the start. I was lucky.',
    },

    {
        id    = 'earlier',
        topic = 'about_you',
        first = true,
        run   = 'doing',
        asks  =
        {
            '(what|how) (did you do|was your day|did you eat|have you done) *( today| yesterday)?$',
            'how was your (day|night|weekend|morning)',
            'did you (sleep well|eat)',
        },
    },

    {
        id    = 'school',
        topic = 'about_you',
        first = true,
        asks  =
        {
            '(did|do) you (go|went) to school',
            '(do|did) you (study|like school)',
            'favourite (number|book|song|animal|season|day)',
        },

        loud =
        {
            'I did go! I learned to read, to count, and to climb out of the window. All three still help.',
        },

        quiet =
        {
            'A little. The rest I learned on the road.',
        },
    },

    {
        id    = 'yourlove',
        topic = 'about_you',
        first = true,
        asks  =
        {
            '(have you|you) (ever )?been in love',
            '(ever|have you) (had|have) (a |your )?(crush|heart broken|broken heart)',
            'first (love|kiss)',
            'broken heart',
        },

        loud =
        {
            'Once! They had a laugh like a bell and could not cook at all. It did not last. The recipes were not to blame.',
        },

        quiet =
        {
            'Yes. It was long ago, and it was good. That is enough, is it not?',
        },

        why   = 'I learned that it does not kill you. It only feels like it.',
        back  = 'And you? You have that look.',
    },

    {
        id    = 'whatsub',
        topic = 'about_you',
        first = true,
        run   = 'subjob',
        asks  =
        {
            '(your|what|which) (sub|subjob|support job|support|sub job)( did you| do you| are you)',
            'what sub',
            '(pick|picked|chose|choose) * sub',
        },
    },

    {
        id    = 'remembername',
        topic = 'about_you',
        first = true,
        asks  =
        {
            '(what is|know|remember|forgot|say) my name',
            'who am i',
        },

        loud =
        {
            '{player}! Did you think I would forget? I have told people about you.',
        },

        quiet =
        {
            '{player}. I do not forget names that matter.',
        },
    },

    -- weather_time
    {
        id    = 'daylong',
        topic = 'weather_time',
        first = true,
        run   = 'clock',
        asks  =
        {
            'how long is a day',
            '(how does|how do) (the )?(time|days) work',
            'what day is (it|today)',
            'which day is it',
            'how many (hours|minutes) in',
        },
    },

    {
        id    = 'aurora',
        topic = 'weather_time',
        first = true,
        asks  =
        {
            '(aurora|auroras|northern lights|rainbow|rainbows|shooting star|falling star)',
        },

        loud =
        {
            'Quick, make a wish! Do not tell me, or it gets shy.',
        },

        quiet =
        {
            'Look at that. And people sit indoors.',
        },

        why   = 'I wish for the same thing every time. It has to work at some point.',
    },

    {
        id    = 'sunset',
        topic = 'weather_time',
        first = true,
        asks  =
        {
            '(sunset|sunrise|dawn|dusk|sun) (is|looks|look)? *(so )?(pretty|beautiful|nice|gorgeous|amazing)',
            '(pretty|beautiful|nice|gorgeous|love|look at|watch) (the |this |that |a )?(sunset|sunrise|sky|view|dawn)',
            'what a (view|sunset|sunrise|sky)',
        },

        loud =
        {
            'Stop walking for a moment. There. That colour does not exist anywhere else.',
        },

        quiet =
        {
            'It costs nothing, and nobody can farm it.',
        },

        why   = 'The best things come every evening, and we look at our boots.',
        yes   = 'See? You have an eye for it.',
    },

    {
        id    = 'fog',
        topic = 'weather_time',
        first = true,
        asks  =
        {
            '(fog|foggy|misty|mist)( everywhere| here| today)?$',
            'cannot see (a thing|anything|my hand)',
        },

        loud =
        {
            'Hold on to my belt! If you hear "kweh", that is not me.',
        },

        quiet =
        {
            'Keep talking, then I know where you are.',
        },
    },

    {
        id    = 'summer',
        topic = 'weather_time',
        first = true,
        asks  =
        {
            '(summer|winter|autumn|spring|fall) (is|was|starts|ends|here|finally|coming)',
            '(love|like|hate|miss) (the )?(summer|winter|autumn|spring)',
        },

        loud =
        {
            'You too? In winter I want summer, and in summer I want a cellar. I am impossible.',
        },

        quiet =
        {
            'Every season has one good smell. That is what I wait for.',
        },
    },

    -- life
    {
        id    = 'mysick',
        topic = 'life',
        first = true,
        trust = 1,
        asks  =
        {
            'i (am|feel|have|got|caught) (so |really |very |a |the )*(sick|ill|flu|cold|fever|headache|migraine|covid|stomach ache)',
            'i (broke|hurt|sprained|twisted) my',
            'my (back|head|tooth|knee|hand|stomach) (hurts|hurt|aches|is killing)',
        },

        loud =
        {
            'Oh no! Then what are you doing out here? Blanket, tea, bed. I will shout at you if I see you running.',
        },

        quiet =
        {
            'That does not sound good. Drink something warm and rest. The monsters can wait.',
        },

        more  = 'Did you drink enough? No? Go. I will stand here and look at you until you do.',
    },

    {
        id    = 'myschool',
        topic = 'life',
        first = true,
        asks  =
        {
            '(i have|doing|finish|finished|hate|got|my) (my |so much |too much )?(homework|school|classes|college|university|lectures|teacher|essay)',
            'back to school',
        },

        loud =
        {
            'Homework first, dragons later! I know, I am no fun. But the dragon will still be there, and it can not read.',
        },

        quiet =
        {
            'Learn it. Nobody can take that out of your bag.',
        },

        why   = 'I left school early, and I have been looking things up ever since.',
    },

    {
        id    = 'weekend',
        topic = 'life',
        first = true,
        asks  =
        {
            '(day off|days off|the weekend|its friday|it is friday|vacation|holiday|holidays|no work)( today| tomorrow| finally)?',
            'finally (friday|free|weekend)',
        },

        loud =
        {
            'Free time! The rarest drop of all. What do we do with it?',
        },

        quiet =
        {
            'Good. Do nothing for an hour first. It is an art.',
        },

        yes   = 'That is the spirit!',
    },

    {
        id    = 'moneyproblem',
        topic = 'life',
        first = true,
        trust = 1,
        asks  =
        {
            '(i am|so) broke( in real life| irl)?$',
            '(money|rent|bills) (is|are|problems|trouble|tight)',
            'cannot (pay|afford) (my|the) (rent|bills)',
        },

        loud =
        {
            'That kind of worry sits on your chest at night, I know. One bill at a time. And dinner with a friend costs nothing.',
        },

        quiet =
        {
            'I am sorry. I have been there. It passes more slowly than it came, but it passes.',
        },
    },

    {
        id    = 'aggrofrom',
        topic = 'life',
        first = true,
        asks  =
        {
            '(wife|husband|girlfriend|boyfriend|mom|mum|dad|boss|kid|kids|baby|cat|dog) (aggro|is calling|calls|calling|needs me|woke up|is awake|wants me|is mad|wants the)',
            '(dinner|food) is ready',
            'have to (cook|eat|walk the dog|feed|do the dishes|clean|sleep|work)',
        },

        loud =
        {
            'Go, go! That is the one monster that nobody survives making wait. I will be here.',
        },

        quiet =
        {
            'Go. Real people first.',
        },

        yes   = 'Off you go!',
    },

    {
        id    = 'newhere',
        topic = 'life',
        first = true,
        trust = 1,
        asks  =
        {
            'i (just )?(started|came back|returned|am back)( playing| to)?( this game| after| yesterday| today| last)',
            'first time playing',
            '(new|returning) player',
            'havent played (in|for)',
            'have not played (in|for)',
        },

        loud =
        {
            'Welcome! You picked a good day, and a good person to ask. Anything you want to know: gear, roads, quests, and who cooks well. Ask me "what should I do now" and I tell you where to begin.',
        },

        quiet =
        {
            'Welcome. It is a big world. Ask me "what should I do now" when you do not know where to go.',
        },
    },

    {
        id    = 'hungry',
        topic = 'life',
        first = true,
        asks  =
        {
            'i am (so |really |very |getting |kind of )?(hungry|starving)',
            'i need food',
            'i (just )?(ate|had) (lunch|dinner|breakfast|pizza|a|some)',
            'what (did you have|do you eat) for (breakfast|lunch|dinner)',
        },

        loud =
        {
            '{food2}, now, and I do not take no for an answer! You can not save the world on an empty stomach.',
        },

        quiet =
        {
            'Eat something. I had {food2} this morning, and it still keeps me friendly.',
        },

        yes   = 'Good. Now you look like a person again.',
    },

    {
        id    = 'insomnia',
        topic = 'life',
        first = true,
        asks  =
        {
            '(cannot|can not|could not|did not) sleep',
            'insomnia',
            'up all night',
            '(so )?late (here|for me)',
            'its (#|past|almost|already) *(am|midnight)',
            'it is (#|past|almost|already) *(am|midnight)',
        },

        loud =
        {
            'Then we are the last two awake, apart from the bats! Tell me something boring. I will be asleep first, and you will feel better.',
        },

        quiet =
        {
            'Lie down anyway. Close your eyes and count my excuses.',
        },
    },

    {
        id    = 'oldme',
        topic = 'life',
        first = true,
        asks  =
        {
            'i am (getting |so |too |feeling )?old$',
            'my age',
            'when i was (young|your age|a kid|little)',
            'feel (so )?old',
        },

        loud =
        {
            'Old? You still jump over puddles, I have seen it! Tell me what it was like.',
        },

        quiet =
        {
            'You have more stories than the rest of us. That is all it means.',
        },
    },

    {
        id    = 'petdied',
        topic = 'life',
        first = true,
        trust = 1,
        mood  = 'sad',
        asks  =
        {
            'my (dog|cat|pet|hamster|bird|horse|rabbit) (just )?(died|passed|is gone|is dying|ran away|is missing)',
            '(put|putting) my (dog|cat|pet) down',
        },

        loud =
        {
            'Oh, {player}. They were family, were they not? Tell me what they did when you came home. I want to know.',
        },

        quiet =
        {
            'I am so sorry. The house is too quiet now, I know. Tell me their name.',
        },

        more  = 'They had a good life, because they had you. That is not a small thing.',
    },

    -- player_feelings
    {
        id    = 'goodday',
        topic = 'player_feelings',
        first = true,
        trust = 1,
        asks  =
        {
            '(best|great|good|amazing|wonderful|perfect) day( ever| today)?$',
            'i am (so |really |very )?(happy|glad|excited|hyped|stoked|pumped)',
            '(feeling|feel) (great|good|amazing|awesome|happy)',
            'life is good',
        },

        loud =
        {
            'Look at you, you are glowing! Do not explain it. Or do! Explain everything!',
        },

        quiet =
        {
            'That is good to see. Keep a bit of it for a grey day.',
        },

        yes   = 'Then let us use it!',
    },

    {
        id    = 'embarrassed',
        topic = 'player_feelings',
        first = true,
        trust = 1,
        asks  =
        {
            '(so |really |how )?(embarrassing|embarrassed|awkward)',
            'i (wiped|killed) (the |my |our )?(party|group|team|everyone)',
            'i (messed|screwed|fucked) (it |this |that )?up',
            '(it is|was) (all )?my fault',
            'i (failed|lost|suck|am bad|am terrible|am useless)',
            'i am (such )?(a|an) (idiot|failure|noob|loser|mess)',
        },

        loud =
        {
            'Welcome to the club! I once trained half a beetle nest into a wedding. You live, people tell it for years, and then it is funny.',
        },

        quiet =
        {
            'Everybody you admire has done that. They only tell it later.',
        },

        more  = 'Get up, shake it off, and do it again with me next to you.',
    },

    {
        id    = 'scared',
        topic = 'player_feelings',
        first = true,
        asks  =
        {
            'i am (so |really |very |a bit |kind of )?(scared|afraid|terrified|frightened|worried|anxious)',
            '(this|that|it) is (so )?(scary|creepy|spooky)',
            '(having a )?panic',
            'freaks me out',
            'gives me the creeps',
        },

        loud =
        {
            'Stay behind me. If I run, run faster. That is the whole plan, and it has always worked.',
        },

        quiet =
        {
            'Breathe out first, longer than in. I am next to you.',
        },

        why   = 'Being scared only means that your eyes work.',
    },

    {
        id    = 'nobodylikes',
        topic = 'player_feelings',
        first = true,
        trust = 1,
        mood  = 'sad',
        asks  =
        {
            '(nobody|no one|noone) (likes|loves|cares|wants|needs|talks|listens|understands)',
            '(everyone|everybody|people) (hates|hate|ignores|ignore|left|leaves|forgot|forgets|are mean|is mean)',
            'i have no (friends|one|body)',
            'all alone',
            'now (it is|its) (just |only )?me',
        },

        loud =
        {
            'I am standing right here, and I like you. That is one. You start counting with one.',
        },

        quiet =
        {
            'I do. I looked for you today, in case you want to know.',
        },

        more  = 'You do not have to be fun for me. You can also just sit here.',
    },

    {
        id    = 'cannotdo',
        topic = 'player_feelings',
        first = true,
        trust = 1,
        asks  =
        {
            'i (cannot|can not|could not) (do (this|it)|take (it|this)|go on)( anymore| any more)?$',
            'i give up',
            '(too|so) (hard|difficult)( for me)?$',
            'i will never',
            'never going to',
            'i am stuck( here)?$',
            'feel like (giving up|quitting)',
        },

        loud =
        {
            'Put it down for a minute. Drink something. Now tell me which part is the worst, and we do only that one.',
        },

        quiet =
        {
            'Then not today. Tomorrow it is smaller, and there are two of us.',
        },

        more  = 'If it is more than the game: please talk to somebody you trust, too. I mean it.',
    },

    {
        id    = 'guilty',
        topic = 'player_feelings',
        first = true,
        asks  =
        {
            'i feel (guilty|ashamed|bad about|stupid)',
            'i (regret|should not have|shouldnt have)',
            'i was (so )?(mean|rude|wrong|unfair)',
        },

        loud =
        {
            'That it bothers you says something good about you. Go and say sorry, short and without "but". It works more often than you think.',
        },

        quiet =
        {
            'You can still mend it. Most people wait for someone to begin.',
        },
    },

    {
        id    = 'homesick',
        topic = 'player_feelings',
        first = true,
        trust = 1,
        asks  =
        {
            '(home sick|homesick)',
            'miss (home|my family|my friends|my old (friends|ls|linkshell)|the old days|how it was)',
            'used to be (full|so many|more people|better|fun)',
            'good old (days|times)',
            'my (old )?(ls|linkshell|guild) (had|used to|was|is dead|died|broke)',
        },

        loud =
        {
            'Those were good days, and you were part of why. Tell me about one of them. Who was the loud one?',
        },

        quiet =
        {
            'I know. You walk past a place and still hear them. Tell me about them.',
        },

        more  = 'We will not get the old days back. But I have nothing planned for today, and that is how those began.',
    },

    {
        id    = 'tellyou',
        topic = 'player_feelings',
        first = true,
        trust = 1,
        asks  =
        {
            'thank you for (listening|being here|the talk|today|everything)',
            '(it )?(helps|helped)( a lot| me| actually)?',
            '(glad|happy) (i met you|you are here|to have you)',
            '(good|nice|great|easy) (talking|to talk) (to|with) you',
            'you are (so |such )?(a )?(good|great|best|sweet|kind|nice)( friend| listener| person)?$',
            'you are the best',
        },

        loud =
        {
            'Any time! Really. I like your voice better than my thoughts.',
        },

        quiet =
        {
            'I did not do much. I only stayed. But I am glad.',
        },
    },

    -- romance
    {
        id    = 'gift',
        topic = 'romance',
        first = true,
        trust = 1,
        asks  =
        {
            '(i (have|got|bought|brought|made|picked) )(you )?(a |some |these |this )?(gift|present|flower|flowers|rose|roses|ring|something|chocolate|cookies)( for you)?',
            '(this|these|flowers|a (gift|present|rose|flower)) (is|are )?for you',
            'here (is|are) (a |some )?(gift|flowers|present)',
        },

        loud =
        {
            'For me? You thought of me when I was not even there? Now I do not know where to look. Thank you, {player}!',
        },

        quiet =
        {
            'For me? Nobody does that. I will keep it where it does not get wet.',
        },

        why   = 'Because it is not about the thing. It is that you stopped for it.',
    },

    {
        id    = 'blushing',
        topic = 'romance',
        first = true,
        run   = 'flirt',
        asks  =
        {
            '(are you|you are) (blushing|red|smiling|cute when|shy)',
            'made you (blush|smile)',
            'you are (so )?(cute|adorable)',
        },
    },

    {
        id    = 'dreamed',
        topic = 'romance',
        first = true,
        run   = 'sweet',
        asks  =
        {
            '(i )?(had a dream|dreamed|dreamt) (about|of) you',
            'thinking (about|of) you',
            '(cannot|can not) stop thinking',
            'you are (always )?(on|in) my (mind|head|heart)',
        },
    },

    {
        id    = 'ldrwait',
        topic = 'romance',
        first = true,
        run   = 'closer',
        asks  =
        {
            '(will|would) you wait',
            'promise me',
            '(do not|never) (leave|forget) me',
            'stay with me',
            'forever( and ever)?$',
            'always be (with|there|here|together)',
        },
    },

    {
        id    = 'starwalk',
        topic = 'romance',
        first = true,
        run   = 'closer',
        asks  =
        {
            '(walk|sit|watch|look at) (with me|the (stars|sunset|sea|moon|sky|ocean))',
            '(take|going for) a walk',
            '(picnic|date night|romantic (dinner|evening|walk))',
        },
    },

    {
        id    = 'eyes',
        topic = 'romance',
        first = true,
        run   = 'flirt',
        asks  =
        {
            '(your|ur) (eyes|smile|laugh|voice|hair|face|lips|ears|tail)( is| are)?',
            'you (have|got) (a )?(such |very |really )?(pretty|beautiful|lovely|nice|amazing|cute|gorgeous)',
        },
    },

    {
        id    = 'nickname',
        topic = 'romance',
        first = true,
        run   = 'callme',
        asks  =
        {
            '(can|may|shall) i call you',
            '(call me|my name is|i am called|you can call me) _',
        },
    },

    {
        id    = 'crush',
        topic = 'romance',
        first = true,
        run   = 'loveadvice',
        asks  =
        {
            '(i have|have|got) a crush',
            'i (really )?like (a |this |some )(girl|guy|boy|man|woman|person|someone|somebody)',
            'someone i like',
            '(ask|asking) (her|him|them) out',
        },
    },

    {
        id    = 'datekin',
        topic = 'romance',
        first = true,
        asks  =
        {
            'would you (date|marry|kiss|go out with) (a|an)',
        },

        loud =
        {
            'If they laugh at my jokes and do not snore? I do not look at ears or tails. Well. I do look. But I do not decide by them.',
        },

        quiet =
        {
            'It depends on the person. The rest is only how far you have to bend down.',
        },
    },

    -- naughty
    {
        id    = 'drinkgame',
        topic = 'naughty',
        first = true,
        asks  =
        {
            '(get|getting|got) (drunk|wasted|hammered|tipsy)',
            '(another|one more|buy me a|buy you a|have a|grab a|want a) (drink|beer|ale|wine|round)',
            'lets drink',
            'let us drink',
            '^cheers',
            'bottoms up',
            'hungover',
            'hangover',
        },

        loud =
        {
            '{drink} for me, and the first round is yours! And if I start to sing, take the lute away.',
        },

        quiet =
        {
            'One. Then I walk you home, or you carry me. We see.',
        },

        why   = 'Someone has to remember the evening tomorrow.',
        back  = 'I can hold my drink. It is the floor that moves.',
    },

    {
        id    = 'bath',
        topic = 'naughty',
        first = true,
        asks  =
        {
            '(take|have|need|want) a (bath|shower)',
            'hot (springs|spring)',
            '(you|i) (smell|stink|reek)',
            'when did you last (bathe|wash)',
            'go (swimming|skinny)',
        },

        loud =
        {
            'It was a swamp, a fish and a long week! I had nothing to do with it. Is there a tub that fits my pride?',
        },

        quiet =
        {
            'It rained on Firesday. That counts.',
        },
    },

    {
        id    = 'robbery',
        topic = 'naughty',
        first = true,
        asks  =
        {
            '(lets|let us|wanna|want to|should we|we should) * (rob|steal|break into|cheat|scam|trick|blow up|burn|prank)',
            '(rob|steal from) (the|a|that)',
            '(kill|murder|punch|slap|kick) (the|that|this) (npc|guard|shopkeeper|king|merchant|moogle)',
        },

        loud =
        {
            'No! I like my head where it is. But tell me the plan anyway. Purely out of interest.',
        },

        quiet =
        {
            'No. But if somebody asks, I was asleep.',
        },

        why   = 'The guards here have no humour, and they know where I eat.',
    },

    {
        id    = 'getlost',
        topic = 'naughty',
        first = true,
        run   = 'insult',
        asks  =
        {
            '(get lost|go away|leave me alone|piss off|bugger off|buzz off|eat (shit|dirt)|bite me|screw (you|off)|kiss my (ass|butt|arse)|fuck (you|off)|i hate you|drop dead|go to hell)',
        },
    },

    {
        id    = 'roast',
        topic = 'naughty',
        first = true,
        asks  =
        {
            '(roast|insult) me',
            'say something (mean|rude|dirty|naughty)',
            'talk dirty',
            'tell me a (dirty|naughty|rude) (joke|story|secret)',
            '(worst|favourite) (swear|curse)',
        },

        loud =
        {
            'You fight like somebody trying to fold a tent in the wind. There! And now I feel bad. You have nice boots.',
        },

        quiet =
        {
            'Your map reading has killed more people than the Shadow Lord. That is all you get.',
        },

        back  = 'Me? I can take it. Give me your best one.',
    },

    {
        id    = 'underwear',
        topic = 'naughty',
        first = true,
        run   = 'crude',
        asks  =
        {
            '(are you|you) (wearing|have) (any )?(underwear|panties|a bra)',
            'what (colour|color) (is|are) your',
            '(boxers|briefs|commando)',
        },
    },

    -- joke
    {
        id    = 'knock',
        topic = 'joke',
        first = true,
        run   = 'knock',
        asks  =
        {
            '^(knock )+(knock)?$',
            'knock knock',
        },
    },

    {
        id    = 'makelaugh',
        topic = 'joke',
        first = true,
        run   = 'joke',
        asks  =
        {
            '(make me|need a|want to|want a|give me a) (laugh|giggle|chuckle|joke)',
            'say something (funny|silly|random|stupid)',
            'cheer me up',
            'entertain me',
            '(know|got|have) (any |a |another |some )?(good |funny |bad |more )?(joke|jokes|puns|pun)',
            'another (joke|one)',
            'dad joke',
        },
    },

    {
        id    = 'myjoke',
        topic = 'joke',
        first = true,
        asks  =
        {
            '(want|wanna|can i|may i|let me|ready) * (hear|tell) (you )?(a|my|this|another) (joke|one|riddle|funny|pun)',
            'i (have|got|know) a (joke|good one|riddle|pun)',
        },

        loud =
        {
            'Oh yes! Wait, let me sit down first. So. Go!',
        },

        quiet =
        {
            'Go on. I will try not to guess it.',
        },
    },

    {
        id    = 'bow',
        topic = 'joke',
        first = true,
        asks  =
        {
            '(bow|kneel|tremble|fear|obey|worship)( down)? (before|to|for)?(me|us|your|mortal|peasant)',
            'i am (the |your )?(king|queen|god|boss|lord|master|famous|shadow lord|chosen one|legend|best|strongest|greatest)',
        },

        loud =
        {
            'Your Majesty! I did not see the crown, it must be under the mud. Shall I carry your royal bag?',
        },

        quiet =
        {
            'I bow to nobody before breakfast. But you may have half of my bread, great one.',
        },

        why   = 'A kingdom needs at least one person who laughs.',
        back  = 'And I am the secret princess of the rarabs. Pleased to meet you.',
    },

    {
        id    = 'racejoke',
        topic = 'joke',
        first = true,
        run   = 'riddle',
        asks  =
        {
            'why (are|do|does|is|did) (the |a |all )?(taru|tarutaru|tarus|galka|galkas|mithra|mithras|elvaan|hume|humes|goblin|goblins|moogle|moogles|chocobo|chocobos|orc|orcs|blm|blms|whm|whms|war|wars|thf|drg|smn|black mages|white mages|dark knights|dragoons|paladins|tonberries) (so |such |always |never |cross|walk|jump|sit|have|hate|love|like|eat|wear|need|carry|go|not )',
        },
    },

    {
        id    = 'fishdrive',
        topic = 'joke',
        first = true,
        run   = 'riddle',
        asks  =
        {
            '(there (are|were|is) (2|two|three|3|a|an) _ (in|on) a (tank|bar|boat|tree))',
            'one (says|said|asks|turns)',
            'says to the other',
            '(says|said|asks) the',
        },
    },

    {
        id    = 'potato',
        topic = 'joke',
        first = true,
        asks  =
        {
            'i am (# |a |an |the |made |secretly |actually |really )*(years old and|of cheese|cheese|potato|ghost|fish|dragon|mandragora|rarab|banana|cat|spy|alien|wizard|vampire|pirate)',
        },

        loud =
        {
            'That explains the smell! No, no, I believe you. I have met stranger people before breakfast.',
        },

        quiet =
        {
            'I suspected something like that.',
        },

        back  = 'And I am three Mandragoras in a coat. Do not tell the guards.',
    },

    -- wishes
    {
        id    = 'onewish',
        topic = 'wishes',
        first = true,
        asks  =
        {
            '(if you|you) (had|have|could have|get|got) (one |a |three |3 )?(wish|wishes)',
            '(genie|make a wish|grant)',
            'what would you wish',
            'what do you want (most|for (your birthday|christmas))',
        },

        loud =
        {
            'That nobody I like ever has to say goodbye for good. And if that is too big: boots that never get wet.',
        },

        quiet =
        {
            'A little house, a big table, and that the chairs are never empty.',
        },

        why   = 'I thought about it on many long roads. It always comes back to people.',
        back  = 'And you? One wish. Quick, do not think!',
    },

    {
        id    = 'lottery',
        topic = 'wishes',
        first = true,
        asks  =
        {
            '(if|when) i (win|won|get rich|had a million|was rich)',
            'win the lottery',
            'i (want|wish) (to be|i was|i were) (rich|famous|a hero|strong|stronger|taller|beautiful|younger|a mithra|a galka|an elvaan)',
        },

        loud =
        {
            'Then do not forget the little people! Me. I mean me.',
        },

        quiet =
        {
            'I hope it finds you. But I would not want a different you.',
        },

        why   = 'Rich people still have to take their boots off one at a time.',
    },

    {
        id    = 'stayfriends',
        topic = 'wishes',
        first = true,
        trust = 1,
        asks  =
        {
            '(i )?(hope|wish) (we|you) (stay|can|will|could|met|were|had)',
            'wish you were (real|here)',
            '(hope|glad) we (are|stay) friends',
        },

        loud =
        {
            'We will! I have decided it, and I am very stubborn.',
        },

        quiet =
        {
            'I would like that. I will do my part.',
        },
    },

    {
        id    = 'anywhere',
        topic = 'wishes',
        first = true,
        asks  =
        {
            'if (you|i|we) could (go|travel|live|be) (anywhere|somewhere|any place)',
            'time travel',
            '(go|travel) back in time',
            '(change|redo) (one thing|the past|anything)',
        },

        loud =
        {
            'I would go back to one dinner at home, sit down, and this time not be in a hurry to leave.',
        },

        quiet =
        {
            'Somewhere warm, with the people from before. Only for an evening.',
        },

        why   = 'You never know which evening is the last one of its kind.',
        back  = 'And where would you go?',
    },

    {
        id    = 'wantpet',
        topic = 'wishes',
        first = true,
        asks  =
        {
            'i (want|wish|need) (i had )?(a |an |my own )(pet|wyvern|dragon|chocobo|carbuncle|moogle|house|airship|boat)',
        },

        loud =
        {
            'I can see it already, and it eats everything you own. Do it!',
        },

        quiet =
        {
            'You would be good at that. Start with something small that does not breathe fire.',
        },
    },

    -- food
    {
        id    = 'cookforme',
        topic = 'food',
        first = true,
        asks  =
        {
            '(can|could|will|would) you (cook|make|bake) (it|that|me|us|this|dinner|something)( dinner| something| food| for me| for us)*$',
            'cook (for )?me',
            'are you a good cook',
            'can you cook$',
        },

        loud =
        {
            'I can! It is edible, and once it was even good. You cut the onions, and I take the praise.',
        },

        quiet =
        {
            'I can try. I know four dishes, and two of them are soup.',
        },

        more  = 'Name a dish and ask me how to make it, then I tell you what goes in.',
    },

    {
        id    = 'hadthat',
        topic = 'food',
        first = true,
        after = 'dinner',
        asks  =
        {
            '(had|ate) (that|it|this) (yesterday|already|today|last)',
            '(do not|dont) (like|want) (that|it)',
            'something else',
            '^(hmm )?maybe$',
            '^(hmm )?(not )?(that|again)',
        },

        loud =
        {
            'Then {food2}! And if you say no to that one too, I worry about you.',
        },

        quiet =
        {
            'Then bread, cheese, and whatever the neighbour is cooking.',
        },
    },

    {
        id    = 'accfood',
        topic = 'food',
        first = true,
        run   = 'foodadvice',
        asks  =
        {
            '(good|best|what|which|something|cheap) * (for )?(acc|accuracy|attack|defense|defence|mp|dps|damage|tanking|tank|healing|healer|melee)( food| that| which)?',
            'food (for|to)',
        },
    },

    {
        id    = 'foodforme',
        topic = 'food',
        first = true,
        after = 'foodadvice',
        run   = 'foodadvice',
        asks  =
        {
            '(which|what) (one|ones|about)',
            'for me',
            'i am (a |# |level )',
            '(cannot|can not) afford',
            '(too )?(expensive|pricey|much)',
            '(cheaper|cheap)',
            '(other|meat|sushi|pie)',
        },
    },

    {
        id    = 'cakedeath',
        topic = 'food',
        first = true,
        asks  =
        {
            'cake or death',
            'cake or pie',
            'pie or cake',
        },

        loud =
        {
            'Cake, please! That was the easiest question of the week. Is there a second slice?',
        },

        quiet =
        {
            'Cake. And then we talk about the rest.',
        },
    },

    {
        id    = 'vegetarian',
        topic = 'food',
        first = true,
        asks  =
        {
            '(i am|are you) (a )?(vegetarian|vegan|picky|allergic|on a diet|too fat|getting fat)',
        },

        loud =
        {
            'More roots and mushrooms, then! The sheep will send you a thank-you letter.',
        },

        quiet =
        {
            'There is always soup.',
        },
    },

    {
        id    = 'spicy',
        topic = 'food',
        first = true,
        asks  =
        {
            '(spicy|hot food|sweet or salty|salty|sour)',
            '(pizza|burger|ramen|tacos|taco|curry|noodles|ice cream|chocolate|cheese|bacon|sandwich)( is| are)?( the)?( best| life| tonight| for dinner| time)?$',
        },

        loud =
        {
            'Do not say that so loudly, my stomach is listening! Now I can think of nothing else.',
        },

        quiet =
        {
            'I would not say no to that.',
        },

        yes   = 'Then bring two!',
    },

    -- craft
    {
        id    = 'crafttalk',
        topic = 'craft',
        first = true,
        asks  =
        {
            '(bonecraft|cooking|smithing|alchemy|goldsmithing|clothcraft|leathercraft|woodworking|crafting|fishing) (stinks|sucks|smells|is (so |really |very |kind of |too )?(fun|boring|hard|easy|great|expensive|slow|relaxing|gross|annoying|dumb|stupid|useless|smelly|pointless|the best|the worst))',
        },

        loud =
        {
            'It does have its moments! And then you hold the thing you made, and everybody has to hear about it.',
        },

        quiet =
        {
            'It takes patience. And a window that opens.',
        },

        why   = 'You start with rubbish and end with something useful. I wish that worked with people.',
    },

    {
        id    = 'yourcooking',
        topic = 'craft',
        first = true,
        asks  =
        {
            '(your|ur) (cooking|food|soup|stew|pie|cake|bread) (killed|poisoned|almost|nearly|was|is|made me|tasted|tastes|sucks)',
            '(you|that) (poisoned|burned|burnt) (me|it|the)',
        },

        loud =
        {
            'It was the recipe! And the fire. And the pot. I am innocent. Also, you had seconds.',
        },

        quiet =
        {
            'You ate it all. I watched.',
        },

        more  = 'The secret is not to ask what the crunchy bits are.',
    },

    {
        id    = 'hqtalk',
        topic = 'craft',
        first = true,
        run   = 'hq',
        asks  =
        {
            'how (do|can|to) * (hq|high quality)',
            '(got|made|finally) (a |an |my )?(hq|high quality)',
            '(chance|chances|odds) (of|for|to) (hq|high quality|break)',
            'no hq',
            'never (get|got) hq',
        },
    },

    {
        id    = 'craftlevel',
        topic = 'craft',
        first = true,
        run   = 'mycraft',
        asks  =
        {
            '(what|how high) (is )?your (craft|crafting|cooking|smithing|alchemy|skill)( level| skill)?$',
            'what (do|can) you craft',
            '(do|are) you (a )?(craft|crafter|crafting)$',
        },
    },

    {
        id    = 'craftme',
        topic = 'craft',
        first = true,
        asks  =
        {
            '(make|craft) me (a|an|some|something)( nice| cool| pretty)?$',
        },

        loud =
        {
            'With joy! Tell me what, by its real name, and I tell you what I need for it.',
        },

        quiet =
        {
            'Gladly. What should it be?',
        },
    },

    {
        id    = 'craftbuy',
        topic = 'craft',
        first = true,
        asks  =
        {
            '(worth|better) (to )?(farm|farming|buy|buying|sell|selling|craft|crafting)',
            '(farm|farming) or (just )?buy',
            'buy or (just )?(farm|make|craft)',
        },

        loud =
        {
            'Farm it if you need the walk anyway, buy it if your time is worth more than the gil. For crystals: get Signet, and they fall out of everything you beat.',
        },

        quiet =
        {
            'If it drops where you hunt anyway, farm it. Otherwise buy it and keep your evening.',
        },

        why   = 'Most people forget to count their time.',
    },

    {
        id    = 'desynth',
        topic = 'craft',
        first = true,
        asks  =
        {
            '(desynth|desynthesis|take it apart|break it down)',
            'guild (points|point)',
            'hardest craft',
            'easiest craft',
        },

        loud =
        {
            'Guild points you get by handing in what the guild asks for, one thing every day. Be patient, it is a slow purse. And the hardest craft is the one you started for the money.',
        },

        quiet =
        {
            'The guild asks for one thing a day. You bring it and get points for it. Cooking is the easiest start, goldsmithing the dearest.',
        },
    },

    -- gear
    {
        id    = 'howlook',
        topic = 'gear',
        first = true,
        run   = 'suits',
        asks  =
        {
            'how do i look',
            '(do|does) (i|this|it|my) * (look|looks) (good|ok|okay|nice|cool|silly|stupid|ugly|weird|ridiculous|cute)',
            'rate my (outfit|gear|look|armor)',
            'i look (ridiculous|stupid|silly|ugly|good|cool|amazing|like)',
            '(like|love) my (new )?(outfit|armor|hat|gear|dress|look|hair)',
        },
    },

    {
        id    = 'newgear',
        topic = 'gear',
        first = true,
        asks  =
        {
            'i (just )?(got|bought|found|made|have) (a |my |an |some )?(new )?(sword|weapon|armor|hat|helmet|boots|gear|ring|staff|axe|bow|shield|dagger|gun|scythe|katana|spear|cape|robe)',
        },

        loud =
        {
            'New things! Turn around. Swing it once. Oh, I am a little bit jealous, {player}.',
        },

        quiet =
        {
            'It suits you. Look after it, and it looks after you.',
        },

        yes   = 'That is how it should feel!',
    },

    {
        id    = 'bagfull',
        topic = 'gear',
        first = true,
        asks  =
        {
            '(inventory|bag|mog safe|safe|storage|bags) (is |are )?(so |always |too )?full',
            'no (room|space)( left)?',
            '(too much|so much) (junk|stuff)',
            'throw away',
        },

        loud =
        {
            'You too? I own eleven hats. Sell what you have not touched for ten levels, and send the rest to your Mog House.',
        },

        quiet =
        {
            'Sell what you did not wear in the last ten levels. You will not miss it. You will think so, but you will not.',
        },

        why   = 'I kept a broken spoon for two years. I do not know why either.',
    },

    {
        id    = 'statask',
        topic = 'gear',
        first = true,
        run   = 'stats',
        asks  =
        {
            '(what|which) (stats|stat|stuff|attributes)',
            '(str|dex|vit|agi|int|mnd|haste|accuracy|attack|acc|att|refresh) (or|vs|better than|more important)',
            'what does (haste|str|dex|vit|agi|int|mnd|chr|accuracy|enmity|refresh|store tp|dual wield) do',
            'should i (stack|stock|focus on|go for)',
        },
    },

    {
        id    = 'sellold',
        topic = 'gear',
        first = true,
        asks  =
        {
            '(should|can) i (sell|keep|throw|toss) (my )?(old|this|these|it)',
            'what (should i|do i) do with (my )?old',
        },

        loud =
        {
            'Keep what you can not buy back, sell the rest! And never sell a charm after midnight.',
        },

        quiet =
        {
            'If you can buy it back, sell it. If not, keep it.',
        },
    },

    {
        id    = 'weaponchoice',
        topic = 'gear',
        first = true,
        asks  =
        {
            '(sword|axe|dagger|staff|katana|scythe|spear|bow|gun|club|(great sword|greatsword)|(great axe|greataxe)|hand to hand) (or|vs) (a )?(sword|axe|dagger|staff|katana|scythe|spear|bow|gun|club|great|hand)',
            '(2|two) (swords|daggers|axes|weapons)',
            'dual wield',
        },

        loud =
        {
            'The one your job is best with! If both are the same, take the one that feels like your arm. I would take what looks good on the back.',
        },

        quiet =
        {
            'What your job has the higher skill in. That decides more than the blade.',
        },

        why   = 'Skill is how often you hit. The biggest axe does nothing to air.',
    },

    {
        id    = 'tooexpensive',
        topic = 'gear',
        first = true,
        asks  =
        {
            '(too|so|way too) (expensive|pricey|much)( for me| probably| gil| money)?$',
            '(cannot|can not) afford (it|that|this)$',
            'gear is (so )?expensive',
            '(no|not enough) (gil|money)',
        },

        loud =
        {
            'Then we take the long way: quests cost only your feet, and monsters drop things for free. Ask me for gear and I look for one without a price tag.',
        },

        quiet =
        {
            'Ask me for a quest with a reward. That costs only time.',
        },

        why   = 'I have bought things I could not pay for. They did not make me any stronger, only thinner.',
    },

    {
        id    = 'makeit',
        topic = 'gear',
        first = true,
        run   = 'armorkind',
        asks  =
        {
            '(full|scale|leather|chain|plate|robe|mail|harness) (or|vs)',
            'stick with',
            '(light|heavy) armor',
            'which armor (type|should)',
        },
    },

    -- travel
    {
        id    = 'bored_walk',
        topic = 'travel',
        first = true,
        asks  =
        {
            '(are we|we) (there|nearly there|almost there|close)( yet)?',
            'how much (longer|further|farther)',
            'my (feet|legs) (hurt|ache|are)',
            '(long|such a long) (walk|way)',
        },

        loud =
        {
            'Nearly! I said that an hour ago, and it is still true.',
        },

        quiet =
        {
            'Around the next corner. Or the one after.',
        },

        why   = 'If I tell you how far it is, you sit down.',
    },

    {
        id    = 'heights',
        topic = 'travel',
        first = true,
        asks  =
        {
            '(afraid|scared|fear) of (heights|flying|water|the dark|boats|spiders|bees|ghosts|bugs|snakes)',
            '((sea sick|seasick)|(air sick|airsick))',
            '(hate|love) (flying|boats|airships|the airship|the ferry|heights|the sea|the ocean)',
        },

        loud =
        {
            'Hold my sleeve and look at the horizon, not down. I do that too, I only look braver.',
        },

        quiet =
        {
            'Look far away, not down. It helps a little.',
        },

        back  = 'Me? {fear}. Now you know.',
    },

    {
        id    = 'goplace',
        topic = 'travel',
        first = true,
        asks  =
        {
            '(lets|let us|wanna|want to|should we|we should) (go|explore|travel|walk|wander|get out)( somewhere| out| on| exploring| for| to)',
            '(take me|show me) (somewhere|a place|something)',
            'where (should|shall|do you want to|would you) (we |you )?go( today| next)?$',
        },

        loud =
        {
            'Yes! Somewhere we have never been, with a stupid hat and too much food. Say "join me" and I am packed.',
        },

        quiet =
        {
            'I would like that. Say "join me", and choose a direction.',
        },

        why   = 'Because we always walk past the good places on the way to something.',
    },

    {
        id    = 'basement',
        topic = 'travel',
        first = true,
        asks  =
        {
            '(delkfutt|delkfutts) * (basement|key|lower|downstairs|stellar)',
            '(basement|key) * (delkfutt|delkfutts)',
        },

        loud =
        {
            'The basement of Delkfutt\'s Tower? You need the Delkfutt Key. The giants up in the tower carry it. Show it at the door on the ground floor once, and then it is open for you for good.',
        },

        quiet =
        {
            'You need the Delkfutt Key from the giants in the tower. The door is on the ground floor.',
        },

        why   = 'Somebody locked it for a reason. I try not to think about the reason.',
    },

    {
        id    = 'favcity',
        topic = 'travel',
        first = true,
        asks  =
        {
            '(jeuno|bastok|windurst|san doria|sandoria|selbina|norg|kazham) (sucks|is (so |really |too |very )?(ugly|boring|loud|crowded|pretty|beautiful|nice|great|the best|the worst|confusing|cold|dirty))',
            '(favourite|best|worst|prettiest|ugliest) (city|town|nation)',
        },

        loud =
        {
            'I am from {city}, so I have to say {city}. But the best bread? Ask me when nobody from home is listening.',
        },

        quiet =
        {
            '{city}. Not because it is the best. Because I know which step creaks.',
        },

        why   = 'A town is only as good as the person who waits for you there.',
    },

    {
        id    = 'chocotalk',
        topic = 'travel',
        first = true,
        asks  =
        {
            '(i love|love|like|cute|ride|pet|name|named) (my |a |the |your )?(chocobo|chocobos)',
            '(chocobo|chocobos) (is|are|smell|smells|rule|stink)',
            '(your|my) chocobo',
        },

        loud =
        {
            'Chocobos! Warm, yellow, and they judge you quietly. I had one called Button. Button did not like me.',
        },

        quiet =
        {
            'They are better company than most people. They smell, but honestly.',
        },
    },

    {
        id    = 'camp',
        topic = 'travel',
        first = true,
        asks  =
        {
            '(set up|make|lets|let us|go) (a )?camp',
            'camping',
            '(camp fire|campfire)',
            '(rest|sit) (here|down)( a bit| for a| a while)?',
            'take a (break|rest)',
            'need (a )?(break|rest)',
        },

        loud =
        {
            'Yes! Shoes off, kettle on. You find wood, I find a reason not to find wood.',
        },

        quiet =
        {
            'Good idea. Five minutes of nothing.',
        },

        yes   = 'There. Hear that? Nothing.',
    },

    -- quest
    {
        id    = 'maattips',
        topic = 'quest',
        first = true,
        asks  =
        {
            '(beat|fight|fighting|kill|against|tips for|versus|vs) maat',
            'maat (fight|tips|is|hard|kicked|keeps|beat|killed)',
        },

        loud =
        {
            'Maat! You fight him alone, so bring the best medicine you can buy, go in fresh, and hit with everything right away. He does not get tired, you do. And if he throws you out, he throws everybody out. Once.',
        },

        quiet =
        {
            'Alone, with good food, medicine, and everything you have in the first minute. Nearly nobody does it on the first try.',
        },

        why   = 'He wants to see if you can stand on your own feet. I hate that he is right.',
    },

    {
        id    = 'shadowtips',
        topic = 'quest',
        first = true,
        asks  =
        {
            '(shadow lord) * (fight|hard|tips|beat|kill|die|dying|help)',
            '(beat|fight|kill|dying|die|losing|stuck) * (shadow lord)',
        },

        loud =
        {
            'The Shadow Lord? Bring a healer with a full purse of MP, eat before you go in, and do not spend everything at once: when he falls, he gets up a second time. Say "join me" and I come along!',
        },

        quiet =
        {
            'He gets up again after the first time, so keep something back. Food, a healer, and company. I would come with you.',
        },

        why   = 'He is not finished when he falls. That is how he got most of us.',
    },

    {
        id    = 'keepdying',
        topic = 'quest',
        first = true,
        asks  =
        {
            'i (keep|kept|always|just) (dying|die|died|losing|lose|wiping|getting killed)',
            '(died|killed) (again|me again|by|to)',
            '(got|getting) (my ass|my butt)?(kicked|destroyed|wrecked|owned|killed)',
        },

        loud =
        {
            'Show me where it bit you! Usually it is one of three: the thing is too strong, there are two of them, or nobody ate. Fight one alone, a little under your level, and rest in between. Or say "join me" and we go together.',
        },

        quiet =
        {
            'Too strong, too many, or too hungry. One of the three. Say "join me" and we find out which.',
        },

        why   = 'I have died in every way there is. I am very well informed.',
    },

    {
        id    = 'fetch',
        topic = 'quest',
        first = true,
        asks  =
        {
            '(hate|tired of|sick of|another) (fetch |these |this |all )?(quest|quests|grind|grinding|farming)',
            '((quests|quest)|grinding|farming) (is|are) (so |really |too )?(boring|dumb|stupid|long|tedious|annoying|fun)',
        },

        loud =
        {
            '"Bring me six of these." And he sits two steps away from them! I know. But two people complaining is already half a party.',
        },

        quiet =
        {
            'It goes faster with somebody next to you. Say "join me".',
        },

        why   = 'Nobody ever asks us to bring them a good book.',
    },

    {
        id    = 'bcnmgo',
        topic = 'quest',
        first = true,
        asks  =
        {
            '(wanna|want to|lets|let us|shall we|can we|who wants to) (do|try|run|fight) (a |the |some )?(bcnm|ksnm|enm|battlefield|orb|nm|boss|dungeon|dynamis|limbus)',
        },

        loud =
        {
            'I am in! Say "join me". Do we have the orb, food, and somebody who heals? Then there is nothing left but courage.',
        },

        quiet =
        {
            'Yes. Say "join me". And eat before we go in.',
        },

        why   = 'Ten minutes, one chest, and a story for the whole week.',
    },

    {
        id    = 'postman',
        topic = 'quest',
        first = true,
        asks  =
        {
            '(reward|is there|know|heard of|about) * (postman|baker|milk|cat|sheep|lost|old man|little girl) quest',
        },

        loud =
        {
            'That one I do not know by that description! Tell me the name of the quest, or who gives it, and I tell you what you get for it.',
        },

        quiet =
        {
            'I do not know it like that. What is it called?',
        },
    },

    {
        id    = 'hardest',
        topic = 'quest',
        first = true,
        asks  =
        {
            '(hardest|toughest|strongest|scariest|biggest|worst|easiest) (boss|monster|fight|enemy|nm|quest|mission|thing)( you| in| ever)?',
        },

        loud =
        {
            'You do not forget the first time something looks down at you from above the trees! For me it was a dragon, and I hid in a bush. It saw the bush.',
        },

        quiet =
        {
            'The one you meet when you are tired. But a dragon comes close.',
        },

        why   = 'It was bigger than my house. And my house did not breathe at me.',
    },

    {
        id    = 'askhelpme',
        topic = 'quest',
        first = true,
        run   = 'offerhelp',
        asks  =
        {
            '(can|could|will|would) you help( me)?( with)?( something| this| that| a thing)?( please)?$',
            'i need (your |some )?help$',
            '^(help|need help|help me|help please|please help)$',
            '(need|want|got) a (hand|minute)',
            'lend (me )?a hand',
        },
    },

    {
        id    = 'itemtook',
        topic = 'quest',
        after = 'subjobhow',
        first = true,
        asks  =
        {
            '(which|what) (item|one|part|thing) * (longest|hardest|worst|annoying)',
        },

        loud =
        {
            'The skull! I hit so many ghouls that they started to know my name.',
        },

        quiet =
        {
            'The skull. They only come out at night, and so do my bad ideas.',
        },
    },

    {
        id    = 'haveit',
        topic = 'quest',
        first = true,
        asks  =
        {
            'i (do not|dont|did not|never) (have|own|got|get) (it|that|one|this|those|any)( yet)?$',
            'i (do not|dont) have (it|that|one) yet',
        },

        loud =
        {
            'Not yet! That is the best word in the language. Ask me how to get it and we make a plan.',
        },

        quiet =
        {
            'Then that is the next thing. Ask me how to get it.',
        },
    },

    {
        id    = 'haveyours',
        topic = 'quest',
        first = true,
        asks  =
        {
            '(can|may|could) i (have|borrow|get|take|use|wear) (yours|it|that|one|some|this)$',
        },

        loud =
        {
            'For you? Here. But I want it back with a story in it.',
        },

        quiet =
        {
            'Take it. Bring it back when you are done.',
        },
    },

    -- smalltalk
    {
        id    = 'leadway',
        topic = 'smalltalk',
        first = true,
        run   = 'comealong',
        asks  =
        {
            'lead (the )?way',
            '(after|right behind) you',
            'i (will )?follow you',
            '^(ok |okay |alright )?(lets|let us) (go|roll|move|do it|do this)( then)?$',
            '^(ready|i am ready|rdy)( when you are)?$',
        },
    },

    {
        id    = 'badguys',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(are|is|arent|are not|were|was) (they|you|we|it|he|she) (not )?(kind of |kinda |really |all |just |actually )?(the )?(bad|evil|good|nice|wrong|right)( guys| guy| ones| people)?',
        },

        loud =
        {
            'Ask ten people and you get twelve answers! I think they are people who are sure that they are right. We have those at home, too.',
        },

        quiet =
        {
            'Some of them. Like everywhere.',
        },

        why   = 'The songs leave out the boring part, where everybody was just afraid.',
    },

    {
        id    = 'mineworse',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(mine|ours) (is|are|was|were) (worse|better|bigger|smaller|older|the same|different)',
        },

        loud =
        {
            'Is it? Now I want to hear it! Come on, I told you mine.',
        },

        quiet =
        {
            'Then tell me. I like a good comparison.',
        },
    },

    {
        id    = 'olderage',
        topic = 'smalltalk',
        first = true,
        after = 'age',
        asks  =
        {
            '(i )?(would have|thought|guessed|expected) * (older|younger)',
            'you (look|seem|do not look)',
        },

        loud =
        {
            'Careful! Choose the next word very well.',
        },

        quiet =
        {
            'It is the light. Or the boots.',
        },
    },

    -- about_you
    {
        id    = 'iamjob',
        topic = 'about_you',
        first = true,
        run   = 'iamjob',
        asks  =
        {
            '^i am (only |just |now )?(a |an )?(level )?# _( _)?$',
            '^i am (only |just |now )?(a |an )?(war|mnk|whm|blm|rdm|thf|pld|drk|bst|brd|rng|sam|nin|drg|smn|blu|cor|pup|dnc|sch|geo|run|warrior|monk|white mage|black mage|red mage|thief|paladin|dark knight|beastmaster|bard|ranger|samurai|ninja|dragoon|summoner|blue mage|corsair|puppetmaster|dancer|scholar|geomancer|rune fencer)$',
            'i (main|play|leveled|am playing|am leveling) (a |an |as )?_( _)?$',
        },
    },

    -- gear
    {
        id    = 'bluestats',
        topic = 'gear',
        after = 'suits',
        first = true,
        asks  =
        {
            '(stats|stat|better|stronger|defense|but)',
        },

        loud =
        {
            'Then wear the better one in the fight, and the pretty one when somebody is looking. By which I mean me.',
        },

        quiet =
        {
            'The better one against monsters. The pretty one for the way home.',
        },
    },

    -- about_you
    {
        id    = 'onorcs',
        topic = 'about_you',
        first = true,
        asks  =
        {
            'say something nice about',
            '(something|anything) good about',
        },

        loud =
        {
            'They are never late, they dress for the occasion, and you always know where you stand with them. There. That hurt!',
        },

        quiet =
        {
            'They love their children, I suppose. And they never pretend.',
        },

        why   = 'Everybody deserves one nice sentence. Even those with an axe in my direction.',
    },

    {
        id    = 'whyfight',
        topic = 'about_you',
        first = true,
        asks  =
        {
            '(what is the )?point (of|in) (fighting|killing|all this|this|adventuring)',
            '(they|monsters|orcs) (just |always |all )?(come|keep coming|respawn|are) back',
        },

        loud =
        {
            'Somebody asked that at breakfast, and nobody finished their bread. I think we do it so that the road is safe for one more day. One day is not nothing.',
        },

        quiet =
        {
            'It keeps the road open until tomorrow. Then somebody else does it. That is how everything works.',
        },

        why   = 'Because of the people who walk behind us and never know it.',
    },

    {
        id    = 'hearyou',
        topic = 'about_you',
        first = true,
        trust = 1,
        asks  =
        {
            '(log|come|logged|came) (in|on|here|back) (just |only )?(to|for|because)( of)? (hear |see |talk to |talk |be with |meet )?(you|u)',
            '(just|only) to (hear|see|talk to) you',
        },

        loud =
        {
            'Now you have done it, I do not know where to put my hands. Then I had better say something good! Give me a moment.',
        },

        quiet =
        {
            'Then I am glad I was here.',
        },

        why   = 'You make it easy to talk.',
    },

    -- gear
    {
        id    = 'gotdrop',
        topic = 'gear',
        first = true,
        run   = 'celebrate',
        asks  =
        {
            '(finally|just|it|they) (dropped|drop)',
            'dropped$',
            '(got|won) (the |my )?(drop|boots|hairpin|charm|ring|earring|claim)',
            'finally (got|have) (it|them|one|my|the)',
            'first try',
        },
    },

    {
        id    = 'geartrash',
        topic = 'gear',
        first = true,
        exact = true,
        asks  =
        {
            '(your|ur) (gear|armor|outfit|weapon|sword|hat|boots|clothes) (is|are|(looks|look)) (so |really |total |absolute |pure )?(trash|bad|garbage|ugly|old|crap|shit|terrible|awful|weak|ridiculous|stupid)',
            '(why|what) * (are you|you are) wearing (that|this|those)',
            'who dressed you',
        },

        loud =
        {
            'Hey! This has survived three owners and a dhalmel. Show some respect to your elders!',
        },

        quiet =
        {
            'It keeps the wind out. Your words do not hurt it.',
        },

        why   = 'I got dressed in the dark, and then I liked it.',
        back  = 'And yours? I did not want to say anything.',
    },

    {
        id    = 'aflook',
        topic = 'gear',
        first = true,
        asks  =
        {
            '(af|artifact|relic|empyrean) (armor|gear|set|hat|hands|gloves|boots|body)?(looks|look|is|are) (so |really |the )?(good|cool|great|amazing|best|ugly|weird|nice|sexy)',
            '(looks|look) (so |really )?(good|cool|great|amazing) on',
        },

        loud =
        {
            'Right? Somebody in there knew how to cut a coat! I have looked at myself in every puddle since I was old enough to dream of it.',
        },

        quiet =
        {
            'It does. You walk differently in it.',
        },

        why   = 'It tells everybody what you are before you open your mouth.',
        yes   = 'You have taste. I knew it.',
    },

    {
        id    = 'tradeup',
        topic = 'gear',
        first = true,
        asks  =
        {
            '(is|are) (the |a |an )?_( _)? (worth|better|good|bad|a big deal|useful|useless)( _)?( _)?( _)?( _)?$',
            'worth (camping|getting|it|buying|the (time|gil|money))',
            '(big deal or|overrated|underrated)',
        },

        loud =
        {
            'If you will wear it for ten levels or more, yes! If not, save your gil and your sleep. I have camped things that I outgrew on the way home.',
        },

        quiet =
        {
            'Worth it if you keep it for long. Otherwise buy the cheap one and go hunting.',
        },

        why   = 'The best thing for two levels is only a memory soon. And an empty purse.',
    },

    {
        id    = 'checkme',
        topic = 'gear',
        first = true,
        run   = 'gearcheck',
        asks  =
        {
            'check me',
            'look at my gear',
            '(what is|whats|anything) (bad|wrong|missing) (with|on|about)?(me|my gear)',
            'inspect me',
            'rate me',
            'am i (geared|ready|good enough|strong enough)',
        },
    },

    {
        id    = 'junk',
        topic = 'gear',
        first = true,
        asks  =
        {
            '(all )?(this|my|the|so much|too much) (junk|stuff|crap|trash|loot)',
            '(sell|selling|vendor) (all )?(this|these|my|#)',
            'where (can|do|should) i sell',
            'who buys',
        },

        loud =
        {
            'The auction house for anything that somebody might need, and the shops for the rest! Look at the price of the last sale before you let it go. And keep nothing because of feelings. I am talking to myself here.',
        },

        quiet =
        {
            'Auction house first. What nobody wants there goes to a shop.',
        },

        why   = 'A full bag makes you miss the good drop.',
    },

    {
        id    = 'signit',
        topic = 'gear',
        first = true,
        asks  =
        {
            '(sign|autograph) (it|this|my)',
            '(engrave|put your name on)',
        },

        loud =
        {
            'For you? "To {player}, who made me sign this. {name}." There. Now it is worth half.',
        },

        quiet =
        {
            'My hand shakes, but all right. There you are.',
        },
    },

    {
        id    = 'ringoffer',
        topic = 'gear',
        first = true,
        asks  =
        {
            '^(do you )?(want|need) (it|this|one|some|them)$',
            '(you can|you may|you should) have (it|this|one|them)',
            'take (it|this) (its |it is )?(yours|for you)?$',
            'i will (bring|give|get|make|send) you (one|some|something|a )',
        },

        loud =
        {
            'For me? You are too good to me. I will carry it until it falls apart, and then a bit longer.',
        },

        quiet =
        {
            'You should keep it. But it is nice that you ask.',
        },

        why   = 'I do not get many presents. Most things people give me are on fire.',
    },

    -- quest
    {
        id    = 'fame',
        topic = 'quest',
        first = true,
        asks  =
        {
            'fame',
            'reputation',
            '(famous|known) in (town|windurst|bastok|san doria|jeuno)',
        },

        loud =
        {
            'Fame comes from doing small things for the people of a town, again and again. Look for quests that you can repeat, where you bring somebody something cheap. San d\'Oria, Bastok and Windurst each keep their own count, and Jeuno looks at all of it.',
        },

        quiet =
        {
            'Help the people of the town. The little quests that you can do over and over are the fastest.',
        },

        why   = 'They like to know you before they trust you with something important.',
        more  = 'Ask around what people think of you. In every town somebody tells you how known you are.',
    },

    {
        id    = 'kazhamkey',
        topic = 'quest',
        first = true,
        asks  =
        {
            '(kazham|airship|chocobo) (key|keys|pass|passes|ticket|license) *',
            'how (do i|to) get to kazham',
        },

        loud =
        {
            'For the airship to Kazham you need the pass. You buy it in Jeuno, or bring the three keys from the beastmen strongholds, and that is a long evening with friends. I would save the gil and keep the friends.',
        },

        quiet =
        {
            'You pay for the pass in Jeuno, or you collect three keys from the beastmen for it.',
        },

        why   = 'Somebody up there decided that palms have to be earned.',
    },

    {
        id    = 'nothinghappened',
        topic = 'quest',
        first = true,
        asks  =
        {
            'nothing happened',
            '(did not|does not|didnt|doesnt) (work|do anything|take it|accept)',
            '(is|it is|this is) (broken|bugged|stuck)',
            '(gave|traded) (him|her|it|them|the guy|the npc)',
            'what now$',
            'wont (take|talk|give)',
        },

        loud =
        {
            'Oh, I know that face they make! Look at what exactly they asked for, and how many. Trade all of it at once, and nothing else with it. And sometimes they want you to talk to them again first. Which quest is it?',
        },

        quiet =
        {
            'Trade exactly what they asked for, all at once. Then talk to them again. Which quest is it?',
        },

        why   = 'They are very exact people. It is always the one thing too much in your hand.',
    },

    {
        id    = 'lostkey',
        topic = 'quest',
        first = true,
        asks  =
        {
            '(lost|dropped|threw|deleted|sold|forgot) (the |my |a |it )?(key item|key|item|quest item|ring|map|sword|weapon)',
            'start (all )?over( again)?$',
        },

        loud =
        {
            'Breathe! Nearly everything can be had again. Go back to the one who gave it to you and talk to them, and if that does not help, tell me the name of the quest and we look together.',
        },

        quiet =
        {
            'Most things you can get again. Talk to the one who gave it to you first.',
        },

        why   = 'They have seen it before. You are not the first, and not the tenth.',
    },

    {
        id    = 'limithard',
        topic = 'quest',
        first = true,
        asks  =
        {
            '(limit break|limit breaks|genkai|limit|cap) * (bad|hard|worth|annoying|long|people say|easy)',
            '(hate|dread) (the )?(limit|genkai)',
        },

        loud =
        {
            'The first ones are a long walk with sharp things at the end. Then comes Maat, and he is a good reason to drink. But you come out the other side with a new word for "stubborn".',
        },

        quiet =
        {
            'They are long. Not so hard with friends. The last one is the one you will talk about.',
        },

        why   = 'They want to see if you still want it when it stops being easy.',
    },

    {
        id    = 'switchnation',
        topic = 'quest',
        first = true,
        asks  =
        {
            '(change|switch|leave|join) (my |to another |a |to )?(nation|nations|country|allegiance)',
        },

        loud =
        {
            'You can! Talk to the embassy people of the other nation. It costs you gil, and your rank waits for you if you come back. My heart would break a little if you left {city}, of course.',
        },

        quiet =
        {
            'Yes, at the embassy of the other nation. It costs gil. Think of what your mother would say.',
        },

        why   = 'A flag is easy to change. The bread you grew up with is not.',
    },

    {
        id    = 'whatrank',
        topic = 'quest',
        first = true,
        asks  =
        {
            'what (is your )?rank( are you| is it)?',
            'your rank',
            'how high is your rank',
        },

        loud =
        {
            'High enough that the guard says my name right, and low enough that I still have to wait in line. That is a good place to be.',
        },

        quiet =
        {
            'Not high. I do the work, others get the medals.',
        },

        back  = 'And you? The gate guard looked at you for a long time.',
    },

    {
        id    = 'funquest',
        topic = 'quest',
        first = true,
        asks  =
        {
            '(any|some|good|best|a) (fun|good|cool|interesting|easy|quick|short) (quest|quests|mission|missions)',
            '(favourite|best) (quest|mission)',
            '(quest|quests) (that|which) (are not|arent|is not|isnt)',
        },

        loud =
        {
            'The ones where somebody is in love are the best, they never think straight! And the story missions, when the big names start to whisper. Ask me "what should I do next" and I find you one that fits.',
        },

        quiet =
        {
            'The missions of your nation. Somewhere after the third one it stops being errands.',
        },

        why   = 'Because somebody wrote a life into it, and not just a shopping list.',
    },

    -- story
    {
        id    = 'explainstory',
        topic = 'story',
        first = true,
        asks  =
        {
            '(explain|summarize|tell me) * (promathia|zilart|cop|chains|toau|altana|adoulin|rhapsodies|story)',
            'like i am (five|5)',
            '((tl dr|tldr)|short version|in short)',
        },

        loud =
        {
            'All right, like a story for children! Long ago something very sad and very big broke into pieces, and every one of us carries a crumb of it. Some people want to put it together again. That would be the end of us. So we say no, loudly, with swords.',
        },

        quiet =
        {
            'Something old and sad wants the world to sleep. A few stubborn people keep it awake. We are two of them.',
        },

        why   = 'It is not really evil. It is only tired. That is what makes it hard.',
        more  = 'The names come later. First you only need to know whom to trust: the singer and the boy with the hat.',
    },

    {
        id    = 'storycry',
        topic = 'story',
        first = true,
        asks  =
        {
            '(cried|cry|crying|tears|sobbed) * (at|when|over|end|ending|scene|story)',
            '(the )?(ending|end) (of|was|is|made)',
            'so (sad|beautiful|good) (when|at the end)',
        },

        loud =
        {
            'You too? I told everybody it was the dust. There was no dust. We were on a ship!',
        },

        quiet =
        {
            'So did I. I would not trust anyone who did not.',
        },

        why   = 'You walk next to them for so long, and then it stops, and you still set a plate for them.',
    },

    {
        id    = 'secrets',
        topic = 'story',
        first = true,
        asks  =
        {
            '(trust|tell|give|ask) (adventurers|us|random people|strangers) *',
            '(state |royal )secrets',
            'why (does|do) (everyone|they|the (king|archduke|president|star sibyl)) (trust|ask|send|need) (us|me|adventurers)',
        },

        loud =
        {
            'Because we are cheap, we are everywhere, and if we vanish nobody has to fill in a form! I have carried letters that could start a war. I used one as a bookmark.',
        },

        quiet =
        {
            'Because we belong to nobody. That makes us useful.',
        },

        why   = 'A knight has a name to lose. We only have boots.',
    },

    {
        id    = 'spoil',
        topic = 'story',
        first = true,
        asks  =
        {
            'spoiler',
            'spoilers',
            'how does it end',
            '(does|do|will) (he|she|they|it|the _( _)?) (die|survive|live|win|end)',
            'who dies',
        },

        loud =
        {
            'My lips are sealed! All right, one thing: take a handkerchief. I said nothing.',
        },

        quiet =
        {
            'I will not tell you. You only get to not know it once.',
        },

        why   = 'It is worth more when you walk there yourself.',
    },

    {
        id    = 'malemithra',
        topic = 'story',
        first = true,
        asks  =
        {
            '(male|men|guy|boy) (mithra|mithras)',
            '(no|where are the|never see) (male|men) * mithra',
            'why * (no|never) (male )?(mithra|galka) (women|men|males|girls|girl|boys)?',
            '(female|woman|girl) (galka|galkas)',
            '(galka|mithra) (women|men|girls|babies|children)',
        },

        loud =
        {
            'There are only few of them, and their people keep them at home, across the sea. That is what they told me, and then they changed the subject. And there are no Galka women at all. They come back to life as children, one by one, somewhere alone. Try to sleep after hearing that.',
        },

        quiet =
        {
            'The Mithra keep their men at home. There are few of them. And all Galka are men. You do not ask about either at dinner.',
        },

        why   = 'Every people has one thing that they do not explain to guests.',
    },

    {
        id    = 'favchar',
        topic = 'story',
        first = true,
        asks  =
        {
            '(prishe|lion|zeid|shantotto|aldo|ulmia|tenzen|lilisette|iroha|cid|trion|aphmau|gilgamesh|ayame|volker) (is|was) (the |my |so |a |really )*(best|favourite|cool|coolest|great|funny|hot|cute|worst|overrated|annoying|queen|hero)',
            'favourite (character|hero|person|npc)',
            'who is your (favourite|hero)',
        },

        loud =
        {
            'Good choice! I would follow that one into any cave, and I would complain all the way. For me it is the cook in the background, though. Somebody has to feed all those heroes.',
        },

        quiet =
        {
            'I can see why. I like those who do not want to be heroes, and then stay anyway.',
        },

        why   = 'They had every reason to go home, and they did not.',
    },

    {
        id    = 'fightme',
        topic = 'story',
        first = true,
        exact = true,
        asks  =
        {
            'fight me( then| on (this|that))?$',
            '(change|prove) me wrong',
            '^(i said )?what i said',
            '(unpopular|hot) (opinion|take)',
        },

        loud =
        {
            'No need, I am already on your side! Or I would be, if you bought me {drink}.',
        },

        quiet =
        {
            'I will not fight you over that. I have fought over worse.',
        },
    },

    {
        id    = 'gossipnation',
        topic = 'story',
        first = true,
        asks  =
        {
            '(president|king|archduke|star sibyl|prince|princes|minister|ministers|council|politics|politicians|government) * (corrupt|dumb|stupid|evil|good|bad|liar|lying|weird|hot|old|crazy|scandal)',
            'scandal',
            'corrupt',
        },

        loud =
        {
            'Shh, not so loud, the walls have ears and the ears have swords! Between us? They all want good things, and then they have lunch with the wrong people.',
        },

        quiet =
        {
            'I judge them by the price of bread. It is going up.',
        },

        why   = 'Nobody says no to them any more. That makes everyone a little bit stupid.',
    },

    {
        id    = 'orcfamily',
        topic = 'story',
        first = true,
        asks  =
        {
            '(orcs|goblins|yagudo|quadav|beastmen|monsters|tonberries|they) (have|got) (families|kids|children|a family|feelings|souls|a home|names|mothers)',
            '(good|nice|friendly|kind) (beastman|beastmen|orc|goblin|quadav|yagudo)',
            '(met|know|seen) (one|any|a) (that|who) (was|is)( good| nice| kind)?',
        },

        loud =
        {
            'I saw a goblin once who carried a little one on its back and told it to wave at me. I did not draw my sword that day. I think about that more than about all my fights.',
        },

        quiet =
        {
            'They must have. Somebody sewed those coats. I try to remember it, and I still keep my hand on the hilt.',
        },

        why   = 'When you have seen one of them laugh, it gets complicated.',
        more  = 'If it attacks me, I fight. But I do not have to enjoy it.',
    },

    -- weather_time
    {
        id    = 'decorations',
        topic = 'weather_time',
        first = true,
        asks  =
        {
            '(starlight|festival|event|party|celebration|fireworks|decorations|moogle tree|new year) (is|are|yet|up|now|soon|today|on|this)',
            '(put|set) up the',
            'any (event|events|festival|fireworks)',
        },

        loud =
        {
            'I love it when they do that! I walk around with my mouth open like a child. Let us go and look in town, and if there is nothing, we hang up a sock.',
        },

        quiet =
        {
            'Look in the towns, they never forget a feast there. I only come for the food.',
        },

        why   = 'For a few days nobody is in a hurry. It should be like that more often.',
    },

    {
        id    = 'undead',
        topic = 'weather_time',
        first = true,
        asks  =
        {
            '(it is |almost |nearly |getting )+(night|dark)',
            '(undead|skeletons|ghosts|ghouls|bogies|bogy) (come|are|will|at|out|spawn)',
            'careful',
            'be careful',
            'stay close',
            'dark (soon|already|here|out)',
        },

        loud =
        {
            'Oh, I know. I count the shadows, and when there is one too many I walk faster. Stay close to me, and let us not get hurt: they smell blood.',
        },

        quiet =
        {
            'I see it. We keep to the road, and we do not stop.',
        },

        why   = 'They feel it when you are wounded. So eat, rest, and then go.',
    },

    {
        id    = 'homeweather',
        topic = 'weather_time',
        first = true,
        asks  =
        {
            '(weather|rain|snow|sunny|cold|hot|warm) * (where you (are|come) from|at home|in your (town|city|home)|back home)',
            '(does|did) it (ever |even |really )?(snow|rain) *',
        },

        loud =
        {
            'In {city}? It does what it wants, and then everybody talks about it until it changes. We do not get much snow. When I saw it for the first time, I thought that somebody had torn a pillow.',
        },

        quiet =
        {
            'Mild, mostly. Snow you find in the far north, in Beaucedine and Xarcabard. I saw it there for the first time.',
        },

        why   = 'When the weather is always the same you have to go and look for another one. So I did.',
    },

    {
        id    = 'willrain',
        topic = 'weather_time',
        first = true,
        asks  =
        {
            '(think|will|gonna|going to|going|might|is it|it is) (it )?(will |going to |gonna )?(rain|snow|storm|clear up)( today| later| soon| tomorrow| tonight)?',
        },

        loud =
        {
            'My knee says yes, my hat says no, and the hat is usually wrong. I would take a coat.',
        },

        quiet =
        {
            'It looks like it. I would not bet on it.',
        },

        why   = 'The birds fly low. Or they are lazy. It is hard to say with birds.',
    },

    -- life
    {
        id    = 'pray',
        topic = 'life',
        first = true,
        asks  =
        {
            '(do you|you|ever) (pray|believe in (god|altana|gods|the goddess|heaven|an afterlife|something))',
            '(god|religion|religious|goddess)',
        },

        loud =
        {
            'Before big fights, yes, quickly and with one eye open. And afterwards I say thank you. My grandmother would want it longer.',
        },

        quiet =
        {
            'Sometimes. Not with words. I look up for a moment.',
        },

        why   = 'It does not cost anything, and it makes you stand still.',
        back  = 'And you? You do not have to tell me.',
    },

    {
        id    = 'badcookme',
        topic = 'life',
        first = true,
        asks  =
        {
            'i (cannot|can not|never could|am terrible at|suck at|burned|burnt|ruined) (to )?(cook|cooking|the (rice|dinner|food|toast|water|pasta|cake|eggs|chicken)|dinner|my (food|dinner))',
            '(burned|burnt) (the|my) (rice|dinner|food|toast)',
        },

        loud =
        {
            'Ha! I once burned a soup. A soup! It was mostly water. We ate bread that day and agreed never to talk about it.',
        },

        quiet =
        {
            'It happens. Scrape off the black part and call it smoked.',
        },

        why   = 'Fire only has two moods: out, and too much.',
        yes   = 'Start with eggs. Eggs forgive a lot.',
    },

    {
        id    = 'parentsknow',
        topic = 'life',
        first = true,
        asks  =
        {
            '(do|did|does) your (parents|family|mother|father|mom|dad) (know|mind|worry|approve|like)',
        },

        loud =
        {
            'They know that I am "travelling". I left out the part with the teeth. I think they guess it, because they always send bandages.',
        },

        quiet =
        {
            'They know. They do not ask, and I do not tell. We write about the weather.',
        },

        why   = 'If I told them everything, they would not sleep. So I write about food.',
    },

    {
        id    = 'saidhi',
        topic = 'life',
        first = true,
        asks  =
        {
            '(wants|want|says|said|told me) (to )?(say|tell you) (hi|hello|hey)',
            'say (hi|hello) to (my|them|him|her|everyone)',
            '(hii|heyy)$',
        },

        loud =
        {
            'Hello, you! Come closer, I have a secret: {player} is my favourite. Do not tell {player}.',
        },

        quiet =
        {
            'Hello there, small person. Or large person. I can not see you.',
        },
    },

    {
        id    = 'kidsasleep',
        topic = 'life',
        first = true,
        asks  =
        {
            '(they are|kids are|he is|she is|baby is|kid is) (asleep|sleeping|in bed|finally asleep|awake|up)',
            'put (the )?(kids|baby) to (bed|sleep)',
            '(one|baby|kid|he|she) (just )?woke up',
        },

        loud =
        {
            'Then whisper! That quiet is worth more than any treasure. Put your feet up before somebody needs water.',
        },

        quiet =
        {
            'Good. Breathe out. This is your hour.',
        },

        more  = 'How old are they? Mine would be the kind who climb on roofs.',
    },

    {
        id    = 'twokids',
        topic = 'life',
        first = true,
        after = 'kidsasleep',
        asks  =
        {
            '#',
            'i have (two|three|one|four|2|3|1|4)',
        },

        loud =
        {
            'That is a whole party already! And you are tank, healer and cook. I take my hat off.',
        },

        quiet =
        {
            'Then you are never alone, and never rested. I think it is worth it.',
        },
    },

    -- joke
    {
        id    = 'yourmum',
        topic = 'joke',
        first = true,
        exact = true,
        asks  =
        {
            '(your|yo) (mum|mom|mama|momma|mother|mum) * (so|fat|slow|ugly|old)',
            '^(your|yo) (mum|mom|mama|momma|mother)$',
            'deez nuts',
            'thats what she said',
            'that is what she said',
        },

        loud =
        {
            'My mother would like you. And then she would make you wash the dishes, and you would do it.',
        },

        quiet =
        {
            'Leave her out of it. She fights better than both of us.',
        },

        back  = 'Yours told me to be nice to you. So I am.',
    },

    {
        id    = 'fingernose',
        topic = 'joke',
        first = true,
        asks  =
        {
            'pull my finger',
            'got your nose',
            '(boo|peekaboo)$',
            'made you look',
            'your shoe is untied',
            'what is that (behind|on) you',
            'look (behind|over there)',
        },

        loud =
        {
            'Ha! How old are you, six? Do it again!',
        },

        quiet =
        {
            'I have little brothers in my head already. No.',
        },

        why   = 'You never grow out of it. You only get better boots.',
    },

    {
        id    = 'aprilfool',
        topic = 'joke',
        first = true,
        asks  =
        {
            'april fool',
            'gotcha',
            'got you',
            '(i was |just |only )?(kidding|lying|joking|a joke|a prank)',
            '(i )?(tricked|fooled|pranked) you',
            'not really',
            'i lied',
        },

        loud =
        {
            'You! I believed every word! I had already told two people! I will get you back for that, when you least expect it.',
        },

        quiet =
        {
            'I knew it. I knew it the whole time. Mostly.',
        },

        why   = 'You have a very honest face. It should be forbidden.',
    },

    {
        id    = 'laughingatme',
        topic = 'joke',
        first = true,
        asks  =
        {
            '(are you )?laughing (at|with) me',
            '(are you|you) (making fun|mocking|teasing|kidding|joking)',
        },

        loud =
        {
            'With you! Always with you. And sometimes a little bit next to you.',
        },

        quiet =
        {
            'With you. I would not dare the other one.',
        },
    },

    {
        id    = 'short',
        topic = 'joke',
        first = true,
        exact = true,
        asks  =
        {
            'you are (so |really |very |pretty |too )?(short|small|tiny|tall|big|huge|fat|skinny|old|young|loud|quiet|slow|fast)',
            'almost stepped on you',
            'did not see you (down )?there',
            '(how is the|hows the) (weather|air) (up|down) there',
        },

        loud =
        {
            'And yet I am the one you looked for! Good things come in every size. Trouble, too.',
        },

        quiet =
        {
            'Somebody has to be. I do not hit my head, and I find all the dropped coins.',
        },

        back  = 'And you are exactly as tall as your stories.',
    },

    {
        id    = 'whowins',
        topic = 'joke',
        first = true,
        run   = 'whowins',
        asks  =
        {
            'who (would|will|do you think would) win',
            '(could|can) (you|i) (beat|take|fight|win against)',
            '(me|you|him) or (a |the )',
            '(rather|prefer) (fight|be|have|eat|live)',
            'would you rather',
        },
    },

    {
        id    = 'poem',
        topic = 'joke',
        first = true,
        asks  =
        {
            'roses are red',
            '(a|my|little) (poem|haiku|rhyme|song)',
            'write me a',
            'sing (me )?(a|something|for)',
            'recite',
        },

        loud =
        {
            'Bravo! Now mine: "The sun is high, the road is long, my boots are wet, my socks smell strong." Thank you, thank you. I am here all week.',
        },

        quiet =
        {
            'That was nearly beautiful. I would have left out the last line.',
        },

        back  = 'Roses are red, a crab has two claws, I like how you talk, and I like how it was.',
    },

    {
        id    = 'mydeadjoke',
        topic = 'joke',
        first = true,
        asks  =
        {
            'i was dead',
            '(she|he|they) (still )?(did not|didnt) (get|laugh|raise)',
            'nobody laughed',
            'tough crowd',
        },

        loud =
        {
            'Ha! Lying there, telling jokes to your own healer! That is the spirit. Well. That was the spirit, I suppose.',
        },

        quiet =
        {
            'I laughed. Late, but I laughed.',
        },
    },

    {
        id    = 'notlaughing',
        topic = 'joke',
        first = true,
        after = 'telljoke',
        asks  =
        {
            '(not|no) (even )?(a )?(smile|funny|laugh|laughing)',
            '^(still )?(nope|no|nothing)$',
            'try (again|harder)',
            '(was )?(a )?(bit|little|kind of|actually) funny',
            '(never|did not) (say|said)',
            'pay (up|me)',
        },

        loud =
        {
            'I saw it! There, at the corner of your mouth! That counts, and I want it in writing.',
        },

        quiet =
        {
            'Your mouth says no, but your shoulders moved.',
        },

        more  = 'I have worse ones. Much worse. Do not make me use them.',
    },

    {
        id    = 'yourturn',
        topic = 'joke',
        first = true,
        run   = 'joke',
        asks  =
        {
            '(ok |now |its |it is )*(your|ur) (turn|go)',
            'tell me one( then)?',
            'you (tell|do|say) one',
            'now you',
        },
    },

    {
        id    = 'explainjoke',
        topic = 'joke',
        first = true,
        after = 'telljoke',
        asks  =
        {
            '(do not|dont|did not) (get|understand) (it|that)',
            'explain',
            'what does that mean',
        },

        loud =
        {
            'Say it again, slowly, and look at the last word. No? Then wait until tonight. It always arrives in bed.',
        },

        quiet =
        {
            'If I explain it, it dies. Let it sleep a bit.',
        },
    },

    {
        id    = 'terriblejoke',
        topic = 'joke',
        first = true,
        asks  =
        {
            '(that is|thats|so|it is|was) (so |really |just )?(terrible|awful|bad|horrible|lame|stupid|dumb|dead)$',
            '^(oh|ohh)$',
            'i hate (it|you|that) (laugh|so much)',
            '^(groan|boo|ugh no)',
        },

        loud =
        {
            'Thank you, thank you! The worse, the better, that is the law.',
        },

        quiet =
        {
            'I am a little proud of it.',
        },
    },

    {
        id    = 'prove',
        topic = 'joke',
        first = true,
        asks  =
        {
            '(prove|show) (it|me)$',
            'prove it',
            '^oh yes( yes)?$',
            'says who',
            '^you wish$',
            'in your dreams',
            'make me$',
            'try me',
            'bring it( on)?',
            'is that all',
            'my turn',
        },

        loud =
        {
            'Gladly! Stand there. No, a bit further left, behind that large rock, where I can not see you. Ready? See, nobody has ever been braver than you behind that rock.',
        },

        quiet =
        {
            'Later. When nobody is looking, so that you can keep your good name.',
        },
    },

    {
        id    = 'hitlike',
        topic = 'joke',
        first = true,
        asks  =
        {
            'you (hit|fight|swing|run|throw|punch|walk|talk) (like|slower than|worse than|weaker than) (a |my |an )',
        },

        loud =
        {
            'That is called saving my strength! You will see the rest when it matters. Or you will not. It is that fast.',
        },

        quiet =
        {
            'And it still hurt, did it not?',
        },
    },

    {
        id    = 'truce',
        topic = 'joke',
        first = true,
        asks  =
        {
            'truce',
            'peace$',
            'i surrender',
            'you win',
            '(ok|fine|alright) (ok |fine )?(you win|i give|peace|enough|stop)',
        },

        loud =
        {
            'Truce! We shake hands, I fetch {drink}, and we tell everyone that it was a draw.',
        },

        quiet =
        {
            'Truce. It was a good fight. You have a sharp tongue.',
        },
    },

    -- travel
    {
        id    = 'waitme',
        topic = 'travel',
        first = true,
        asks  =
        {
            'wait (for me|up)',
            'slow down',
            '(you are|go|going|walk|walking) too fast',
            'i am (so )?slow',
            'cannot keep up',
            '(where did|where) you go$',
            'dont leave me',
            'do not leave me',
        },

        loud =
        {
            'I am right here, take your time! I tell everyone that I am looking at the view, and you come when you come.',
        },

        quiet =
        {
            'I am waiting. There is no race.',
        },

        why   = 'I have been the slow one. You only remember who waited.',
    },

    {
        id    = 'alone',
        topic = 'travel',
        first = true,
        asks  =
        {
            '(do not|dont|scared to|hate to|hate) (want to|wanna)?(walk|go|be|travel|run) * alone',
            '(walk|come|go) (me|with me) (back|home|there|through)',
            'back (through|thru) there',
        },

        loud =
        {
            'Then you do not. Say "join me" and I walk next to you, and if something jumps out it has to jump over me first.',
        },

        quiet =
        {
            'You are not alone. Say "join me", and we go together.',
        },

        why   = 'Everybody is braver with a second pair of boots on the road.',
    },

    {
        id    = 'maze',
        topic = 'travel',
        first = true,
        run   = 'stuck',
        asks  =
        {
            '(where|find|what|which way) * (exit|way out|out of here)',
            '(stupid |this )*(maze|labyrinth)',
            '(stuck|trapped) (in|down|at) (a |the |this |here)',
            'how do i get out',
        },
    },

    {
        id    = 'headed',
        topic = 'travel',
        first = true,
        run   = 'doing',
        asks  =
        {
            'where (are|will|do|did) you (headed|heading|off to|going|been|want to go|live|stay|go)',
            '(you )?going (somewhere|anywhere)',
            'headed (somewhere|anywhere|to)',
        },
    },

    {
        id    = 'overbridge',
        topic = 'travel',
        first = true,
        asks  =
        {
            '(what is|whats) (on the other side|over there|behind|that (way|thing|building|place|huge|big)|past|beyond|up there|down there)',
            'what is this place',
        },

        loud =
        {
            'More of the same at first, and then the thing that you will talk about for a week. Ask me about this place by its name and I tell you what I know. Or we go and look!',
        },

        quiet =
        {
            'I would have to look myself. Shall we? Slowly.',
        },

        why   = 'The best places I know I found because I did not know what was there.',
    },

    {
        id    = 'rentchoco',
        topic = 'travel',
        first = true,
        asks  =
        {
            '(rent|hire|get|find|nearest) * (chocobo|chocobos|stable|stables|ride)',
        },

        loud =
        {
            'There are stables in the three nations and in Jeuno, and at the crossings out in the wild, like in La Theine or Konschtat. Look for the smell. You need your license first, and gil for the ride.',
        },

        quiet =
        {
            'At the stables in every big town, and at the crossings out on the plains. You need the license.',
        },

        why   = 'On foot it is a walk. On a chocobo it is a song.',
    },

    {
        id    = 'hpgo',
        topic = 'travel',
        first = true,
        asks  =
        {
            '(home point|homepoint|hp) (here|first|or|now)',
            '(rest|stop|home point|camp|break) * or (keep|go|going|continue)',
            'keep going',
        },

        loud =
        {
            'Home point first! I have walked the same road twice because of pride. Never again.',
        },

        quiet =
        {
            'Touch the home point. It takes a moment, and it saves an evening.',
        },

        why   = 'You always fall on the one day when you did not.',
    },

    {
        id    = 'findmob',
        topic = 'travel',
        asks  =
        {
            'where (can|do|are) (i|we|the|all)?( _)?( _)?(rams|sheep|crabs|crawlers|bees|tigers|lizards|rarabs|rabbits|goblins|orcs|bats|worms|beetles|skeletons|mandragoras|leeches|birds|bugs|fish)',
            'any (rams|sheep|crabs|crawlers|bees|tigers|lizards|rarabs|rabbits|goblins|orcs|bats|worms|beetles|skeletons|mandragoras|leeches|birds|bugs|fish)',
            '(rams|sheep|crabs|crawlers|bees|tigers|lizards|rarabs|rabbits|goblins|orcs|bats|worms|beetles|skeletons|mandragoras|leeches|birds|bugs|fish) (around here|nearby|live|spawn|hang out)',
        },

        loud =
        {
            'If you need something they carry, ask me for that thing by name, and I tell you who drops it and where! They move around, but not far.',
        },

        quiet =
        {
            'Tell me what you need from them, by name. Then I know where to look.',
        },
    },

    {
        id    = 'zonelevel',
        topic = 'travel',
        first = true,
        run   = 'zonelevel',
        asks  =
        {
            '(what|which|good) level (for|is|do i need|should i be|to)',
            'level (for|range)',
            '(can|could|should) i (go|solo|survive|level) (to|in|at|there)',
        },
    },

    -- craft
    {
        id    = 'breaks',
        topic = 'craft',
        first = true,
        run   = 'craftfail',
        asks  =
        {
            '(broke|broken|break|lost|failed|ruined) (#|two|three|my|the|a|all|another|every)?( more)?(synth|synths|in a row|ingot|ingots|crystal|materials|hq|stack)',
            'synth (fail|fails|failed|broke)',
        },
    },

    {
        id    = 'bait',
        topic = 'craft',
        first = true,
        asks  =
        {
            '(bait|lure|rod) (for|do|should|to|is)',
            '(what|which|best) (bait|lure|rod)',
            '(moat|gold|black|forest) (carp|fish)',
            'catch (a |the )?(carp|fish|trout|bass|eel)',
        },

        loud =
        {
            'Insect paste or little worms for the small fish in the moats and ponds! For bigger ones use a minnow or a fly, and a rod that does not snap when it gets serious.',
        },

        quiet =
        {
            'Insect paste or little worms for carp. Be patient, and do not pull too early.',
        },

        why   = 'Every fish has one thing it can not say no to. They are like us.',
    },

    {
        id    = 'desynthfor',
        topic = 'craft',
        first = true,
        asks  =
        {
            '(can|could|will|would) you (desynth|take apart|break down|dismantle)',
        },

        loud =
        {
            'That one you have to do yourself: a lightning crystal, the thing, and a brave heart. You may get something good out of it, or a sad little heap.',
        },

        quiet =
        {
            'You need a lightning crystal and some skill in the craft that made it. Do not do it with anything you love.',
        },
    },

    {
        id    = 'mining',
        topic = 'craft',
        first = true,
        asks  =
        {
            '(best|good|where|a) (place|spot|can i|do i|to|zone)*(to )?(mine|log|harvest|excavate|gather wood|chop|dig)',
            'where (can|do) (i|you|we) (mine|log|harvest|dig|get (wood|ore|logs|arrowwood))',
            '(pickaxe|hatchet|sickle)',
            'how do (you|i) get (wood|ore|logs)',
        },

        loud =
        {
            'Mining: Zeruhn Mines and Palborough for a start, with a stack of pickaxes, because they break. For wood take a hatchet to East Ronfaure or Jugner, and for harvesting a sickle to Giddeus. Look for the little spots you can touch.',
        },

        quiet =
        {
            'Pickaxe and the Zeruhn Mines. Hatchet and Jugner Forest. Sickle and Giddeus. Take more of them than you think.',
        },

        why   = 'It is honest work. You hit a stone, and sometimes it pays you.',
    },

    {
        id    = 'losingmind',
        topic = 'craft',
        first = true,
        asks  =
        {
            '(losing|lost|lose) my (mind|sanity|patience|temper)',
            '(driving|drives|going) (me )?(crazy|insane|mad|nuts)',
            'so (close|tedious|slow)',
        },

        loud =
        {
            'Put it away for an hour! I mean it. Go and hit something, or eat something, and then come back. It will still be annoying, but you will be stronger.',
        },

        quiet =
        {
            'Stop for today. Nobody gives you a medal for the last ten.',
        },

        why   = 'The last levels are always the longest. Everybody who finished them looked like you do now.',
    },

    {
        id    = 'guildwhere',
        topic = 'craft',
        first = true,
        run   = 'guildwhere',
        asks  =
        {
            'where (is|are|do i find) (the |a |your )?(cooking|smithing|alchemy|bonecraft|clothcraft|goldsmithing|leathercraft|woodworking|fishing|fishermens|fishermans)( guild| guilds| shop)?$',
            '(guild|guilds) (is|are|open|closed|in|where)',
            '(cooking|smithing|alchemy|bonecraft|clothcraft|goldsmithing|leathercraft|woodworking|fishing) guild',
        },
    },

    {
        id    = 'crafttorn',
        topic = 'craft',
        first = true,
        asks  =
        {
            '(torn|choose|choosing|deciding|decide|cannot decide|pick|between) * (cooking|alchemy|smithing|clothcraft|bonecraft|leathercraft|goldsmithing|woodworking)',
        },

        loud =
        {
            'Ask yourself what you would still do on a bad day! {craft} is mine, and I complain about it with love. But if one of them is cooking: take that, you can eat the mistakes.',
        },

        quiet =
        {
            'Take the one whose smell you like. You will have it in your clothes for years.',
        },

        why   = 'Skill comes by itself. Wanting to does not.',
        back  = 'I began with the one that was closest to my door. It was cold outside.',
    },

    {
        id    = 'crafttried',
        topic = 'craft',
        first = true,
        asks  =
        {
            '(tried|gave up|quit|stopped|hated|used to do|started|leveled|doing) (on )?(cooking|alchemy|smithing|clothcraft|bonecraft|leathercraft|goldsmithing|woodworking|crafting|fishing)',
        },

        loud =
        {
            'Everybody has one of those! Mine is in a box under the bed and looks at me. But it waits for you, and what you learned stays in your hands.',
        },

        quiet =
        {
            'It does not run away. If you want it back, begin with the easy things again.',
        },

        more  = 'If you like, say "teach me" and the craft, and I find you the next thing to make.',
        yes   = 'Then go back to it! Small steps, and a lot of swearing.',
    },

    {
        id    = 'charge',
        topic = 'craft',
        first = true,
        asks  =
        {
            'how much (would|do|will|does|for) (you|it|i|all|that|this|them)( _)*( charge| cost| want)?',
            'what (do|would) you (want|charge|take) for',
            '(your|whats the) price',
            'what do i owe',
            'how much (you|do you) think',
        },

        loud =
        {
            'For you? A seat by the fire, and that you laugh at my next joke. I can not buy anything nice with that, but I like it better.',
        },

        quiet =
        {
            'Nothing. Well. You may buy me {drink} one day.',
        },

        why   = 'If I took money for it I would have to be good at it.',
    },

    {
        id    = 'robberyprice',
        topic = 'craft',
        first = true,
        after = 'charge',
        asks  =
        {
            '(robbery|too much|expensive|(rip off|ripoff)|no way|myself)',
        },

        loud =
        {
            'All right, all right, half a laugh! You drive a hard bargain.',
        },

        quiet =
        {
            'Then we leave it at thank you.',
        },
    },

    {
        id    = 'doitmyself',
        topic = 'craft',
        first = true,
        asks  =
        {
            '(i will|i am going to|ill) (do|make|get|craft|find) (it|them|this|one) (myself|alone|on my own)',
        },

        loud =
        {
            'That is the spirit! And if it explodes, I was never here.',
        },

        quiet =
        {
            'Good. And if you get stuck, come back. I will not say anything.',
        },
    },

    -- food
    {
        id    = 'oddeat',
        topic = 'food',
        first = true,
        asks  =
        {
            'who eats',
            '(eww|ew|yuck|gross|disgusting|nasty)',
            '(rabbit|rarab) tail',
            'i (would|had) rather starve',
            'taste (good|bad|like|nice)',
            'does it taste',
            '(is it|does it) (any )?(good|tasty)',
        },

        loud =
        {
            'If you close your eyes, hold your nose and think of somewhere else: delicious! No? More for me.',
        },

        quiet =
        {
            'You get used to it. Hunger is the best cook.',
        },

        why   = 'You eat what you can carry, and then you learn to like it.',
    },

    {
        id    = 'judge',
        topic = 'food',
        first = true,
        asks  =
        {
            '(do not|dont) judge( me)?',
            '(pizza|cake|cookies|ice cream|chips|candy) for (breakfast|dinner|lunch)',
            'guilty pleasure',
        },

        loud =
        {
            'Me, judge? I had cold stew with my hands this morning, standing up. You are a king.',
        },

        quiet =
        {
            'There is no wrong time for that. Only a wrong amount.',
        },

        yes   = 'Exactly! More people should live like us.',
    },

    {
        id    = 'foodwear',
        topic = 'food',
        first = true,
        asks  =
        {
            '(food|buff|meal|effect) * (wear off|wears off|lose|lost|gone|stay|stays|last|lasts)',
            '(lose|keep) (my |the )?(food|meal|buff)',
        },

        loud =
        {
            'It stays with you for half an hour or longer. But if you fall down, it is gone, and your pride with it. So take a second one along!',
        },

        quiet =
        {
            'Half an hour, longer for a big meal. But it is gone when you fall. Carry a spare one.',
        },
    },

    {
        id    = 'lastmeal',
        topic = 'food',
        first = true,
        asks  =
        {
            'last (meal|supper|dinner)',
            '(only|just) eat one (thing|food)',
            'one (food|meal|dish) for (the rest|ever)',
            '(desert|deserted) island',
        },

        loud =
        {
            '{food}, made by somebody who loves me, and too much of it. And then a second helping, because who is going to stop me?',
        },

        quiet =
        {
            '{food}. Slowly. With the window open.',
        },

        why   = 'It is never about the food. It is about whose kitchen it was.',
        back  = 'And yours? Choose well, we only do this once.',
    },

    {
        id    = 'selbinafood',
        topic = 'food',
        first = true,
        asks  =
        {
            '(have you |ever |you )(tried|eaten|had|tasted) (the |a |that )?_',
            '(stuff|food|milk|fish|cheese|soup) (they|you|from|in) (sell|eat|make|have|get)?',
        },

        loud =
        {
            'I have tried nearly everything that did not run away! That one I would eat again. Ask me next to a well, though.',
        },

        quiet =
        {
            'I think so. It was either very good or very spicy. I remember crying.',
        },

        back  = 'You should. Life is short, and the plates are small.',
    },

    {
        id    = 'irlfood',
        topic = 'food',
        first = true,
        asks  =
        {
            'weird that i want to (try|eat|taste) *',
            '(is it|am i) weird (that|if|to|for)',
        },

        loud =
        {
            'Not weird at all! I would do the same, and then want the recipe. Roast it slowly, with too much salt, and eat it with your fingers.',
        },

        quiet =
        {
            'No. The best ideas begin like that.',
        },

        why   = 'Who decided what is weird? Somebody boring, I bet.',
    },

    {
        id    = 'smells',
        topic = 'food',
        first = true,
        asks  =
        {
            '(smells|smell) (so |really )?(good|nice|great|amazing|delicious)',
            '(is that|are you cooking|you making|what is in the) (soup|stew|food|pot|dinner)',
            '^(mm|yum|yummy|delicious)',
        },

        loud =
        {
            'It is! Well, it wants to be soup. Sit down, there is a second spoon. It has been waiting for somebody.',
        },

        quiet =
        {
            'Soup. There is enough. Mind the pot, it is hot.',
        },

        why   = 'Onions. Everything that begins with onions makes people friendly.',
    },

    {
        id    = 'foodfight',
        topic = 'food',
        first = true,
        run   = 'foodadvice',
        asks  =
        {
            'what (food|meal|dish) (do you|should i|is best|to) (eat|use|for) *',
            'what do you eat (when|before|for|in)',
        },
    },

    -- romance
    {
        id    = 'notmeet',
        topic = 'romance',
        first = true,
        asks  =
        {
            '(should not|shouldnt|dont think we should|do not think we should|cannot|stop) (see|seeing|meet|meeting|be with) (each other|you|me)( anymore)?',
            'it is not you',
            'we need to talk',
            'i met someone( else)?',
            '(lets|let us) just be friends',
        },

        loud =
        {
            'Oh. That came from the side. I will not hold on to your sleeve. But tell me once, honestly: did I do something wrong?',
        },

        quiet =
        {
            'I see. Thank you for saying it to my face. I am still here, if you need somebody to walk with.',
        },
    },

    {
        id    = 'wereflirting',
        topic = 'romance',
        first = true,
        run   = 'innocent',
        asks  =
        {
            '(were|are|was) (you|that) (flirting|talking|looking|dancing|smiling|laughing) (with|to|at) (her|him|them|that|those|another|someone)',
            'you (were|are) (talking|flirting|smiling|with) (to |with |at )?(him|her|them)',
            'who (is|was) (she|he|that|that guy|that girl)$',
            'just (a )?(friends|friend)( yes| then| right)?$',
            'are you (mad|angry|upset|cheating|lying)( at me| to me)?',
        },
    },

    {
        id    = 'thing',
        topic = 'romance',
        first = true,
        run   = 'rank',
        asks  =
        {
            '(are we|so are we|we are) (like |kind of |now )?(a (thing|couple)|dating|together|official|an item)',
            'what are we( now)?$',
        },
    },

    {
        id    = 'yourtype',
        topic = 'romance',
        first = true,
        asks  =
        {
            '(what|which) (kind|type|sort) of (guy|guys|girl|girls|man|men|woman|women|person|people|partner) (do|are|is)',
            '(your|ur) type',
            '(what do you|you) look for in',
            'ideal (man|woman|partner|date)',
        },

        loud =
        {
            'Somebody who laughs before I get to the end, who waits when I am slow, and who can cook one thing. One! I do not ask for much.',
        },

        quiet =
        {
            'Somebody calm. Somebody who means what they say. And they should like animals.',
        },

        why   = 'You can learn to like a face. A kind heart you notice after two minutes.',
        back  = 'And yours? Be honest, I can take it.',
    },

    {
        id    = 'league',
        topic = 'romance',
        first = true,
        asks  =
        {
            'out of my (league|class)',
            'too (good|pretty|beautiful|hot|cool) for me',
            '(no|any|a) chance with',
            '(she|he|they) (would never|never)',
        },

        loud =
        {
            'Nobody is out of your league, they only stand on higher boots! Say something honest and not too clever. That confuses everyone, and then they like you.',
        },

        quiet =
        {
            'No. They only look like that from far away. Go and say hello.',
        },

        why   = 'The proud ones are bored. They have been waiting for somebody who is not afraid.',
    },

    {
        id    = 'lsgirl',
        topic = 'romance',
        first = true,
        asks  =
        {
            '(there is|i met|i know) (this|a|one|some) (girl|guy|boy|woman|man|person) *',
            '(she|he) is (a |an |so |really |super |very )*(funny|cute|nice|pretty|smart|sweet|kind|beautiful|hot|amazing)',
            '(do not|dont|not) know if (she|he|they) (likes|like|loves|feels)',
            'does (she|he) like me',
            '(she|he) (smiled|looked|laughed|waved|talked)',
        },

        loud =
        {
            'Ooh! Sit. Tell me all of it, from the first word. You are already smiling, do you know that?',
        },

        quiet =
        {
            'And now you think about what to say, for three days. Just ask if they want to go hunting with you.',
        },

        why   = 'People who make you laugh are rarer than any drop.',
        more  = 'Ask them for something small: a walk, a hunt, one evening. If they say yes before you finish, you know.',
    },

    {
        id    = 'sayno',
        topic = 'romance',
        first = true,
        asks  =
        {
            'what if (she|he|they) (says|say|hates|hate|laughs|laugh|leaves|leave|does not|do not|dont|doesnt|rejects) *',
            'what if (i|it) (fail|fails|lose|mess|goes wrong|is bad|does not work)',
        },

        loud =
        {
            'Then it hurts for a week, and I sit next to you the whole time with {food2}. But what if it goes well? Nobody ever asks that.',
        },

        quiet =
        {
            'Then you know, and you can breathe again. Most of the time people are kinder than we fear.',
        },

        why   = 'In your head you have already lost ten times. Outside it has not even started.',
    },

    {
        id    = 'saidyes',
        topic = 'romance',
        first = true,
        trust = 1,
        asks  =
        {
            '(she|he|they) said (yes|ok|sure)',
            '(got|have) a date',
            '(she|he|they) (likes|loves) me( back| too)?',
            'we (kissed|are dating|are together|got together|got engaged)',
        },

        loud =
        {
            'YES! {player}! I am going to shout it over the whole valley! Tell me everything. What did you say? What did they say? What will you wear?',
        },

        quiet =
        {
            'I knew it. Look at you. I am so happy for you.',
        },

        yes   = 'Go, go! And take flowers. Real ones, not from my hat.',
    },

    {
        id    = 'taken',
        topic = 'romance',
        first = true,
        asks  =
        {
            '(someone|somebody|a person|people) like you (would|should|must) *',
            '(surprised|thought) you (are|were|would be) (single|taken)',
            'making (this|it) (weird|awkward)',
            '(was|is|am) (that|this|i) (too )?(weird|personal|awkward|much)',
        },

        loud =
        {
            'You are very sweet, and not weird at all. I talk to sheep, I am in no position to judge.',
        },

        quiet =
        {
            'It is all right. It was a nice thing to say. I just do not know what to do with my face now.',
        },
    },

    {
        id    = 'asksomething',
        topic = 'romance',
        first = true,
        asks  =
        {
            '(can|may|could) i ask (you )?(something|a question|you)',
            '(got|have|i have) a question',
            'quick question',
            '(question|ask) (for you|something)',
        },

        loud =
        {
            'You may ask anything! If it is about how many I have eaten, the answer is two.',
        },

        quiet =
        {
            'Go on. I will answer if I can.',
        },

        yes   = 'Then out with it!',
    },

    -- naughty
    {
        id    = 'darkcorner',
        topic = 'naughty',
        first = true,
        exact = true,
        run   = 'crude',
        asks  =
        {
            '(dark|quiet) (corner|alley|cave|place) (wink)?',
            '(lets|let us) (go )?(somewhere|find somewhere|get a room)',
            '(come|go) (behind|into) the (bush|bushes|tent)',
            'your (tent|room)',
            'sleep naked',
            '(you|your) (naked|(nudes|nude))',
        },
    },

    {
        id    = 'hottest',
        topic = 'naughty',
        first = true,
        asks  =
        {
            '(hottest|sexiest|prettiest|cutest|most beautiful|best looking|handsomest) (npc|person|guy|girl|man|woman|one|race|job|character|in)',
            'who is (hot|hotter|cuter|prettier)',
        },

        loud =
        {
            'The smith in Bastok, with the arms. Or the one who sells melons in Jeuno. I buy so many melons. I do not even like melons.',
        },

        quiet =
        {
            'I do not look. All right, I look. There is a guard at the gate in {city}. That is all I say.',
        },

        why   = 'It is in how they laugh. And a bit in the shoulders.',
        back  = 'And you? You started it!',
    },

    {
        id    = 'wetorc',
        topic = 'naughty',
        first = true,
        exact = true,
        asks  =
        {
            'you (smell|stink|reek|look) (like|worse than)',
            'like a wet',
            'you (need|could use) a (bath|shower|wash)',
        },

        loud =
        {
            'That is the smell of hard work! And of the swamp. And of the thing that lived in the swamp.',
        },

        quiet =
        {
            'It rained, and I fell. Thank you for noticing.',
        },

        back  = 'You smell like somebody who stood behind me when it mattered.',
    },

    {
        id    = 'telleveryone',
        topic = 'naughty',
        first = true,
        asks  =
        {
            '(i am going to|im gonna|i will|ill) tell (everyone|them|her|him|people|your)',
        },

        loud =
        {
            'You would not! They would never stop. All right, what do you want? I have half a pie and my good name.',
        },

        quiet =
        {
            'Tell them. Nobody will believe you. I have a very serious face.',
        },

        back  = 'Then I tell them about you and the crab.',
    },

    {
        id    = 'noob',
        topic = 'naughty',
        first = true,
        exact = true,
        run   = 'insult',
        asks  =
        {
            '(you|your) (are )?(a |such a )?(noob|newb|nub|scrub|loser|coward|chicken|clown|joke|weirdo|nerd)',
            '^(noob|newb|scrub|loser|f off|get rekt|ez|l2p)$',
            'fuck off',
            '^f off',
        },
    },

    {
        id    = 'beer',
        topic = 'naughty',
        first = true,
        asks  =
        {
            '(on|had|having|drinking|drunk|after) (my |a )?(#|second|third|few|couple)?(th |nd |rd )?(beer|beers|wine|glass|drinks|whiskey|sake)',
            '(have|drink) (one|a drink|a beer) with me',
            '^boo$',
            '(besht|bestest)',
            'hic',
        },

        loud =
        {
            'Then I have to catch up with you! {drink} for me. To us, to dry boots, and to whoever invented chairs!',
        },

        quiet =
        {
            'One, because it is you. And then you drink a glass of water, and I watch.',
        },

        why   = 'It tastes better with company. Everything does.',
    },

    -- wishes
    {
        id    = 'backintime',
        topic = 'wishes',
        first = true,
        asks  =
        {
            'back in time',
            '(past|future) (if|or)',
            '(if you could )?(relive|go back)',
            'which (age|time|era)',
        },

        loud =
        {
            'To one evening at home, when everybody was still there and I was in a hurry to leave. I would sit down this time.',
        },

        quiet =
        {
            'To see the old world, before the war. Only for an afternoon. And I would bring a better hat.',
        },

        why   = 'You never know that it is the last time. That is the unfair part.',
        back  = 'And you? Where would you go?',
    },

    {
        id    = 'ruler',
        topic = 'wishes',
        first = true,
        asks  =
        {
            '(if )?(you|i) (ruled|were (king|queen|archduke|president|in charge)|owned|ran|could change)',
            '(king|queen|ruler) for a day',
            'what would you change',
        },

        loud =
        {
            'Free soup on Firesday, chairs at the auction house, and whoever shouts there has to carry other people\'s bags for a week. By evening they would chase me out, but what a day!',
        },

        quiet =
        {
            'Dry beds for everybody who sleeps at the gate. And less shouting. Then I would go home.',
        },

        why   = 'Those who rule never wait in line. That is why there are lines.',
    },

    {
        id    = 'worldends',
        topic = 'wishes',
        first = true,
        asks  =
        {
            '(world|everything) (ended|ends|end|is ending|blew up) *',
            'last (day|night) (on|of|alive)',
            '(only|just) one (day|hour|night) (left|to live)',
        },

        loud =
        {
            'Then I would fetch everybody I like, light the biggest fire you ever saw, and eat all the good things first. You would sit next to me. That is decided.',
        },

        quiet =
        {
            'Something quiet. A hill, a blanket, you telling me one more story. And no alarm.',
        },

        why   = 'When there is no tomorrow you find out quickly who you want at your fire.',
    },

    {
        id    = 'chocobname',
        topic = 'wishes',
        first = true,
        asks  =
        {
            'name (your|ur|my|a|the) (future |new |own |first )?(chocobo|horse|pet|dog|cat|baby|wyvern|carbuncle)',
            '(what|how) (should|would) (i|you) (name|call) (my|your|it|him|her|a)',
            'name (for|ideas)',
        },

        loud =
        {
            'Button! Or Lady Thunderfoot. Or Soup. You have to be able to shout it across a field without blushing, that is the only rule.',
        },

        quiet =
        {
            'Something short. Pip. You will shout it a lot.',
        },

        why   = 'A name sticks. I know somebody called Dumpling, and now they are forty.',
    },

    {
        id    = 'superp',
        topic = 'wishes',
        first = true,
        asks  =
        {
            '(superpower|super power|magic power|power would you)',
        },

        loud =
        {
            'To be in two places at once! One of me sleeps in, and the other one comes with you. We would argue about who gets which.',
        },

        quiet =
        {
            'To stop time for a moment. Not for anything big. Just to finish my tea.',
        },

        back  = 'And yours?',
    },

    {
        id    = 'trulyhappy',
        topic = 'wishes',
        first = true,
        asks  =
        {
            '(make|makes|made) you (truly |really |very )?(happy|sad|proud|smile|cry)',
            'what is happiness',
            '(secret|key) (to|of) (happiness|life)',
        },

        loud =
        {
            'A table that is too small for everybody who came. I think that is all. And {food}.',
        },

        quiet =
        {
            'Not having to leave in the morning. And nobody missing.',
        },

        why   = 'I had it once without noticing it. Next time I will notice.',
    },

    {
        id    = 'imaginetalk',
        topic = 'wishes',
        first = true,
        asks  =
        {
            '(if|what if|imagine if|imagine|wish) (chocobos|animals|monsters|crabs|dogs|cats|rarabs|sheep|mandragoras|trees) could (talk|speak|fly|dance)',
        },

        loud =
        {
            'They would never stop complaining! "You are heavier than last week." "I had the left path in mind." No, thank you, I want them to keep their secrets.',
        },

        quiet =
        {
            'Then I would have to apologise to a great many of them.',
        },

        why   = 'They have seen us when we thought that nobody was looking.',
    },

    {
        id    = 'dreamnight',
        topic = 'wishes',
        first = true,
        asks  =
        {
            'do you dream',
            '(what|have you) (did|do) you dream',
            '(dreams|dream) (about|of) (what|last night)',
            '(had|have) (a |the )?(weird|strange|bad|nice|good|crazy) (dream|nightmare)',
            'nightmare',
        },

        loud =
        {
            'Nearly every night! Mostly I am late for a ferry, and the captain is a sheep. I wake up angry at the sheep.',
        },

        quiet =
        {
            'Sometimes. I dream of home, and everything in it is a bit too big.',
        },

        why   = 'They say it is the day, washing its hands.',
        back  = 'And you? What was your last one?',
    },

    {
        id    = 'bettertomorrow',
        topic = 'wishes',
        first = true,
        asks  =
        {
            '(hope|wish|maybe) (tomorrow|next (week|time|year)|it) (is|will be|gets|goes) (better|good|ok|fine)',
            '(tomorrow|it) (will|gets|has to) (be |get )?better',
        },

        loud =
        {
            'It will be. It has to be, today already used up all the bad luck! Sleep first. I will keep watch.',
        },

        quiet =
        {
            'It often is. You see less far when you are tired.',
        },
    },

    -- smalltalk
    {
        id    = 'ding',
        topic = 'smalltalk',
        first = true,
        run   = 'celebrate',
        asks  =
        {
            '^ding( ding)*( #)?',
            '(i )?(hit|reached|dinged|just hit|made it to|am|finally) (level )?# (today|finally|now|yay|woo)',
            'level up$',
            'leveled up',
            '^# *(baby|yes|finally|ding)',
        },
    },

    {
        id    = 'meetname',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            'nice to meet (you|u) (i am|my name is|im)',
            '(hi|hello|hey) (i am|im) _$',
        },

        loud =
        {
            'And you! I am {name}, and I am better with faces than with names, so say it again when I forget.',
        },

        quiet =
        {
            'Good to meet you. {name}.',
        },
    },

    {
        id    = 'namemean',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(your|ur) name (mean|means|come|comes|from)',
            'what does * name',
            '(weird|strange|nice|cool|pretty|funny|cute|beautiful) name',
        },

        loud =
        {
            'My grandmother chose it. She said that it means "the one who comes back". I think she made that up so that I would.',
        },

        quiet =
        {
            'It was my grandmother\'s. I am still growing into it.',
        },

        why   = 'A name is the first present you get. You can not give it back, so you had better like it.',
        back  = 'And yours? Did somebody think about it for long?',
    },

    {
        id    = 'anyone',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(anyone|anybody) (alive|here|around|home|awake|there|up|on|want|wanna|need)',
            'is (anyone|anybody|someone) (here|there|around|alive|home)',
            'so (quiet|empty)( here| today)?',
        },

        loud =
        {
            'Me! I am here! You were the first voice today that did not want to eat me.',
        },

        quiet =
        {
            'Here. It is a quiet one today.',
        },

        yes   = 'Good. Stay a bit.',
    },

    {
        id    = 'jerk',
        topic = 'smalltalk',
        first = true,
        trust = 1,
        asks  =
        {
            'sorry (i was|for being|about) *',
            'i (was|am) (being )?(a )?(jerk|ass|asshole|mean|rude|idiot|dick|grumpy)( earlier| to you| before| today)?',
            'forgive me',
            'my apologies',
            'did not mean (to|it)',
        },

        loud =
        {
            'Oh, you. I forgot it after the first corner. But it is nice that you did not. Come here, we are good.',
        },

        quiet =
        {
            'Thank you for saying that. Not many do. We are fine.',
        },

        why   = 'Everybody has a day like that. Coming back afterwards is the hard part.',
    },

    -- about_you
    {
        id    = 'likejob',
        topic = 'about_you',
        first = true,
        asks  =
        {
            '(do you|you) (like|love|enjoy|hate) (your|being|playing|what you) (job|a |an |do|it)',
            'why did you (pick|choose|become|take|want) *',
            '(how come|why) (you are|are you) (a |an )?(_)( _)?$',
            'worst part',
            'best part',
            '(worst|best) thing about (it|being|your)',
        },

        loud =
        {
            'Most days I would not swap it for a castle! The best part is when it works and everybody looks at you. The worst part is that somebody has to wash all that out of the clothes.',
        },

        quiet =
        {
            'I do. It is the one thing where my hands know more than my head.',
        },

        why   = 'It chose me, I think. I picked up the thing and it did not feel like a thing.',
        more  = 'You learn it in a year, and then you spend ten years learning when not to do it.',
        back  = 'And you? You look at yours as if you had a secret.',
    },

    {
        id    = 'goodfight',
        topic = 'about_you',
        first = true,
        asks  =
        {
            '(are you|you) (any )?(good|strong|bad|better|useful|great) (at|in) (fighting|a fight|combat|this|it|tanking|healing)',
            '(best|hardest|worst|greatest|biggest|longest) (fight|battle|win|victory) (you|ever|of)',
            'how (strong|good) are you',
        },

        loud =
        {
            'There was one with a ram, in the rain, and I had already lost a boot. I won. I do not know how, and the ram does not know either. Ask me to come along, and see for yourself!',
        },

        quiet =
        {
            'I am still here, and some of them are not. I do not know another way to count.',
        },

        why   = 'You are never brave in the moment. You only tell it like that afterwards.',
        back  = 'And yours? I bet that it has teeth in it.',
    },

    {
        id    = 'hairself',
        topic = 'about_you',
        first = true,
        run   = 'outfit',
        asks  =
        {
            '(your|ur) (hair|outfit|clothes|dress|hat|armor|hat) (is|looks|are) (so |really |very |pretty )?(cool|nice|cute|pretty|great|amazing|awesome|lovely)( *)?',
            'did you do (it|that|your hair) yourself',
            'where did you get (it|that|your (outfit|hat|clothes|dress|hair))',
        },
    },

    {
        id    = 'goback',
        topic = 'about_you',
        first = true,
        asks  =
        {
            '(do|did|will|ever) you (ever )?(go|going|been|get) (back|home)( much| often| there| again)?',
            '(when|last time) * (home|back)',
            'visit (home|your family|them)',
        },

        loud =
        {
            'Not as often as I should. I always think "next month", and then it is winter. I send a letter and half of my gil, and they send socks.',
        },

        quiet =
        {
            'Sometimes. It gets smaller every time. Or I get bigger.',
        },

        why   = 'Because it is easier to miss them than to explain to them where I have been.',
    },

    -- player_feelings
    {
        id    = 'badday',
        topic = 'player_feelings',
        first = true,
        mood  = 'sad',
        trust = 1,
        asks  =
        {
            '(bad|rough|hard|long|terrible|awful|horrible|shit|shitty|crap|worst) (day|week|night|month|year|time)',
            '(need|want|just want) to (hit|punch|scream|cry)( something| someone)?',
            '(need|want) to (break|kill) (something|someone)$',
        },

        loud =
        {
            'Then come, I know a whole field of things that deserve it! You hit, I keep count, and nobody has to talk. And afterwards you tell me, if you like.',
        },

        quiet =
        {
            'Come. We hit something first, and talk later. Or we do not talk. I am here.',
        },

        why   = 'Sometimes the arms have to finish before the head can begin.',
    },

    {
        id    = 'lostexp',
        topic = 'player_feelings',
        first = true,
        mood  = 'sad',
        trust = 1,
        asks  =
        {
            '(lost|lose|losing) (#|all|so much|my|some|a lot of)(k )?(exp|experience|level|levels|points|hours|gil|everything)',
            'delevel',
            'deleveled',
            'delevelled',
            'lost a level',
            'i am done$',
            'so done( with this)?$',
        },

        loud =
        {
            'Oh no, {player}. That one really stings. Put the sword down for ten minutes, drink something, and then we get it back together. It is only numbers, and they know the way home.',
        },

        quiet =
        {
            'That hurts. I am sorry. Not now, but later: we go together, and it comes back faster than you think.',
        },

        more  = 'Everybody here has lost a whole evening like that. It is the ones who come back that you want in your party.',
    },

    {
        id    = 'workcrush',
        topic = 'player_feelings',
        first = true,
        mood  = 'sad',
        trust = 1,
        asks  =
        {
            '(work|job|school|life|everything|boss|my boss|stuff) (has been|is|was|keeps|blamed|yelled|screamed|stole|took|fired|got|said|hates|ruined|made) *',
            '(just )?work stuff',
            'blamed me',
            '(something|it|that) i (did not|didnt) do',
            '(was not|wasnt) (my fault|me)',
            '(he|she|they) (even )?(got|took) (the )?(applause|credit)',
        },

        loud =
        {
            'That makes me want to come over there with an axe. I will not, but I want you to know that I would! You know what you did and what you did not. Hold on to that.',
        },

        quiet =
        {
            'That is not fair, and you are right to be tired of it. You do not have to solve it tonight.',
        },

        why   = 'People like that are afraid that somebody notices how small they are.',
        more  = 'Write it down for yourself, what really happened. Then put it away, and stay here a while.',
    },

    {
        id    = 'changetopic',
        topic = 'player_feelings',
        first = true,
        asks  =
        {
            '(talk|speak) about something else',
            'change (the )?(subject|topic)',
            'enough (about|of) (that|this|me|it)',
            '(lets|let us) (not|forget) (talk |about )?(about )?(it|that|this)?',
        },

        loud =
        {
            'Gladly! So. Did I ever tell you that I was once chased by a sheep through half of La Theine? A SHEEP. In front of a girl I wanted to impress. It had a bell.',
        },

        quiet =
        {
            'Of course. Look up there, that cloud looks like a fat moogle. That is all I have been thinking about.',
        },

        more  = 'I ended up in a tree, and the sheep fell asleep under it. I was up there until the evening.',
    },

    {
        id    = 'escape',
        topic = 'player_feelings',
        first = true,
        trust = 1,
        asks  =
        {
            '(this|the) (place|game|world) is my (escape|home|happy place|safe place)',
            '(get|getting) away from (it all|everything|real life)',
            '(feel|feels) (like home|safe here|at home here)',
            'happy place',
        },

        loud =
        {
            'Then I am glad that the door was open. Leave the heavy things outside, I will keep an eye on them. They will still be there, but you will have slept.',
        },

        quiet =
        {
            'Good. Everybody needs one. You do not have to be anything here.',
        },

        why   = 'I have one, too. It is under a tree, and I do not tell anyone where.',
    },

    {
        id    = 'burnedout',
        topic = 'player_feelings',
        first = true,
        mood  = 'sad',
        trust = 1,
        asks  =
        {
            '(burned|burnt) out',
            'burnout',
            '(not|no longer|isnt) (having )?fun( anymore)?',
            '(taking|need|take) a break from',
            'sick of (this|the) game',
            '(bad|terrible|awful|suck) at (this|the|my) (game|job|everything)',
            'slow learner',
        },

        loud =
        {
            'Then do nothing useful today! No levels, no lists. We walk to the sea and throw stones. That is how I found out again why I like it here.',
        },

        quiet =
        {
            'Take a break, a real one. And you are not bad at it. You are tired. From inside it looks the same.',
        },

        why   = 'When everything is a duty, even treasure is heavy.',
    },

    {
        id    = 'stoleclaim',
        topic = 'player_feelings',
        first = true,
        asks  =
        {
            '(stole|took|stealing|steals|ninja|jumped|snatched|sniped) (my|our|the) (claim|nm|mob|camp|spot|kill|loot|drop|idea|credit)',
            '(mpk|ks|(kill steal|killsteal))',
        },

        loud =
        {
            'They did WHAT? Point at them. I will stand next to them and breathe loudly for an hour. That always works.',
        },

        quiet =
        {
            'I hate that. Wait for the next one. We will be faster, and we will be polite about it, which is worse.',
        },

        why   = 'They have to go to bed with themselves. You do not.',
    },

    {
        id    = 'rightnow',
        topic = 'player_feelings',
        first = true,
        run   = 'rightnow',
        asks  =
        {
            '(i have|i am at|down to|only|got) # (hp|mp|health)( left)?',
            '(hp|health) (is )?(low|red|gone)',
            '(need|send) (a |some )?(heal|heals|cure|help now)',
            '(bats|batss|worm|worms|goblin|goblins|orc|orcs|crawler|crawlers|beetle|beetles|skeleton|skeletons|bees|beess|tiger|tigers) (and|on me|is|are|got|chasing|outside|everywhere)',
            '(they are|it is|its) (chasing|after|on) me',
            '(run|running)$',
        },
    },

    {
        id    = 'madeit',
        topic = 'player_feelings',
        first = true,
        asks  =
        {
            '(i |we )?(made it|survived|got out|escaped|am alive|did not die)',
            '(still|barely) alive',
            'phew',
            'that was close',
            'close (one|call)',
        },

        loud =
        {
            'You are alive! Let me look at you. Two arms, two legs, and that grin. I was not worried at all. I was very worried.',
        },

        quiet =
        {
            'Good. I was holding my breath. Sit down, and tell me.',
        },

        yes   = 'Next time you take me along, yes?',
    },

    -- smalltalk
    {
        id    = 'thatscold',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(that is|thats) (cold|harsh|mean|rough|deep|dark|sad|rude|cruel|crazy|weird|strange|interesting|cool|awesome|sweet|cute|fair|true|nice|wild|impressive|news to me)$',
        },

        loud =
        {
            'A little! But it is honest. I can do the other version, too, with more flowers in it.',
        },

        quiet =
        {
            'It is. But that is how it was.',
        },
    },

    {
        id    = 'rememberthat',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(i will|ill) (remember|tell) (that|this|her|him|them)',
            '(tell|told) (her|him|them) (you said|that|i said)',
            '(i will )?hold you to (it|that)',
            'you owe me',
        },

        loud =
        {
            'Oh no, now there is a witness! Fine. I stand by it. Loudly, and from a safe distance.',
        },

        quiet =
        {
            'Do that. I meant it.',
        },
    },

    {
        id    = 'thinkpronoun',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(do|did) you (remember|know) what (i|we|you) (said|talked about|were saying)',
            'i forgot what',
            'what did (you|i) say',
        },

        loud =
        {
            'I was being very clever, and I am sad that you missed it! Say it again, and I will be clever once more.',
        },

        quiet =
        {
            'I do not remember, either. It was nice, though.',
        },
    },

    {
        id    = 'gmall',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '^(good morning|good evening|hello|hi|hey) (everyone|all|guys|friends|people|there)$',
        },

        loud =
        {
            'Good morning! Everyone is me today, so I answer for all of us: we slept well, thank you!',
        },

        quiet =
        {
            'Hello. You are up early. Or late. I can not tell with you.',
        },
    },

    -- gear
    {
        id    = 'maatbutt',
        topic = 'gear',
        first = true,
        asks  =
        {
            'maat( is| was)? *',
            '(beat|fight|against|tips for|lose to|lost to) maat',
        },

        loud =
        {
            'That old man hits everybody where it hurts most: in the pride. Go with a full stomach, your best gear and every medicine you can carry, and do not be polite. He is not. Most of us needed more than one try.',
        },

        quiet =
        {
            'Eat well, bring medicine, and use everything you have at the very beginning. And go again if you lose. Everybody does.',
        },

        why   = 'He wants to see whether you know your own job. It is a compliment, with fists.',
    },

    -- craft
    {
        id    = 'docraft',
        topic = 'craft',
        first = true,
        run   = 'mycraft',
        asks  =
        {
            '(do|can) you (craft|make|cook|sew|build) (anything|something|stuff|things)',
        },
    },

    -- quest
    {
        id    = 'needkill',
        topic = 'quest',
        first = true,
        asks  =
        {
            '(need|have|want|trying|going|got) to (kill|beat|fight|hunt|take down) (a |an |the |this |that )?(nm|monster|boss|dragon|notorious)',
            'help (me )?(kill|beat|with (a|an|the|this) (nm|boss|fight))',
        },

        loud =
        {
            'A real fight? Now you are talking! Which one is it, and where does it sleep? Say "join me" and I bring my good boots.',
        },

        quiet =
        {
            'I can help with that. Which one, and where? Say "join me" when you are ready.',
        },

        more  = 'Give me its name and I tell you what I know. And we eat first. Always eat first.',
    },

    {
        id    = 'thatone',
        topic = 'quest',
        first = true,
        after = 'needkill',
        asks  =
        {
            '(the )?one (in|at|near|by|with|from) *',
            '^(yeah |yes |yep )?(that|this) (one|guy)',
        },

        loud =
        {
            'Oh, that one! Yes. Good. I was hoping for a smaller one. Say "join me" and we go before I think about it.',
        },

        quiet =
        {
            'That one. All right. Say "join me", and stay near me.',
        },
    },

    -- story
    {
        id    = 'ifattacked',
        topic = 'story',
        first = true,
        after = 'orcfamily',
        asks  =
        {
            '(what |and )?if (it|one|he|they) (attacked|attacks|hit|hits|came|comes|hurt) *',
        },

        loud =
        {
            'Then I fight. I am soft, but I am not stupid. And I would be sad about it in the evening.',
        },

        quiet =
        {
            'Then I fight. But I would wait one heartbeat longer than I should.',
        },
    },

    -- about_you
    {
        id    = 'wherego',
        topic = 'about_you',
        first = true,
        after = 'ever',
        asks  =
        {
            '^(and |but |so |ok )?(go )?where( to| would you( go)?)?$',
            '^(and |but )?go where',
        },

        loud =
        {
            'To the sea! A small house, a boat with a bad name, and a cat that belongs to nobody. And on Firesday you come for dinner.',
        },

        quiet =
        {
            'Somewhere with a window and no bell. I have not found it yet.',
        },

        more  = 'You can visit. You have to bring something to eat, and a story.',
    },

    {
        id    = 'alonethere',
        topic = 'about_you',
        first = true,
        after = 'wherego',
        asks  =
        {
            'alone',
            'by yourself',
            'with (me|who|someone)',
            '(can|could|may) i (visit|come|join)',
            'take me',
        },

        loud =
        {
            'Not alone! Who would laugh about my jokes? There is a chair for you. It wobbles, but it is yours.',
        },

        quiet =
        {
            'I would leave the door open. You know where it is.',
        },
    },

    -- joke
    {
        id    = 'orcriddle',
        topic = 'joke',
        first = true,
        run   = 'riddle',
        asks  =
        {
            'what do you (call|get|say)',
            'whats the difference between',
            'what has',
            'how many * does it take',
            'why (did|do) the',
        },
    },

    {
        id    = 'notfunnyyet',
        topic = 'joke',
        first = true,
        after = 'makelaugh',
        asks  =
        {
            '(not|no) (even )?(a )?(smile|funny|laugh|laughing)',
            '^(still )?(nope|no|nothing)$',
            'try (again|harder)',
            '(was )?(a )?(bit|little|kind of|actually) funny',
            '(never|did not) (say|said)',
        },

        loud =
        {
            'I saw it! There, at the corner of your mouth! That counts, and I want it in writing.',
        },

        quiet =
        {
            'Your mouth says no, but your shoulders moved.',
        },
    },

    {
        id    = 'hearjoke',
        topic = 'joke',
        first = true,
        asks  =
        {
            '(want to|wanna|do you want to|can i|let me) (hear|tell you) (a |my |another )?(joke|riddle|one)',
            'i (have|got|know) (a|another) (joke|riddle|good one)',
        },

        loud =
        {
            'Always! Wait, let me sit down, I fall over when it is good. All right. Go!',
        },

        quiet =
        {
            'I do. I am bad at them, so you will win.',
        },
    },

    -- romance
    {
        id    = 'cantcompliment',
        topic = 'romance',
        first = true,
        after = 'flirt',
        asks  =
        {
            '(cannot|can not|cant) (you )?(take|handle|accept) (a |it|that)',
            'compliment',
        },

        loud =
        {
            'I can! I take them, I put them in my bag, and I look at them when it rains. Thank you.',
        },

        quiet =
        {
            'I am learning. Thank you. There, was that better?',
        },
    },

    {
        id    = 'hugask',
        topic = 'romance',
        first = true,
        asks  =
        {
            '(can i (have|get) |want |need )?(a )?hug( me)?$',
            '(hug|hugs)$',
        },

        loud =
        {
            'Come here! Careful, the buckle. There. Everything is better now, except my ribs.',
        },

        quiet =
        {
            'All right. Come here. Not so tight.',
        },
    },

    -- joke
    {
        id    = 'guessthis',
        topic = 'joke',
        first = true,
        asks  =
        {
            'guess (what|who|how|where|when) (i|we|my|he|she|they|it|happened|just|is|was) *',
        },

        loud =
        {
            'A whole cake? No, wait, a goblin in a hat? I am terrible at this. Tell me!',
        },

        quiet =
        {
            'Something good, from your face. Tell me.',
        },

        more  = 'I give up! You have to say it now, or I do not sleep.',
    },

    {
        id    = 'guessagain',
        topic = 'joke',
        first = true,
        after = 'guessthis',
        asks  =
        {
            '^(close|nope|no|wrong|try again|warmer|colder|not even close)',
        },

        loud =
        {
            'No? Then I give up! You have to say it now, or I do not sleep.',
        },

        quiet =
        {
            'I was so sure. Then tell me.',
        },
    },

    -- player_feelings
    {
        id    = 'stillcrisis',
        topic = 'player_feelings',
        first = true,
        mood  = 'sad',
        after = 'crisis',
        asks  =
        {
            '_',
        },

        loud =
        {
            'I am still here, and I am still serious. Please tell this to somebody near you tonight, or call a crisis line. You do not have to carry it alone, {player}.',
        },

        quiet =
        {
            'I hear you. I am not going to joke about this. Please talk to somebody you trust, or a crisis line, today. I would be very sad without you.',
        },
    },

    {
        id    = 'nonotice',
        topic = 'player_feelings',
        first = true,
        mood  = 'sad',
        asks  =
        {
            '(nobody|no one|noone) (would|will|even|ever) (even )?(notice|notices|care|cares|miss me|misses me)',
        },

        loud =
        {
            'I would. I notice when you are gone, {player}. I look for you on the road, every time. What happened?',
        },

        quiet =
        {
            'I would notice. I would stop and look for you. Tell me what is going on, if you can.',
        },
    },

    -- naughty
    {
        id    = 'undress',
        topic = 'naughty',
        first = true,
        exact = true,
        run   = 'crude',
        asks  =
        {
            'take (it |that |your |them )(armor |clothes |shirt |hat |boots |dress |pants |gear |all )?off',
            'take off (your|that|the|it|those)',
            '(and |whats |what is )?(underneath|under) (that|there|your|it)',
            'come (back |over )?to my (mog house|moghouse|room|place|house|bed|tent)',
            '(your|my) (mog house|moghouse|place) or (mine|yours)',
        },
    },

    -- player_feelings
    {
        id    = 'lonelynow',
        topic = 'player_feelings',
        first = true,
        mood  = 'sad',
        asks  =
        {
            '^(so |a bit |kinda |feeling |very )?(lonely|alone|sad|down|empty)( today| tonight| again| lately| rn| right now)*$',
        },

        loud =
        {
            'Then you came to the right place. I have a fire, and there is room next to it. Do you want to talk, or shall I?',
        },

        quiet =
        {
            'Stay here a while. We do not have to talk. It is better with two.',
        },
    },

    {
        id    = 'annoyed',
        topic = 'player_feelings',
        first = true,
        mood  = 'sad',
        asks  =
        {
            '(everything|everyone|everybody|all of it|people|the whole world) (annoys|bothers|bugs|irritates|sucks|is annoying|pisses)',
            '(so |very )?(grumpy|cranky|irritated|annoyed|moody)( today)?',
            '(do not|dont) (really )?(feel like|want to|wanna) (playing|play|talk|talking|do anything|doing anything)',
            'not (in the mood|feeling it)',
        },

        loud =
        {
            'One of those days? Then we do nothing at all. I sit here, you sit there, and we glare at people together.',
        },

        quiet =
        {
            'That is all right. Nobody needs anything from you here.',
        },

        why   = 'Some days come with a stone in the boot. It gets out again.',
    },

    {
        id    = 'friendlost',
        topic = 'player_feelings',
        first = true,
        mood  = 'sad',
        asks  =
        {
            '(friend|friends|bestie|brother|sister|mate|buddy|he|she|they) (stopped|stop|quit|wont|will not|does not|doesnt|dont|do not) (talking|talk|texting|answering|answer|reply|replying|write|writing)( to me)?',
            '(ghosted|blocked|unfriended|ignoring|ignores) me',
            'ghosted',
        },

        loud =
        {
            'Oh, that hurts more than a sword, because you do not even know what for. Did something happen, or did it just go quiet?',
        },

        quiet =
        {
            'That is hard. The not knowing is the worst part. You could ask them once, plainly.',
        },

        why   = 'Sometimes it has nothing to do with you. They are fighting something, and nobody sees it.',
    },

    {
        id    = 'usedtoplay',
        topic = 'player_feelings',
        first = true,
        asks  =
        {
            '(my )?(gf|bf|girlfriend|boyfriend|wife|husband|ex|partner|friend|friends|brother|sister|dad|mom|she|he|they|we) * used to (play|do|come|sit|run|hunt|be)',
        },

        loud =
        {
            'Used to? I hear a story in that. Is it one with a happy middle, or do we need something warm to drink first?',
        },

        quiet =
        {
            'You say it softly. Do you miss it?',
        },

        why   = 'Places remember people. You walk in and expect them at the next corner.',
    },

    -- life
    {
        id    = 'monday',
        topic = 'life',
        first = true,
        asks  =
        {
            '^(ugh |its |it is |oh |god |and its )?(monday|mondays)( again| already| morning| tomorrow)?',
            '(hate|love) mondays',
            '(gotta|have to|need to|should|must) (do )?(the )?(laundry|dishes|clean|cleaning|homework|chores|vacuum|taxes|shopping|groceries|cook dinner|go to work|study)',
            '(long|#) (hour )?((hours|hour) )?(shift|day at work)',
            '(hour|double|night|late) shift',
        },

        loud =
        {
            'Ugh. Who invented that? I would like a word with them, in a dark alley, with a large fish.',
        },

        quiet =
        {
            'Do it quickly, then it is over. And then sit down, and do not get up again.',
        },

        why   = 'It is never as long as it looks from the sofa.',
        yes   = 'Good. I am proud of you already.',
    },

    {
        id    = 'milestone',
        topic = 'life',
        first = true,
        trust = 1,
        asks  =
        {
            'got my (driver|drivers|driving|license|diploma|degree|visa|passport|results|first|new)',
            '(turning|turned|will be|gonna be) # (today|tomorrow|next|soon|this|in)',
            '(passed|aced) (my|the) (test|exam|driving|class|finals)',
            '(i am|we are|im) (getting married|engaged|pregnant|moving|graduating)',
        },

        loud =
        {
            'No! Really? That is huge, {player}! Stand still, I have to look at you. You look exactly the same, and completely different.',
        },

        quiet =
        {
            'Well done. That is a big one. How does it feel?',
        },
    },

    {
        id    = 'church',
        topic = 'life',
        first = true,
        asks  =
        {
            '(go|going|been) to (church|temple|mass|the cathedral|pray)',
        },

        loud =
        {
            'To the cathedral at home, when my grandmother was looking! Now I go when it is empty. It smells of candles, and nobody wants anything.',
        },

        quiet =
        {
            'Sometimes, when nobody is there. I like the quiet.',
        },
    },

    {
        id    = 'normalday',
        topic = 'life',
        first = true,
        asks  =
        {
            '(normal|typical|usual|average|perfect) (day|morning|evening)',
            'your (day|days|routine) (look|like|usually)',
            'what do you do all day',
        },

        loud =
        {
            'Wake up, lose a glove, find the glove. Breakfast. Then somebody needs help, or something needs hitting. In the evening I count my toes and write a letter home. It is a good life!',
        },

        quiet =
        {
            'I get up early and walk. I hunt a little, I mend things. In the evening I look at the fire. That is all I need.',
        },

        why   = 'I had plans once. Then I noticed that the days are better without them.',
    },

    {
        id    = 'asakid',
        topic = 'life',
        first = true,
        asks  =
        {
            '(as|when you were) (a |an )?(kid|child|little|small|young|younger)',
            '(want|wanted) to be (when|as|growing)',
            '(before|when) you (became|started|were)',
        },

        loud =
        {
            'A pirate! Then a baker. Then a pirate who bakes. I still think that the third one was the best idea I ever had.',
        },

        quiet =
        {
            'Somebody who lives in a lighthouse. I still like the idea.',
        },

        why   = 'Then I grew up by accident. It was on a Tuesday, or what we have instead of it.',
    },

    {
        id    = 'remember',
        topic = 'life',
        first = true,
        asks  =
        {
            '(promise|will|would) (me )?(you|that you) * (remember|forget|miss) me',
            '(do not|dont|never) forget me',
            'would you miss me',
        },

        loud =
        {
            'As if I could forget you! You are the one who talks to me while everybody else runs past. I promise.',
        },

        quiet =
        {
            'I do not forget people. You least of all.',
        },
    },

    {
        id    = 'isred',
        topic = 'life',
        first = true,
        asks  =
        {
            '(you are |are you )?(blushing|red|shy|cute when|nervous)$',
            'you (blush|turned red|look nervous)',
        },

        loud =
        {
            'I am not! It is the sun. The sun did it. Look over there, a bird!',
        },

        quiet =
        {
            'It is warm here. That is all.',
        },
    },

    {
        id    = 'brrr',
        topic = 'life',
        first = true,
        asks  =
        {
            '^(brr|brrr|brrrr)',
            '^(so |its |it is |im |i am )?(freezing|cold|chilly)( here| today| tonight)?$',
        },

        loud =
        {
            'Come closer to the fire! Or put on my second scarf. It is ugly, and it is the warmest thing in the world.',
        },

        quiet =
        {
            'Move your feet. And eat something hot.',
        },
    },

    -- travel
    {
        id    = 'missedit',
        topic = 'travel',
        first = true,
        asks  =
        {
            'missed (the|my|our) (boat|ferry|airship|bus|train|ship|flight|stop)',
            '(just )?missed it',
        },

        loud =
        {
            'Argh! And it waves at you from out there, does it not? Sit down. We throw stones until the next one comes.',
        },

        quiet =
        {
            'There is always another one. We have time.',
        },
    },

    {
        id    = 'sitdown',
        topic = 'travel',
        first = true,
        asks  =
        {
            '(lets|let us|can we|wanna|want to|need to) (sit|rest|take a break|stop|chill|relax)( down| here| a bit| for)?',
            '(legs|feet|back|hands) (are |is )?(tired|hurt|hurts|sore|dead|killing)',
        },

        loud =
        {
            'Yes, please! I have been waiting for somebody to say it first. Here, this stone is almost soft.',
        },

        quiet =
        {
            'Good. Sit. The road does not run away.',
        },
    },

    {
        id    = 'pretty',
        topic = 'travel',
        first = true,
        run   = 'place',
        asks  =
        {
            '(something|somewhere|anything|place|places|view) (pretty|beautiful|nice to (see|look)|scenic)',
            '(prettiest|most beautiful|best looking|nicest) (place|zone|view|spot|area)',
            'best view',
        },
    },

    {
        id    = 'sneakinvis',
        topic = 'travel',
        first = true,
        asks  =
        {
            '(sneak|invis|invisible|invisibility)( or| and) (sneak|invis|invisible|just)',
            '(need|do i need|should i) * (sneak|invis)',
        },

        loud =
        {
            'Look at what lives there! What has no eyes hears you, so take Sneak. What looks at you sees you, so take Invisible. And the undead smell blood. If you do not know: both, and walk fast.',
        },

        quiet =
        {
            'Both. Sneak for those that hear, Invisible for those that see. And heal up before the undead.',
        },

        more  = 'Silent Oil and Prism Powder do the same, if you have nobody to cast it. Do not do anything else while it is on you, or it is gone.',
    },

    -- smalltalk
    {
        id    = 'thisthing',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            'is this (thing )?on',
            '(testing|test)( test| testing| 1| one)*$',
            'can (you|anyone) (hear|see|read) (me|this)',
        },

        loud =
        {
            'Loud and clear! You have a nice voice. A bit loud.',
        },

        quiet =
        {
            'I hear you.',
        },
    },

    {
        id    = 'needanything',
        topic = 'smalltalk',
        first = true,
        asks  =
        {
            '(need|want|bring you|get you) (anything|something)( from| at| while)?',
            '(going|heading|headed) (to|by|past|out)( the)?( ah| auction| shop| town| store)?( first| now)?$',
        },

        loud =
        {
            'Oh! Something sweet, if they have it. And yourself, in one piece. In that order.',
        },

        quiet =
        {
            'Only that you come back. And bread, if it is on the way.',
        },
    },

    -- joke
    {
        id    = 'dyingsheep',
        topic = 'joke',
        first = true,
        exact = true,
        asks  =
        {
            'you (laugh|sing|snore|dance|look|sound|eat|dress) like (a|an|my) *',
            'dresses better than you',
            'better dressed than you',
        },

        loud =
        {
            'Hey! That took me years of practice! Do you know how hard it is to sound like that on purpose?',
        },

        quiet =
        {
            'I have heard worse. Mostly from you.',
        },
    },

    {
        id    = 'oops',
        topic = 'joke',
        first = true,
        asks  =
        {
            '(stepped|stood|sat|fell|slipped) (in|on|into|off) (something|it|a|the)',
            '(oops|whoops|woops)',
        },

        loud =
        {
            'Do not look down. I said do not look! All right, now you know. It happens to the best, and to me twice a week.',
        },

        quiet =
        {
            'Wipe it on the grass. I saw nothing.',
        },
    },

    -- player_feelings
    {
        id    = 'thanksnice',
        topic = 'player_feelings',
        first = true,
        asks  =
        {
            '(its|it is|this is|that is|that was) (nice|good|lovely|sweet|calm|peaceful)( here)?$',
            'no pressure',
        },

        loud =
        {
            'It is, is it not? Let us stay a bit longer. Nobody is counting.',
        },

        quiet =
        {
            'Yes. Let us not say anything for a moment.',
        },
    },
}

-- What they know about the world: { names, what they say, why, more }
local lore =
{
    {
        names = { 'shadow lord', 'raogrimm', 'the dark king' },
        text  = 'They say he was a Galka once. Raogrimm, a wise one, who went north with an expedition of all nations. He was betrayed there, and his anger did not die with him. It put on armour and led every beastman on us.',
        why   = 'A man of his own party, out of jealousy, they say. A friend died in front of him. Grief like that can eat a whole world.',
        more  = 'Some say you still hear the Galka in him, at the very end. I hate what he did. I am not sure that I can hate him.',
    },

    {
        names = { 'lion' },
        text  = 'Lion? Gilgamesh\'s daughter, a pirate out of Norg. Quick with a knife and quicker with a question. If she asks you to come along, pack for the end of the world.',
        more  = 'They say that she would give herself for the world without thinking twice. I hope nobody ever makes her.',
    },

    {
        names = { 'aldo' },
        text  = 'Aldo runs the Tenshodo in Jeuno. Young, calm, and he knows what your boots cost. You want him as a friend.',
    },

    {
        names = { 'gilgamesh' },
        text  = 'The old pirate king of Norg. People who cross him do not do it again. People who eat with him never want to leave.',
    },

    {
        names = { 'prishe' },
        text  = 'Prishe of Tavnazia! Small, loud, and she hits like a landslide. They say she does not grow old. They also say that you should not mention it.',
    },

    {
        names = { 'ulmia' },
        text  = 'A singer from Tavnazia, and the gentlest person in any room. Her home was torn from the map in the war. She and the others lived on underground, where nobody thought to look.',
        why   = 'The great battle at the end of the war broke the land itself. There is only sea and rock where the city stood.',
    },

    {
        names = { 'tenzen' },
        text  = 'A samurai from the Far East, always polite, always on a mission. Say nothing about his hair.',
    },

    {
        names = { 'selhteus', 'selh teus' },
        text  = 'I know only whispers. A boy who is much older than he looks, and very sad about it.',
    },

    {
        names = { 'promathia', 'cop', 'chains of promathia' },
        text  = 'Promathia is the god of twilight. The old tale says he cursed his own children, the beastmen, so that they fight forever. The priests do not like it when you ask why Altana let him.',
        more  = 'It starts at the ruined towers, the Crags, with the people of Tavnazia. It is the saddest story I know, and the best.',
    },

    {
        names = { 'altana', 'the goddess' },
        text  = 'The goddess of dawn. They say she saw a cold, dead world and wept five tears, and out of each one came a people. Us, all of us. I like to think that she would laugh at how we turned out.',
    },

    {
        names = { 'zilart', 'zilarts', 'zilartian' },
        text  = 'The Zilart were here ten thousand years before us. They built the towers and wanted to open the gate to paradise, and it burned their whole world down. Good or bad? They were sure that they were right. That is usually the bad kind.',
        more  = 'Not all of them. Some had doubts, and were not heard. And two princes slept in the ice and woke up again with the same plan.',
    },

    {
        names = { 'kuluu' },
        text  = 'The other half of the old world, next to the Zilart. They tried to stop them. Look at a Tonberry and you see what became of them, if the tale is true.',
    },

    {
        names = { 'kamlanaut', 'kam lanaut', 'archduke' },
        text  = 'The Archduke of Jeuno. So young, so clever, and nobody ever met his parents. I would count my fingers after shaking his hand.',
    },

    {
        names = { 'ealdnarche', 'eald narche' },
        text  = 'The Archduke\'s little brother. He looks like a child. Do not let that fool you, not for a second.',
    },

    {
        names = { 'crystals', 'mothercrystal', 'mothercrystals', 'crystal' },
        text  = 'There are five great ones, the Mothercrystals, deep under the land. They say that all life comes out of their light and goes back to it. The small ones in your bag are like crumbs from that table.',
        why   = 'That is why people fight over them. Whoever holds the light holds everything that lives by it.',
    },

    {
        names = { 'crystal war', 'great war', 'the war' },
        text  = 'Twenty years ago all the beastmen marched together under one lord, and for once all our nations marched together too. I know it from the old people. They go quiet when it is foggy.',
        more  = 'We won, if you call it that. Every village still has more doors than people to open them.',
    },

    {
        names = { 'star sibyl', 'sibyl', 'sybil' },
        text  = 'She leads Windurst from Heavens Tower and reads the future in the stars. Everyone bows. I think she must be lonely, always knowing how it ends.',
    },

    {
        names = { 'yagudo', 'yagudos' },
        text  = 'Bird people, and very religious. Sarutabaruta was theirs before the Tarutaru came with their magic. There is a treaty with Windurst now, and both sides smile with their teeth closed. That is where the hate comes from.',
        more  = 'They pay tribute to each other in peace, and sharpen everything else at night.',
    },

    {
        names = { 'quadav', 'quadavs' },
        text  = 'They lived in the rocks of Gustaberg before there was a Bastok. Then Humes found ore there, and nobody asked them. I still fight them. I just do not feel so clean about it.',
        why   = 'They have no word for owning a mountain. We do. That was the whole trouble.',
    },

    {
        names = { 'orcs', 'orc', 'orcish' },
        text  = 'Big, loud, always at war. They came from the north and stand in front of San d\'Oria ever since. Davoi was a village once, with people in it.',
    },

    {
        names = { 'goblins', 'goblin' },
        text  = 'Goblins like a good deal and a loud bang. They trade with us in the morning and throw bombs in the afternoon. I do not think they see anything odd about it. I would call that liking us, in goblin.',
    },

    {
        names = { 'moogles', 'moogle' },
        text  = 'Kupo! They clean your room, they guard your things, and nobody knows what they want for it. I am polite to mine. Very polite.',
    },

    {
        names = { 'tonberry', 'tonberries' },
        text  = 'Small, slow, with a lantern and a knife. They carry a grudge, and it counts how many of theirs you killed. I walk around that temple.',
    },

    {
        names = { 'galka homeland', 'galka lost', 'galkas lost', 'zepwell', 'lost their homeland' },
        text  = 'It is true. It was in the south, in the Altepa Desert. The Antica came, centuries ago, and the Galka had to walk, the whole people. They ended up in Bastok, in the mines. They do not talk about it unless you have shared a few drinks.',
        why   = 'The Antica are many, and the Galka were never many. When one dies he comes back as a child, far from home, and remembers little. Hard to build an army on that.',
    },

    {
        names = { 'san doria and bastok', 'bastok and san doria', 'sandoria and bastok', 'bastok and sandoria', 'sandy and bastok' },
        text  = 'Pride and ore. San d\'Oria is old and has knights, Bastok is young and has cannons. They fought at Konschtat, and the knights never forgave that cannons do not care who your father is.',
    },

    {
        names = { 'san doria', 'sandoria', 'sandy' },
        text  = 'Knights, churches and very good bread. They tell you about honour, and then they argue about which prince has more of it. I like it there when the bells ring.',
    },

    {
        names = { 'bastok' },
        text  = 'Smoke, steam and people who build things. They will sell you anything, and it works. The Galka do the heavy part, and not everybody says thank you.',
    },

    {
        names = { 'windurst' },
        text  = 'Tarutaru, Mithra, magic and a lot of cardboard golems. Everything is round and everybody is late. You can not stay angry in Windurst.',
    },

    {
        names = { 'jeuno' },
        text  = 'One big bridge full of people who want to sell you something. Everybody complains about Jeuno, and everybody comes back. Me too.',
    },

    {
        names = { 'tavnazia', 'tavnazian' },
        text  = 'It was a proud little land west of here. At the end of the war it broke apart in one night. They say that some people live on under the ruins.',
    },

    {
        names = { 'aht urhgan', 'ahturhgan', 'the empire', 'empire', 'whitegate', 'toau' },
        text  = 'The Empire of Aht Urhgan, far to the east. Gold roofs, good coffee, and soldiers who ask where you slept. Shady? A bit. They pay mercenaries well, and nobody tells you what for.',
        more  = 'And there is an Empress behind a curtain, very young they say. I would like to know who tells her what she wants.',
    },

    {
        names = { 'adoulin' },
        text  = 'A city in the west at the edge of a great jungle. Everybody there came to begin again. And there is something in that forest which does not want to be settled.',
    },

    {
        names = { 'abyssea' },
        text  = 'Another Vana\'diel, one in which it all went wrong. I go through those holes in the air only with friends. You see your own street there, and nobody lives in it.',
    },

    {
        names = { 'maat' },
        text  = 'An old man in Ru\'Lude Gardens who beats up everyone who wants to get better. He laughs while he does it. He taught me that you can respect somebody and still want to kick him.',
    },

    {
        names = { 'shantotto' },
        text  = 'The most dangerous Tarutaru alive. War hero, doctor, and she rhymes while she sets you on fire. Say "yes, Doctor" and walk backwards.',
    },

    {
        names = { 'cid' },
        text  = 'The chief engineer in Bastok. If it flies, smokes or explodes, he built it. Bring him what he asks for and do not touch the red lever.',
    },

    {
        names = { 'zeid' },
        text  = 'A Galka, and a dark knight. He carries the weight of the whole war on that sword. He helped me once and did not wait for a thank you.',
    },

    {
        names = { 'trion', 'pieuje', 'pieuje and trion' },
        text  = 'The two princes of San d\'Oria. Trion fights first, Pieuje prays first. The kingdom would be fine if somebody glued them together.',
    },

    {
        names = { 'volker', 'naji', 'ayame', 'iron eater' },
        text  = 'One of the Mythril Musketeers of Bastok. They are the best the republic has, and they look very tired.',
    },

    {
        names = { 'ajido marujido', 'ajido', 'apururu' },
        text  = 'One of the great ministers of Windurst\'s magic houses. Clever, stubborn, and right more often than is good for anybody.',
    },

    {
        names = { 'iroha', 'rhapsodies', 'rhapsody' },
        text  = 'Iroha? They say that she came to us from a time that has not happened yet, to keep it from happening. It is a long story, and I am not through with it. Who is, with the end of the world?',
    },

    {
        names = { 'lilisette' },
        text  = 'A dancer with a troupe that does not quite belong to our time. She laughs as if she had forgotten something important.',
    },

    {
        names = { 'carbuncle', 'fenrir', 'ifrit', 'shiva', 'ramuh', 'leviathan', 'titan', 'garuda', 'avatars', 'avatar', 'diabolos', 'bahamut' },
        text  = 'One of the great spirits. They live in their own worlds, and they test you before they listen to you. Summoners say you never command them. You ask nicely, with a lot of mana.',
    },

    {
        names = { 'mamool ja', 'trolls', 'troll', 'lamia', 'lamiae', 'lamias' },
        text  = 'The beastmen of the east. They march on the Empire again and again, for a treasure it will not show anybody. I have seen the walls after such a night.',
    },

    {
        names = { 'sky', 'tulia', 'tu lia' },
        text  = 'An island in the clouds, white stone and silence, and guardians that do not like visitors. It is the most beautiful place where anything ever tried to kill me.',
    },

    {
        names = { 'dynamis' },
        text  = 'A nightmare with an address. You go in as a group, and you see the cities as the dark lord dreamed them. Bring friends, and somebody who tells jokes.',
    },

    {
        names = { 'antica', 'anticas' },
        text  = 'Ants, as tall as you, and each one is a soldier. They took the desert from the Galka. You do not argue with them, they only count.',
    },

    {
        names = { 'sahagin' },
        text  = 'The fish people under Norg. The pirates and they have an agreement. I do not want to know what is in it.',
    },
}

return { lines = lines, lore = lore }
