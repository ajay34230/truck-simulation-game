class_name Story
extends RefCounted
## The story told between the trips: who calls, what happens on that trip, and the line that ends it.
## One chapter for each delivered mission; economy.story counts them. After the last one trips go on without it.
## kind = the moment of trip_drama.gd that this trip surely has. Every text needs its Hindi line in hindi_text.gd.
const CHAPTERS: Array[Dictionary] = [
	{"who":"Meera, office","kind":"call","text":"Your father drove for us until his truck vanished on a mountain road. Nobody knows why. Drive well.","end":"Meera found your father's old logbook. One page is torn out."},
	{"who":"Vikram, driver","kind":"rival","text":"So you are the new one. I am the fastest on this road. Show me what you can do.","end":"Vikram: Your father beat me too, once. Then a black car began to follow him."},
	{"who":"Meera, office","kind":"gang","text":"A black car has been asking about you at the fuel pump. If you see it, keep driving.","end":"The black car had a scorpion painted on its door."},
	{"who":"Unknown number","kind":"brakes","text":"Stop looking for your father's truck. This is the first warning.","end":"The mechanic is sure: somebody cut your brake line."},
	{"who":"Meera, office","kind":"ambulance","text":"An old nurse at the hospital kept the torn page. I am going there now. I will call you.","end":"The torn page says: behind the quarry, at night, eleven trucks."},
	{"who":"Vikram, driver","kind":"rival","text":"I saw your father's truck last night. Beat me, and I tell you where.","end":"Vikram: A yard behind the quarry. But the Scorpions guard it."},
	{"who":"Old man","kind":"parcel","text":"I knew your father. A man will stop you today and give you a parcel. Do not open it.","end":"Another parcel lay at the office. Inside: the key of your father's truck."},
	{"who":"Unknown number","kind":"rocks","text":"Second warning. This time the road itself will stop you.","end":"Those rocks did not fall by themselves. There were tyre marks above the road."},
	{"who":"Meera, office","kind":"gang","text":"The police go into the yard today. Keep the Scorpions busy on the road.","end":"The police found ten stolen trucks. Your father's is not among them."},
	{"who":"Unknown number","kind":"brakes","text":"You have the key. I have the truck. Come alone.","end":"The truck stood there, engine warm. A note on the seat, in your father's writing: Keep driving. I am close."},
	{"who":"Vikram, driver","kind":"rival","text":"Your father is alive. I take you to him, if you can keep up with me.","end":"Your father: I hid to keep you safe. Now we drive together."}
]
static func chapter(number: int) -> Dictionary: return CHAPTERS[number] if number>=0 and number<CHAPTERS.size() else {}
