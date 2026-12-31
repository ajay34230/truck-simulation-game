"""The 100 new roads: ten per region. Edited by hand; build_maps.py turns it into road lines.

Each road: (English name, Hindi name, surroundings, surface, bends, [places along it]).
The last place of a road that ends somewhere stands at its end. Kinds are listed in
scripts/places.gd, surroundings in scripts/scenery.gd.
Order: right side loop, cross road, outer road, inner lane, far lane; then the left side.
"""
R = [
 # 0 Himalayan Mountains
 [("Pine Ridge Road","देवदार मार्ग","pines","asphalt","hairpin",["hill_store","pump"]),
  ("Shepherd Pass","चरवाहा दर्रा","meadow","gravel","wavy",["house","dairy"]),
  ("Eagle Cliff Road","गरुड़ चट्टान मार्ग","cliffs","asphalt","hairpin",["power","camp"]),
  ("Apple Valley Lane","सेब घाटी गली","orchard","dirt","lane",["house","farm"]),
  ("Old Fort Track","पुराना किला रास्ता","ruins","gravel","wavy",["hotel","camp"]),
  ("Terrace Farm Road","सीढ़ीदार खेत मार्ग","terraces","dirt","wavy",["village_store","house","dairy"]),
  ("Waterfall Road","झरना मार्ग","waterfall","asphalt","hairpin",["hotel","pump"]),
  ("Glacier View Road","हिमनद मार्ग","snowline","gravel","hairpin",["clinic","camp"]),
  ("Stone Quarry Track","पत्थर खदान रास्ता","quarry","rocky","lane",["fuel_co","quarry"]),
  ("Monastery Road","मठ मार्ग","prayer","asphalt","wavy",["school","hill_store"])],
 # 1 Desert
 [("Golden Dune Road","सुनहरे टीले मार्ग","dunes","sand","sweep",["desert_store","pump"]),
  ("Oasis Way","मरूद्यान मार्ग","oasis","dirt","wavy",["market","house"]),
  ("Salt Flat Highway","नमक मैदान राजमार्ग","saltflat","concrete","straight",["factory","fuel_co"]),
  ("Camel Track","ऊँट रास्ता","scrub","sand","lane",["house","dairy"]),
  ("Sun Farm Road","सौर खेत मार्ग","solar","asphalt","straight",["power","desert_store"]),
  ("Red Dune Road","लाल टीले मार्ग","dunes","sand","wavy",["camp","pump"]),
  ("Caravan Town Road","कारवाँ नगर मार्ग","mudtown","dirt","lane",["market","clinic","house"]),
  ("Wind Farm Road","पवन खेत मार्ग","windfarm","gravel","sweep",["power","house"]),
  ("Fort Sand Track","रेत किला रास्ता","ruins","sand","lane",["hotel","dairy"]),
  ("Date Palm Road","खजूर मार्ग","palmgrove","dirt","wavy",["farm","desert_store"])],
 # 2 Metropolitan City
 [("Market Street","बाज़ार मार्ग","highstreet","asphalt","lane",["market","city_store","pump"]),
  ("Station Road","स्टेशन मार्ग","highstreet","asphalt","straight",["city_store","hotel"]),
  ("Ring Road East","पूर्वी रिंग रोड","towers","concrete","sweep",["fuel_co","city_store","pump"]),
  ("Park Avenue","पार्क मार्ग","park","asphalt","lane",["school","clinic"]),
  ("New Town Road","नया नगर मार्ग","building","concrete","straight",["pump","site"]),
  ("Old City Road","पुराना शहर मार्ग","oldtown","asphalt","lane",["market","clinic","dairy"]),
  ("Office Avenue","दफ़्तर मार्ग","towers","asphalt","straight",["city_store","hotel"]),
  ("Ring Road West","पश्चिमी रिंग रोड","suburb","concrete","sweep",["milk_plant","house","pump"]),
  ("Garden Colony Road","गार्डन कॉलोनी मार्ग","suburb","asphalt","lane",["house","school"]),
  ("Truck Terminal Road","ट्रक टर्मिनल मार्ग","containers","concrete","straight",["feed_mill","city_store"])],
 # 3 Dense Forest
 [("Deep Jungle Road","घना जंगल मार्ग","jungle","mud","wavy",["jungle_store","camp"]),
  ("Bamboo Track","बाँस रास्ता","bamboo","dirt","lane",["house","sawmill"]),
  ("Timber Road","लकड़ी मार्ग","logging","mud","sweep",["sawmill","fuel_co"]),
  ("Honey Hill Lane","शहद पहाड़ी गली","meadow","dirt","lane",["house","dairy"]),
  ("Ranger Trail","वन रक्षक पथ","jungle","gravel","wavy",["camp","clinic"]),
  ("Swamp Road","दलदल मार्ग","swamp","mud","wavy",["pump","jungle_store"]),
  ("Lake Forest Road","झील वन मार्ग","lake","dirt","sweep",["hotel","pump"]),
  ("Tall Tree Road","ऊँचे पेड़ मार्ग","pines","gravel","sweep",["jungle_store","house"]),
  ("Charcoal Lane","कोयला गली","logging","dirt","lane",["factory","house"]),
  ("Tribal Village Road","आदिवासी गाँव मार्ग","huts","mud","wavy",["school","village_store"])],
 # 4 Snow-covered Mountains
 [("Frozen Lake Road","जमी झील मार्ग","frozenlake","snow","sweep",["snow_store","pump"]),
  ("White Valley Road","सफ़ेद घाटी मार्ग","snowline","snow","wavy",["house","clinic"]),
  ("Ice Pass","बर्फ़ दर्रा","icefield","snow","hairpin",["camp","power"]),
  ("Ski Town Road","स्की नगर मार्ग","skitown","asphalt","lane",["hotel","market"]),
  ("Avalanche Road","हिमस्खलन मार्ग","cliffs","snow","wavy",["camp","snow_store"]),
  ("Snow Pine Road","बर्फ़ीले देवदार मार्ग","pines","snow","hairpin",["sawmill","pump"]),
  ("Yak Farm Lane","याक फ़ार्म गली","meadow","snow","lane",["dairy","house"]),
  ("Border Post Road","सीमा चौकी मार्ग","icefield","gravel","sweep",["fuel_co","camp"]),
  ("Hot Spring Road","गरम झरना मार्ग","waterfall","asphalt","wavy",["hotel","house"]),
  ("Radio Tower Track","रेडियो टावर रास्ता","masts","snow","hairpin",["power","snow_store"])],
 # 5 Rural Villages
 [("Mustard Field Road","सरसों मार्ग","mustard","dirt","sweep",["village_store","dairy","pump"]),
  ("Potters Village Road","कुम्हार गाँव मार्ग","village","dirt","lane",["market","house"]),
  ("Canal Road","नहर मार्ग","canal","asphalt","sweep",["feed_mill","house","dairy"]),
  ("Banyan Lane","बरगद गली","village","dirt","lane",["school","house"]),
  ("Brick Kiln Road","ईंट भट्ठा मार्ग","kilns","dirt","straight",["pump","factory"]),
  ("Dairy Belt Road","दूध पट्टी मार्ग","dairyland","asphalt","wavy",["dairy","milk_plant","dairy"]),
  ("Sugarcane Road","गन्ना मार्ग","cane","dirt","lane",["farm","house"]),
  ("Wheat Plain Road","गेहूँ मैदान मार्ग","fields","asphalt","straight",["fuel_co","village_store","house"]),
  ("Pond Village Lane","तालाब गाँव गली","lake","dirt","lane",["house","clinic"]),
  ("Fair Ground Road","मेला मैदान मार्ग","fair","dirt","wavy",["market","village_store"])],
 # 6 Coastal Region (all on the land side)
 [("Palm Beach Road","ताड़ तट मार्ग","palmgrove","asphalt","sweep",["hotel","pump"]),
  ("Fishing Village Road","मछुआरा गाँव मार्ग","fishing","dirt","lane",["market","house"]),
  ("Harbour Road","बंदरगाह मार्ग","containers","concrete","sweep",["harbour_store","fuel_co"]),
  ("Coconut Lane","नारियल गली","palmgrove","dirt","lane",["farm","house"]),
  ("Lagoon Road","लैगून मार्ग","lake","asphalt","sweep",["harbour_store","pump","dairy"]),
  ("Lighthouse Road","प्रकाश स्तंभ मार्ग","headland","asphalt","wavy",["power","hotel"]),
  ("Salt Pan Road","नमक क्यारी मार्ग","saltflat","dirt","straight",["factory","house"]),
  ("Ferry Road","नौका मार्ग","fishing","asphalt","wavy",["market","harbour_store"]),
  ("Cashew Hill Road","काजू पहाड़ी मार्ग","orchard","gravel","hairpin",["factory","dairy"]),
  ("Boat Yard Road","नाव कारखाना मार्ग","docks","concrete","lane",["clinic","harbour_store"])],
 # 7 Rocky Canyon
 [("Red Rock Highway","लाल चट्टान राजमार्ग","mesas","asphalt","sweep",["pump","mine_store"]),
  ("Narrow Gorge Road","सँकरी घाटी मार्ग","slot","rocky","wavy",["camp","house"]),
  ("Copper Mine Road","ताँबा खदान मार्ग","mine","gravel","hairpin",["mine","fuel_co"]),
  ("Lizard Lane","छिपकली गली","scrub","dirt","lane",["house","dairy"]),
  ("Arch Rock Road","मेहराब चट्टान मार्ग","arches","rocky","wavy",["hotel","camp"]),
  ("Dry River Road","सूखी नदी मार्ग","drybed","gravel","wavy",["mine_store","pump"]),
  ("Cactus Road","नागफनी मार्ग","cactus","dirt","sweep",["farm","house"]),
  ("Table Top Road","पठार मार्ग","mesas","rocky","hairpin",["power","mine_store"]),
  ("Dam Road","बाँध मार्ग","dam","concrete","wavy",["site","clinic"]),
  ("Gold Rush Track","सोना खोज रास्ता","mine","rocky","lane",["hotel","mine"])],
 # 8 Industrial Region
 [("Steel Mill Road","इस्पात मार्ग","mills","concrete","straight",["factory","pump"]),
  ("Rail Yard Road","रेल यार्ड मार्ग","railyard","concrete","lane",["city_store","factory"]),
  ("Refinery Road","रिफ़ाइनरी मार्ग","refinery","asphalt","sweep",["fuel_co","pump","factory"]),
  ("Workers Colony Road","मज़दूर कॉलोनी मार्ग","suburb","asphalt","lane",["house","clinic"]),
  ("Container Road","कंटेनर मार्ग","containers","concrete","straight",["pump","city_store"]),
  ("Cement Road","सीमेंट मार्ग","mills","concrete","sweep",["factory","site"]),
  ("Power Plant Road","बिजलीघर मार्ग","powerplant","concrete","straight",["power","pump"]),
  ("Food Park Road","फ़ूड पार्क मार्ग","warehouses","asphalt","sweep",["milk_plant","feed_mill","dairy"]),
  ("Scrap Yard Lane","कबाड़ गली","scrap","dirt","lane",["house","factory"]),
  ("Flyover Site Road","पुल निर्माण मार्ग","building","gravel","wavy",["site","city_store"])],
 # 9 Tropical Hills
 [("Tea Garden Road","चाय बाग़ान मार्ग","tea","wet","hairpin",["factory","house","pump"]),
  ("Banana Valley Road","केला घाटी मार्ग","banana","mud","wavy",["farm","house"]),
  ("Rainforest Road","वर्षावन मार्ग","jungle","mud","hairpin",["jungle_store","camp"]),
  ("Spice Lane","मसाला गली","orchard","dirt","lane",["market","house"]),
  ("Rubber Estate Road","रबर बाग़ान मार्ग","logging","dirt","wavy",["factory","dairy"]),
  ("Misty Falls Road","धुंध झरना मार्ग","waterfall","wet","hairpin",["hotel","pump"]),
  ("Rice Terrace Road","धान सीढ़ी मार्ग","terraces","mud","wavy",["village_store","dairy"]),
  ("Coffee Hill Road","कॉफ़ी पहाड़ी मार्ग","tea","asphalt","hairpin",["fuel_co","hill_store"]),
  ("Elephant Track","हाथी रास्ता","bamboo","mud","lane",["camp","clinic"]),
  ("Hill Market Road","पहाड़ी बाज़ार मार्ग","village","wet","wavy",["school","market"])],
]
# Places on the old main road of each region, besides the depots at both ends. They
# stand at the turning bays that have no junction.
TRUNK = [["pump","feed_mill","milk_plant","house"],["feed_mill","milk_plant","house","pump"],[],["feed_mill","milk_plant","dairy"],
 ["feed_mill","milk_plant","dairy","house"],["pump","house"],["feed_mill","milk_plant","pump"],["feed_mill","milk_plant","dairy"],[],["pump","feed_mill","milk_plant","house"]]

# Roads to the next and to the previous region. The last place is the gate at their end.
_NAME = [("Mountain Highway","पहाड़ राजमार्ग"),("Desert Highway","रेगिस्तान राजमार्ग"),("City Highway","महानगर राजमार्ग"),("Forest Highway","वन राजमार्ग"),("Snow Highway","हिम राजमार्ग"),
         ("Village Highway","ग्राम राजमार्ग"),("Coast Highway","तट राजमार्ग"),("Canyon Highway","घाटी राजमार्ग"),("Industry Highway","उद्योग राजमार्ग"),("Tropical Highway","उष्ण पहाड़ी राजमार्ग")]
_LOOK = [("pines","asphalt"),("cactus","asphalt"),("suburb","concrete"),("jungle","gravel"),("snowline","snow"),("village","asphalt"),("palmgrove","asphalt"),("mesas","asphalt"),("warehouses","concrete"),("tea","wet")]
LINKS = [[(*_NAME[(r + d) % 10], *_LOOK[r], "sweep", ["pump", stop, "gate"]) for d, stop in ((1, "hotel"), (9, "market"))] for r in range(10)]
