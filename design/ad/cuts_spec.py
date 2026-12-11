# Six ~30 s angle cuts. Each beat: (line or None, shot, caption or None). Voices are Runway presets.
CUTS = {
 "fear": dict(voice="Ragnar", tag="[low, gravelly, ominous whisper, horror movie trailer]", beats=[
   ("Your toast... is tomorrow.", ("seg","s2",0.5), ("Your toast is tomorrow.",1640,74,"PFI","0xf9a8d4")),
   (None, ("stumble",3.0,5.5), ("Your mind goes blank.",1500,80,"PFI","0xf9a8d4")),
   ("Your hands shake. And everyone... is watching.", ("sq","clips/hostilia-delight.mp4"), None),
   ("Or... you practise tonight.", ("seg","s56",1.3), None),
   ("In front of the worst crowd imaginable... so the real one feels easy.", ("seg","s34",0.2), ("The worst crowd imaginable.",1500,74,"PFI","0xf9a8d4")),
   ("Stage Fright.", ("neon","short"), None)]),
 "toughlove": dict(voice="Clint", tag="[gruff, barking drill-sergeant coach]", beats=[
   ("Eleven ums. A nine-second freeze.", ("seg","s56",1.4), None),
   ("You call that a toast? Again!", ("seg","s56",3.0), ("Again.",445,90,"PFI","0xfda4af")),
   (None, ("stumble",3.5,5.0), None),
   ("Stage Fright doesn't go easy on you. That's the point.", ("sq","app-clips/villain-4-comeon.mp4"), None),
   ("Fail here. Not at the wedding.", ("card","clown"), ("Fail here.\nNot at the wedding.",1640,70,"PFI","0xf9a8d4")),
   ("Stage Fright.", ("neon","short"), None)]),
 "supportive": dict(voice="Serene", tag="[warm, gentle, reassuring]", beats=[
   ("Everyone gets nervous. Even the greats.", ("seg","s7",3.6), ("Everyone gets nervous.\nEven the greats.",1670,60,"PF","white")),
   ("Practise at your own pace, as many times as you like.", ("seg","s34",0.2), None),
   ("Your voice never leaves your phone.", ("seg","s56",6.4), ("Your voice never leaves your phone.",1470,58,"PF","white")),
   ("Watch yourself grow... one take at a time.", ("seg","s56",9.0), ("One take at a time.",1590,70,"PFI","0xfdba74")),
   ("Stage Fright. ||| Turn butterflies... into confidence.", ("neon","full"), None)]),
 "hostilia": dict(voice="Eleanor", tag="[silky, amused, delighted villainess, purring]", beats=[
   ("Oh, you're giving a speech? [delighted] Delicious.", ("sq","clips/hostilia-smirk.mp4"), ("Delicious.",1500,96,"PFI","0xf9a8d4")),
   ("I'll be watching.", ("seg","s34",0.2), None),
   ("So will the dog.", ("sq","clips/villain-17-growl.mp4"), None),
   ("Practise all you like, darling... I'll still be here.", ("card","hostilia"), None),
   ("Unless you get good. Then I'm just... [bored sigh] bored.", ("sq","clips/hostilia-bored.mp4"), ("…bored.",1500,96,"PFI","0xf9a8d4")),
   ("Stage Fright.", ("neon","short"), None)]),
 "howitworks": dict(voice="Noah", tag="[calm, clear, friendly modern explainer]", beats=[
   ("Big speech coming up? Paste it in. Pick your audience. Hit record.", ("seg","s34",0.2), ("Paste it in. Pick your audience.\nHit record.",1500,62,"PF","white")),
   (None, ("stumble",4.0,4.0), None),
   ("Get a score... a voice print... and the honest truth.", ("seg","s56",0.5), None),
   ("Collect your fails. Then beat them.", ("seg","s8",0.0), None),
   ("Stage Fright. Private practice, on your phone.", ("neon","short"), None)]),
 "wedding": dict(voice="Billy", tag="[cheerful, slightly panicked best man, comedic]", beats=[
   ("I'm the best man. I've written nothing.", ("seg","s34",0.2), ("I've written nothing.",1500,84,"PFI","0xf9a8d4")),
   ("I've practised... never.", ("seg","s56",2.6), None),
   (None, ("stumble",5.5,4.0), None),
   ("So I rehearsed in front of a crowd that hates me.", ("sq","clips/hostilia-smirk.mp4"), ("A crowd that hates me.",1500,80,"PFI","0xf9a8d4")),
   ("The real crowd? Easy.", ("sq","clips/hostilia-bored.mp4"), None),
   ("Stage Fright.", ("neon","short"), None)]),
 "hostilia2": dict(voice="Eleanor", tag="[silky, cruel, delighted villainess, purring and mocking]", beats=[
   ("Oh, you're giving a speech? [delighted] Delicious.", ("sq","clips/hostilia-smirk.mp4"), ("Delicious.",1500,96,"PFI","0xf9a8d4")),
   ("I'll be in the front row... counting every um.", ("seg","s34",0.2), ("Counting every um.",1500,84,"PFI","0xf9a8d4")),
   (None, ("stumble",5.0,5.0), None),
   ("Freeze, darling. [laughs softly] I love it when you freeze.", ("sq","clips/hostilia-delight.mp4"), ("I love it when you freeze.",1500,74,"PFI","0xf9a8d4")),
   ("Practise all you like... I'll still be waiting.", ("card","hostilia"), None),
   ("Unless you get good. Then I'm just... [bored sigh] bored.", ("sq","clips/hostilia-bored.mp4"), ("…bored.",1500,96,"PFI","0xf9a8d4")),
   ("Stage Fright.", ("neon","short"), None)]),
 "coach": dict(voice="Vincent", tag="[dry, deadpan, wry documentary narrator]", beats=[
   ("Voice coaches are expensive.", ("seg","s2",0.5), ("Voice coaches are expensive.",1640,66,"PFI","0xf9a8d4")),
   ("You'll still need one... when you get elected into office.", ("seg","s7",3.6), None),
   ("But until then, Stage Fright will get you through your work presentation,", ("seg","s34",0.2), ("Your work presentation…",1500,74,"PFI","0xf9a8d4")),
   ("that dreaded wedding speech... for somebody you don't like,", ("sq","clips/hostilia-smirk.mp4"), ("…a wedding speech for somebody\nyou don't like…",1500,58,"PFI","0xf9a8d4")),
   ("and your acceptance speech... for an award you'll never win...", ("seg","s56",1.6), ("…an award you'll never win…",445,62,"PFI","0xfda4af")),
   ("for a tiny fraction of the price.", ("card","clown"), ("A tiny fraction of the price.",1640,62,"PFI","0xf9a8d4")),
   ("What do you have to lose? ||| Stage Fright.", ("neon","short"), None)]),
}
