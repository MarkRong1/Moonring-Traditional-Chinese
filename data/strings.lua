-- These are in a lua doc because strings get messed up by importing through a .csv file
local gStrings = {}

gStrings["sign_tear1"]             = {"{col2}告示牌上寫著：{white}\n必有一人倒下。",                         "Delera Sign",  "Ruin Clue"} -- Kill the baddie
gStrings["sign_tear2"]             = {"{col2}告示牌上寫著：{white}\n驅逐之光將喚他現身。",     "Oveera Sign",  "Ruin Clue"} -- Only appears if you have an amber ward on
gStrings["sign_tear3"]             = {"{col2}告示牌上寫著：{white}\n誦出西巴隆的光明死咒。",       "Soccera Sign", "Ruin Clue"} -- Yell something hidden in a book elsewhere
gStrings["sign_tear4"]             = {"{col2}告示牌上寫著：{white}\n以死亡召喚他。",                 "Nostera Sign", "Ruin Clue"} -- Defeat ALL the baddies
gStrings["sign_tear5"]             = {"{col2}告示牌上寫著：{white}\n點燃四處火焰，便能召喚他。",      "Issera Sign",  "Ruin Clue"} -- Light 4 Braziers
gStrings["sign_tear6"]             = {"{col2}告示牌上寫著：{white}\n無光之夜將使他現身。","Dusera Sign",  "Ruin Clue"} -- Only appears when there is no moon
gStrings["sign_tear7"]             = {"{col2}告示牌上寫著：{white}\n一名醉漢在草叢裡看見要送給愛人的禮物，便伸手去拿，卻遭暗藏的毒蛇咬傷。他雖殺了蛇，自己也送了命。",    "Hasera Sign",  "Ruin Clue"} -- Stand on the tiles in order)
gStrings["sign_tear8"]             = {"{col2}告示牌上寫著：{white}\n三名盟友將召喚他。",          "Duera Sign",   "Ruin Clue"} -- Bring more than one person
gStrings["sign_tear9"]             = {"{col2}告示牌上寫著：{white}\n六、四，然後二，將喚他現身。",  "Tulera Sign",  "Ruin Clue"} -- Defeat baddies in order: Bug, wolf, assassin
gStrings["sign_tear10"]            = {"{col2}告示牌上寫著：{white}\n他渴求瘋狂。",                      "Mulera Sign",  "Ruin Clue"} -- Be insane

gStrings["note1"]                 = {"{col2}你找到一張紙條！{white}\n" .. '墓園鑰匙就在農舍' .. "後方" .. '的{col1}上鎖箱子{white}裡，箱子藏在{col1}暗牆{white}後面。\n\n墓地外有一座{col1}洞穴{white}。我把一塊{col1}刻有圖案的石頭{white}藏在裡面。找到它。\n\n去尋找其他認得那些符號的人。願諸神與我的摯愛永遠蒙在鼓裡。\n\n署名：你摯愛的監護人，卡雷姆' , "Carem's Note", "Yarrow Shed Note"}
gStrings["noteRocheLeaves"]       = {"{col2}你找到一張紙條！{white}\n" .. '永別了，巨蛇。\n你做到了我無法做到的事。如今我將離去，解開最後一縷絲線，並盡我所能彌補過錯。即使只是個簡單的人偶，也必有起舞的理由。' , "Roche's Farewell", "Roche's Hut Note"}

gStrings["blank"] = "這塊墓碑上還沒有刻字。"

gStrings["north_moon_upon_thoss"]   = "{col2}路牌上寫著：{white}\n西北：索斯月城\n\n東北：亞羅"
gStrings["yarrow_house"]            = "{col2}牌子上寫著：{white}\n亞羅農場\n願此處為汝爐火所暖、家園所在、心之所歸。"
gStrings["yarrow_lamp"]             = "{col2}牌子上寫著：{white}\n這盞驅琥珀燈屬於執政官所有，請妥善愛護。"

gStrings["moon_passage_of_gods"]  = "{col2}路牌上寫著：{white}\n眾神之街。"

gStrings["yarrow"]                 = "{col2}路牌上寫著：{white}\n亞羅農場\n\n西南：索斯月城"
gStrings["east_wintersholl"]       = "{col2}路牌上寫著：{white}\n東：溫特肖爾"
gStrings["east_harrowdus"]         = "{col2}路牌上寫著：{white}\n東：哈羅杜斯"
gStrings["south_harrowdus"]        = "{col2}路牌上寫著：{white}\n東南：哈羅杜斯"
gStrings["north_hearthaven"]       = "{col2}路牌上寫著：{white}\n西北：爐火港"
gStrings["north_barrow_linn"]      = "{col2}路牌上寫著：{white}\n北：巴羅林\n南：渡口"
gStrings["southwest_moon"]         = "{col2}路牌上寫著：{white}\n西南：索斯月城"
gStrings["west_east_crossroad"]    = "{col2}路牌上寫著：{white}\n西：索斯月城\n東南：哈羅杜斯\n北：亞羅"
gStrings["first_wintersholl"]      = "{col2}路牌上寫著：{white}\n東北：亞羅農場\n西南：索斯月城\n東：溫特肖爾"
gStrings["west_red_grove"]         = "{col2}路牌上寫著：{white}\n北：爐火港\n西：赤紅林地"
gStrings["northwest_red_grove"]    = "{col2}路牌上寫著：{white}\n西北：赤紅林地"

gStrings["yarrow_graveyard"]       = "{col2}路牌上寫著：{white}\n北：\n霍克桑家族墓園"
gStrings["yarrow_grave1"]          = "{col2}墓碑上刻著：{white}\n格蘭德・霍克桑\n終得安息。"
gStrings["yarrow_grave2"]          = "{col2}墓碑上刻著：{white}\n奇布爾斯先生\n你討厭所有人。\n可我們依然愛你。"
gStrings["yarrow_grave3"]          = "{col2}墓碑上刻著：{white}\n獻給摯愛的卡雷姆。\n琥珀奪走了你的生命，卻奪不走我心中的你。"

gStrings["ancestors"]              = "{col2}路牌上寫著：{white}\n先祖藏骨堂\n請懷著敬意，安然入內。"


-- the Forlorn Spirits
gStrings["forlorn_spirit_1"]       = {"靈魂消散之際，低聲吐露一個名字：\n「卡里昂」",   "Forlorn Spirit", "Gods' Names", "Yarrow"}
gStrings["forlorn_spirit_2"]       = {"靈魂消散之際，低聲吐露一個名字：\n「阿努恩」",     "Forlorn Spirit", "Gods' Names", "Sea"}
gStrings["forlorn_spirit_3"]       = {"靈魂消散之際，低聲吐露一個名字：\n「巴拉托斯」", "Forlorn Spirit", "Gods' Names", "Swamp"}
gStrings["forlorn_spirit_4"]       = {"靈魂消散之際，低聲吐露一個名字：\n「赫茲雷」",   "Forlorn Spirit", "Gods' Names", "Crater's Edge"}

-- This single word is created from the following clues
gStrings["wall_word_1"]            = {"有人在這面牆上刻下字母「P」。", "Wall Clue", "Wall Clue", "Inscription"} -- Hearthaven
gStrings["wall_word_2"]            = {"牆上刻著字母「A」。",       "Wall Clue", "Wall Clue", "Inscription"} -- The Red Grove
gStrings["wall_word_3"]            = {"牆上刻著字母「S」。",         "Wall Clue", "Wall Clue", "Inscription"} -- Wintersholl
gStrings["wall_word_4"]            = {"牆上刻著字母「S」。",      "Wall Clue", "Wall Clue", "Inscription"} -- Barrow-Linn
gStrings["wall_word_5"]            = {"牆上刻著字母「B」。",        "Wall Clue", "Wall Clue", "Inscription"} -- Harrowdus
gStrings["wall_word_6"]            = {"有人在牆上刻下字母「Y」。",          "Wall Clue", "Wall Clue", "Inscription"} -- Moon-upon-Thoss
-- The Heart in Moon-upon-Thoss can only be accessed via the code word below:
gStrings["heart_capital"]          = {"有人刻下這段文字：\n{white}「我的心藏在一個由牆上文字組成的詞語之後」，地點就在索斯月城的墓園。", "Wall Clue", "Wall Clue", "Inscription"}

-- Moon-upon-Thoss graveyard
gStrings["grave_1"]                = "{col2}墓碑上刻著：{white}\n萊昂長眠於此。\n那蘑菇的味道，果然不太對勁。" -- DO NOT CHANGE
gStrings["grave_2"]                = "{col2}墓碑上刻著：{white}\n阿爾布雷特・某某某。\n一生含糊其詞，至死方休。"  -- DO NOT CHANGE
gStrings["grave_3"]                = "{col2}墓碑上刻著：{white}\n希爾達永遠躺在這裡，就像她生前一樣。"
gStrings["grave_4"]                = "{col2}墓碑上刻著：{white}\n弗雷德里克。堅持親手刻自己的墓碑。"
gStrings["grave_5"]                = "{col2}墓碑上刻著：{white}\n拉里・拉珀安息。\n半人半狗，十足笨蛋。"  -- DO NOT CHANGE
gStrings["grave_6"]                = "{col2}墓碑上刻著：{white}\n黑衛隊的亨利。\n故友環繞，至今如此。"
gStrings["grave_7"]                = "{col2}墓碑上刻著：{white}\n喬納森・史密夫。\n他的父母害苦了他一輩子。"
gStrings["grave_8"]                = "{col2}墓碑上刻著：{white}\n人雖已逝，永誌不忘。\n不管你是哪位。"
gStrings["grave_9"]                = ""
gStrings["grave_10"]               = ""
gStrings["grave_11"]               = ""

gStrings["archon_castle_entrance"]       = "執政官之心"
gStrings["archon_guard_quarters"]        = "守衛營房"
gStrings["archon_bedroom"]               = "主人臥室"

gStrings["boss_1"]                 = '符文在你眼前交織，逐漸凝成文字：\n「我們把他埋得比他的仇恨更深。願他原諒我們。」'

-- The Pass-phrase for The Jest, 'Death Has Dominion Over All', is hidden about the world
---                                                                                                                                                                                                                                                                       Speaker                     Tag
gStrings["red_grove_book_1"]      = {"{col2}赤紅林地的書架上，有一本白色書冊顯得格格不入。書名似乎是「{white}死亡{col2}」。\n書頁竟莫名地一片空白。",                                                                                 "Red Grove Book",           "Strange Words",     "Phrase"} -- 1) Red Grove
-- The trees in Wintersholl spell out 'Has'                                                                                                                                                                           -- 2) Wintersholl
gStrings["inscription1"]          = {"{col2}這塊石頭上草草刻著一道銘文。\n只有一個字：\n" .. '{white}"Dominion"{col2}' ,                                                                                                                              "Inscription on Stone",     "Strange Words",     "Phrase"} -- 3) Four Lake Meet
gStrings["body_clue"]             = {"{col2}你找到一張紙條！\n" .. '{white}"…… …… …… Over ……"' ,                                                                                                                                                                      "Hearthaven Body Note",     "Strange Words",     "Phrase"} -- 4) Hearthaven
gStrings["fake_deed_clue_1"]      = {"{col2}你找到一張揉皺的紙條！\n" .. '{white}"……送交船隻所有權狀……我造過最好的假貨……\n……留給了{col1}Espirus{white}。\n去問他們關於{col1}文學{white}的事。"' ,                                           "Harrowdus Body Note",      "Fake Ship Title",   "Espirus"} -- 4) Hearthaven

-- The graves in Moon-Upon-Thoss spell out 'ALL'                                                                                                                                                                      -- 5) Moon-upon-ThossS

-- Book data is in the form:        {"Note", "Tag"} (by which the Note can be found, later).
gStrings["yarrow_book_1"]           = {"書架上有關於蘑菇栽培、畜牧及農場收支紀錄的書籍。"}
gStrings["yarrow_book_2"]           = {"你找到一本名為《古西巴隆語 6》的書。其中「Era」一詞引起你的注意，意思是「要塞」。",                                                                                                                          "Book", "Dictionary 06"}
gStrings["roche"]                   = {"書架上放著羅奇研究諸神的筆記、讓諸神得以汲取卡爾德拉力量的「繫索」相關資料，以及各種複雜圖解。",                                                                                                        "Book", "Roche's Notes"}
gStrings["roche_2"]                 = {"你找到一本名為《古西巴隆語 7》的書。其中「Del」一詞引起你的注意，意思是「戰鬥」或「交戰」。",                                                                                                                 "Book", "Dictionary 07"}
gStrings["barrow_linn_book_1"]      = {"你找到一本名為《古西巴隆語 4》的書。其中「Socc」一詞引起你的注意，意思是「說話」或「吶喊」。",                                                                                                                 "Book", "Dictionary 04"}
gStrings["barrow_linn_book_2"]      = {"你找到一篇討論琥珀的論文，其中提到薩提烏斯・羅奇的驅琥珀實驗，在讓卡爾德拉居民熬過無盡黑暗時期扮演了關鍵角色。",                                                 "Book", "Amberbane"}
gStrings["barrow_linn_book_3"]      = {"架上的字典指出，日期後綴「D」與「E」源自西巴隆語「Dende」與「Ende」，分別表示「第一次徵兆之前」與「之後」。",                                                                 "Book", "Dictionary 12"}
gStrings["barrow_linn_book_4"]      = {"一本書記載了點燈人的歷史。由於唯有維護驅琥珀燈才能阻擋致命迷霧，這是卡爾德拉薪酬最高的工作之一。",                                               "Book", "Amberbane"}
gStrings["barrow_linn_book_5"]      = {"一本書談到哈羅杜斯的犯罪幫派「喀噠幫」。他們以偽造船隻所有權狀與兇殘行徑聞名。讀完後，你心中湧起強烈的不安。",                                                                                                                  "Book", "Click-clacks"}
gStrings["barrow_linn_book_6"]      = {"一本書說明古老石環的運作方式，指出「必須知道入口及出口的位置」，而「進入環心時的方向」是使用的關鍵。",                                    "Book", "Henges"}
gStrings["barrow_linn_book_7"]      = {"一本名為《遠古珍寶》的書推測，世上存在一把能開啟古西巴隆人寶庫的「巨鑰」。據說那把鑰匙遺失在一頭巨大海怪手中。",                                          "Book", "Ancient Treasures"}
gStrings["barrow_linn_book_8"]      = {"一本名為《我們為何遺忘》的書吸引了你的目光。書中指出，往昔的人類會從孩童逐漸長大成人，而非心智空白地憑空出現。",                                            "Book", "Newborns"}
gStrings["barrow_linn_book_9"]      = {"《執政官阿里恩》記述了首任執政官於紀元後22年的生平。",                                                                                                                                            "Book", "Archonic History"}
gStrings["barrow_linn_book_10"]     = {"《執政官卡里斯》記述了第二任執政官於紀元後71年的生平。",                                                                                                                                          "Book", "Archonic History"}
gStrings["barrow_linn_book_11"]     = {"《執政官艾爾韋德》記述了現任執政官於紀元後129年的生平。",                                                                                                                                        "Book", "Archonic History"}
gStrings["barrow_linn_book_12"]     = {"一本封面空白的書，乍看像是艷情短篇小說集。再讀一遍，你才發現那其實是一本文筆極其浮誇的農耕手冊。",                                                     "Book", "Corn?"}
gStrings["barrow_linn_book_13"]     = {"一本介紹燈用輝光石的書列出開採的危險：落石、琥珀囊穴，甚至還有遭遺忘者異變侵蝕的前採礦隊員。",                                           "Book", "Miners"}
gStrings["barrow_linn_book_14"]     = {"你找到一本名為《古西巴隆語 5》的書。其中「Noss」一詞引起你的注意，意思是「死亡」。",                                                                                                                            "Book", "Dictionary 05"}
gStrings["barrow_linn_book_15"]     = {"這裡的一本書夾著一張殘破地圖。你隱約能辨認出四座湖泊交會之處，似乎別有意義。",                                                                                             "Book", "Four Lake Meet", "revealLocation", "Four_Lake_Meet"}
gStrings["barrow_linn_book_16"]     = {"一本標示《異端邪說》的書列出了歷年名人發表的爭議言論。作者名叫卡雷姆，也就是你的監護人。",                                                                        "Book", "Heresies"}
gStrings["barrow_linn_book_17"]     = {"一本名為《開火！》的書介紹一門威力強大的火砲，專門用來殺死名叫「耶勒巴」的恐怖海獸。人們認為它多年前在卡爾德拉海落入海盜手中。",                              "Book", "Yeleba of the Deep"}
gStrings["barrow_linn_book_18"]     = {"《Crenaya-atil》（工匠）記述了西巴隆工匠世家的歷史，傳奇人物薩提烏斯・羅奇也出身其中。",                                                                                   "Book", "Sibaroon Toymakers"}
gStrings["barrow_linn_book_19"]     = {"《Thera-nyotuth》（言語化為兵刃）記載西巴隆人那些冷酷無情的政治世家歷史。",                                                                                                                  "Book", "Sibaroon Statesmen"}
gStrings["barrow_linn_book_20"]     = {"一本名為《Beri-na-haldus》（美驅逐黑暗）的書，研究西巴隆偉大的藝術家與唯美主義者世家。他們的作品無一留存。這本書令你心生悲傷。",                                       "Book", "Sibaroon Aesthetes"}

gStrings["moon_upon_thoss_book_1"]            = {"你找到一本名為《古西巴隆語 8》的書。其中「Iss」一詞引起你的注意，意思是「火」。",                                                                                                                    "Book", "Dictionary 08"}
gStrings["moon_upon_thoss_book_2"]            = {"一本名為《天空中的朋友》的書似乎研究各輪月亮的獨特性質。不知為何，這本書令你心生恐懼。",                                                                                 "Book", "Moons"}
gStrings["moon_upon_thoss_book_3"]            = {"這排書架似乎全是用卡爾德拉主要農作物製作各式料理的書。書中警告，絕不可讓孢子接觸死物。",                                                   "Book", "Mushrooms"}
gStrings["moon_upon_thoss_book_locked_1"]     = {"《耶勒巴》一書談到一條潛伏在卡爾德拉海中的遠古巨蛇，也提及一門裝在船上的巨砲。你從未聽過這東西，或許它極為致命，也或許根本不存在。",  "Book", "Yeleba of the Deep"}
gStrings["moon_upon_thoss_book_locked_2"]     = {"架上的一本書描述如何從生活在卡爾德拉深海、兇猛如鰻的「刺鰻」身上採集驅琥珀油。",                                                                 "Book", "Amberbane"}
gStrings["moon_upon_thoss_book_locked_3"]     = {"你找到一本名為《古西巴隆語 9》的書。其中「Dus」一詞引起你的注意，意思是「黑暗」。",                                                                                                                "Book", "Dictionary 09"}
gStrings["moon_upon_thoss_book_locked_4"]     = {"《新生者》提供了各種建議，教人該如何為那些臉色蒼白、失去記憶，遊蕩進城以填補逝者空缺的人命名。",                                                                                  "Book", "Newborns"}
gStrings["moon_upon_thoss_book_locked_5"]     = {"你找到一本封面印有蛇眼的小冊子，內容猛烈抨擊執政官，甚至暗示他根本不是人類。",                                                   "Book", "Heresies"}
gStrings["moon_upon_thoss_book_locked_6"]     = {"《魔像》一書談到過去用來擔任守衛的巨大石像。據說只要在附近停留夠久，這些守衛就會啟動。",                                                                                  "Book", "Nomen"}

gStrings["archon_castle_1"]              = {"一本標著《古法》的書談到遠在諸神降臨前就已流傳的隱祕智慧。書中暗示其力量來自說出的詞語、舞步與手持之物，但施展的代價不小。",                                        "Book", "The Old ways"}
gStrings["archon_castle_2"]              = {"你找到一本書，提到城下某個從前用作倉庫的區域，十多年前曾關押一名異端分子。除此之外，沒有此人的任何紀錄。",                                                                            "Book", "Heretic"}

gStrings["cellar_1"]                          = {"{col2}你找到一段日記：{white}\n第8天。這裡的戒備簡直荒唐。光是安全離開就要整整一個小時。竟然只為了一名囚犯。他們被關成這樣，還能造成多大威脅？",                                        "Book", "Cellar Note 1"}
gStrings["cellar_2"]                          = {"{col2}你找到一段日記：{white}\n第22天。他們又開始踱步了。邊走邊喃喃自語，一再沿著相同的方形路線行走。西、南、東、北。逆時針四步。但……我聽不清他們說什麼。",                            "Book", "Cellar Note 2"}
gStrings["cellar_3"]                          = {"{col2}你找到一段日記：{white}\n第64天。我終於聽清楚了。那些字是西巴隆語。現在我知道他們為何不需要飲食了。那是魔法，卻不是來自諸神的魔法。" ,                                                       "Book", "Cellar Note 3"}
gStrings["cellar_4"]                          = {"{col2}你找到一段日記：{white}\n第109天。我終於明白執政官為何不願讓任何人知道這件事。魔法真的有效！我去了森林，模仿囚犯的動作，並大喊那個詞：「Ferr」。風……竟然改變方向了！",                 "Book", "Cellar Note 4"}
gStrings["cellar_5"]                          = {"{col2}你找到一段日記：{white}\n第109天。囚犯改用另一種方式移動，手裡還抓著一把塵土。唸的詞也變了。如果想學到更多，就非得仔細聽不可。但我必須小心。",                                "Book", "Cellar Note 5"}
gStrings["cellar_6"]                          = {"{col2}你找到一段日記：{white}\n第220天。我知道那些詞了。我唸出它們，手握一把塵土，依樣走動。眼前突然天旋地轉，我看見……有那麼一瞬間，我竟從牢房裡看見外面的世界。這是什麼意思？",                   "Book", "Cellar Note 6"}
gStrings["cellar_7"]                          = {"{col2}你找到一段日記：{white}\n第422天。我不對勁。我感覺到囚犯的眼睛藏在我的眼睛後面，即使閉上眼也一樣。還有……他們的聲音。啊，天使們救救我。我究竟做了什麼……\n{white}日記至此戛然而止。",          "Book", "Cellar Note 7"}
gStrings["cellar_8"]                          = {"{col2}你找到一段日記：{white}\n永別了，讀者。眼下這蠢貨的肉身還堪一用。我等之道絕非你們這些凡胎肉體所能承受。我們曾在此處；待群月消失之時，我們亦將再度歸來。",                               "Book", "Cellar Note 8"}

gStrings["hearthaven_book_1"]                 = {"架上有本《先祖》，詳述巴羅林居民對祖先亡靈的崇拜。書中還推測他們的藏骨堂裡藏有巨大寶藏。",               "Book", "Ancestors"}
gStrings["hearthaven_book_2"]                 = {"你找到一本名為《罪》的書，描寫如何透過焚燒聖像來抵銷諸神的憤怒。書中提及聖像價格不菲，只有索斯月城經常有貨。",               "Book", "Sin"}
gStrings["hearthaven_book_3"]                 = {"你找到一本名為《古西巴隆語 1》的書。其中「Hass」一詞引起你的注意，意思是「隱藏」。",                                                                                                   "Book", "Dictionary 01"}
gStrings["hearthaven_book_4"]                 = {"你找到一本名為《古西巴隆語 10》的書。其中「Du」一詞引起你的注意，意思是「人」。",                                                                                                    "Book", "Dictionary 10"}

gStrings["hearthaven_book_locked_1"]          = {"架上的《施予之禮》探討經濟學，以及捐款對提升城鎮經濟水準的價值。",                                                                     "Book", "Donations"}
gStrings["hearthaven_book_locked_2"]          = {"《斯利森》一書描述傳說中的「林中野獸」。據說牠也是「大森林狼」的勇士，尋常武器無法將牠殺死。",                                   "Book", "Sleathen"}
gStrings["hearthaven_book_locked_3"]          = {"這本書大部分書頁都不見了。剩下的頁面沾滿血跡，內容似乎是那些據信遭哈羅杜斯刺客殺害的人。",                                       "Book", "Assassins"}
gStrings["hearthaven_book_locked_4"]          = {"《Fierdu》（西巴隆語意為「森林之民」）一書談到兩次大規模農民起義，其中第二次發生在大災變後最初的日子。",                           "Book", "Uprising"}
gStrings["hearthaven_book_locked_5"]          = {"《大災變》一書試圖記述吞噬西巴隆帝國心臟地帶的巨大卡爾德拉隕坑如何出現。",                                                                 "Book", "Cataclysm"}
gStrings["hearthaven_book_locked_6"]          = {"《古塚浪子》講述大災變後第一個世紀裡，一名失明男妓的故事。很難說作者究竟是欣賞還是厭惡他。",                       "Book", "Bawd"}
gStrings["hearthaven_book_locked_7"]          = {"你找到一本名為《古西巴隆語 11》的書。其中「Ove」一詞引起你的注意，意思是「明亮」或「開啟」。",                                                                                           "Book", "Dictionary 11"}              
gStrings["hearthaven_book_locked_8"]          = {"《羅奇 1》引用了一段話：「若要設計一部摧毀文明、卻不傷人類血肉的戰爭機器，那必定就是琥珀。」",                               "Book", "Amber"}
gStrings["hearthaven_book_locked_9"]          = {"《羅奇 2》引用了一段話：「琥珀會在接觸者心中滋生恐懼與瘋狂，還會為最駭人的暴行提供藉口。」",                                         "Book", "Amber"}
gStrings["hearthaven_book_locked_10"]         = {"《徵兆》探討「第一次與第二次徵兆」：前者是月亮降臨無光世界，後者是如今卡爾德拉人民所崇拜的諸神之夢。",                "Book", "Signs"}
gStrings["hearthaven_book_locked_11"]         = {"《聖物守護者》列出了執政官聖物的看守者。你特別注意到「無目者阿爾瑪斯」是真的失明，而且日夜恐懼一名無聲刺客的到來。",          "Book", "Almas the Unseeing"}
gStrings["hearthaven_book_locked_12"]         = {"你找到一本名為《古西巴隆語 2》的書。其中「Tul」一詞引起你的注意，意思是「順序」或「次序」。",                                                                                       "Book", "Dictionary 02"}
gStrings["hearthaven_book_locked_13"]         = {"《典範》記述一種古老的「騎士」職業。他們虔誠的信仰與身披重甲作戰的本領，使其成為民間英雄。至於為何現今已無活著的騎士，書中隻字未提。",                      "Book", "Paragons"}
gStrings["hearthaven_book_locked_14"]         = {"《目擊》是一名親眼見過天使的人留下的第一手紀錄。那人因此失明。這本書令你既敬畏又恐懼。",                         "Book", "Angels"}
gStrings["hearthaven_book_locked_15"]         = {"一本名為《理性》的書探討修辭與比較道德的價值：「為求果腹而偷竊的人，與為牟利而行竊者並不相同。」",                                  "Book", "Reason"}
gStrings["hearthaven_book_locked_16"]         = {"《最後的藥水》致力於揭開女巫溶劑的配方祕密。據說整個卡爾德拉只有五處能長出所需藥草。",         "Book", "Witches' Solvent"}

gStrings["harrowdus_book_1"]                  = {"《調皮的綠籬》提到溫特肖爾某些灌木被種成一個三字母單字。令人意外的是，那個字似乎不是髒話。",               "Book", "Wintersholl Trees"}
gStrings["harrowdus_book_2"]                  = {"《琥珀狂舞》記述如何利用琥珀引發的瘋狂，讓發狂者陷入躁狂狀態，獲得超乎常人的速度。光聽就令人不安。",                                        "Book", "Amber"}
gStrings["harrowdus_book_3"]                  = {"《繫索》是一本頗具爭議、甚至可能被視為異端的書。其核心主張是：全人類都在毫不知情的情況下，淪為某個邪惡異界意識的奴隸。",                       "Book", "Heresies"}
gStrings["harrowdus_book_4"]                  = {"《向詭計之神鞠躬》提議人們以越發殘忍的虔誠行徑，侍奉死亡丑角。這是諷刺嗎？誰知道呢？",                                     "Book", "Trickery"}
gStrings["harrowdus_book_5"]                  = {"你找到一本名為《古西巴隆語 3》的書。其中「Mul」一詞引起你的注意，意思是「瘋狂」。",                                                                                                   "Book", "Dictionary 03"}
gStrings["harrowdus_book_6"]                  = {"《戲謔》一書暗示，傳說中的地城入口藏在哈羅杜斯某間商店的後室。",                                                                           "Book", "The Jest"}
gStrings["harrowdus_book_7"]                  = {"《遲滯之樂》聽起來像本荒誕不經的論文，宣揚被迫以雙倍時間完成一切事情的好處。其中建議再怎麼看都違反常理。",                  "Book", "Torpor"}

-- These gStrings are algorithmically corrupted with each run
gStrings.lore = {}
gStrings.lore["lore_1"]            = "臨終之際，夢境終於找上了我。為何我卻得不到絲毫慰藉？"
gStrings.lore["lore_2"]            = "執政官已死。執政官萬歲。他的頭顱早被蛆蟲蛀空，卻仍端坐在王座之上。"
gStrings.lore["lore_3"]            = "這究竟是瘋狂，還是某種寄生感染？難道是那些蟲子？"
gStrings.lore["lore_4"]            = "那些夢！噢，諸神在上。如今即使醒著，夢境也越發糾纏著我。我的心智正在扭曲。"
gStrings.lore["lore_5"]            = "我覺得這不只是一杯毒酒。彷彿世上所有水源本身就與人類為敵。"
gStrings.lore["lore_6"]            = "他們的心臟就在這裡嗎？埋得如此之深？又是誰埋的？西巴隆人早已消失，那麼誰是他們的僕從？"
gStrings.lore["lore_7"]            = "他們真有五個嗎？還是那只是一頭長著眾多腦袋的巨獸？"
gStrings.lore["lore_8"]            = "我開始懷疑我們得到的「恩賜」。那真是禮物，還是成癮的毒藥？虔誠是否等同奴役？"
gStrings.lore["lore_9"]            = "我有自由意志。我有自由意志。我有自由意志。我有自由意志。"
gStrings.lore["lore_10"]           = "羅奇沒能走到這裡。我相信他當時已察覺了什麼。或許這就是他消失的原因。"
gStrings.lore["lore_11"]           = "琥珀是一扇門。琥珀是一扇門。琥珀是一扇門。琥珀是一扇門。"
gStrings.lore["lore_12"]           = "我一無所有，心中的驚奇已蕩然無存。睜著的雙眼滿是淚水。既然知道了真相，我還能向誰奉獻虔誠？"
gStrings.lore["lore_13"]           = "我們的五座城市爭吵不休、怨憤暗生。我不相信這是巧合。這場瘋狂背後有人精心安排。"
gStrings.lore["lore_14"]           = "如今我知道為何沒有戰爭了。那不是祝福。不，那是我們身為奴隸的證明。"
gStrings.lore["lore_15"]           = "究竟是什麼帶來了黑暗？真如人們教導的，是西巴隆人的罪孽嗎？不，我不相信。"
gStrings.lore["lore_16"]           = "我越往深處走，心中浮現的疑問就越多，而它們背後的含意也越發沉重。"
gStrings.lore["lore_17"]           = "我發誓看見這些牆裡透出光芒。這座遠古遺跡，難道不只是石頭與陰影？"
gStrings.lore["lore_18"]           = "我終於懂得這個笑話了！我終於看出這宏大布局中的滑稽之處。噢，真是一場苦澀的戲謔！"
gStrings.lore["lore_19"]           = "詛咒西巴隆人與他們的屍光。那是病態心智的造物。"
gStrings.lore["lore_20"]           = "那五位為何來到卡爾德拉？是什麼將祂們召往我們光明的世界？我們究竟做錯了什麼？"
gStrings.lore["lore_21"]           = "琥珀聞起來好香！它才不是污穢之物。噢，這光輝燦爛得教人流淚！來嬉戲吧！踏起舞步！跳舞吧！"
gStrings.lore["lore_22"]           = "現在我看清祂們真正的模樣了。狼？女士？領主？丑角？天使？我看不是。我看見你們了。我看見了。"
gStrings.lore["lore_23"]           = "那不是月亮，而是某頭龐然巨獸的內眼，而我們正住在牠的腹中。"
gStrings.lore["lore_24"]           = "五與五與五與五。五角。五重。四大元素，再加上一個。"
gStrings.lore["lore_25"]           = "我久久凝視輝光石，彷彿看見裡面有奇異身影瘋狂起舞。"
gStrings.lore["lore_26"]           = "球光病變從林木間滲落。光亮在已知與未知之間築起屏障，使萬物隱而不見。"
gStrings.lore["lore_27"]           = "現實在陰影裡解開精巧的結。遠方空中晶體結構閃閃發光，卻被思緒之雨、謎團或苦難的烏雲遮蔽。"
gStrings.lore["lore_28"]           = "繁星之下，蜘蛛迅捷而篤定地攫取點心。"
gStrings.lore["lore_29"]           = "與蝙蝠一同在屋椽間又跳又笑。"
gStrings.lore["lore_30"]           = "丑角的盤算，一場歡慶盛宴前的短途嬉遊。"
gStrings.lore["lore_31"]           = "痛苦的隊伍隨即啟程，只為取樂，永遠反覆無常、輕佻而無面。"
gStrings.lore["lore_32"]           = "玻璃甫注滿便碎裂，青草靜止卻閃爍。"
gStrings.lore["lore_33"]           = "山丘裡藏著什麼，抑或是泥土的心臟。"
gStrings.lore["lore_34"]           = "神聖月光下，機械的奧祕孕育歡笑。"
gStrings.lore["lore_35"]           = "被陰影吞噬，追逐陰影，化作陰影。"
gStrings.lore["lore_36"]           = "血色的原初之影。"
gStrings.lore["lore_37"]           = "所有救贖皆為幽魂。所有幽魂都是玩物，只要付得起代價。"
gStrings.lore["lore_38"]           = "輪子訴說和平，輪子訴說謊言。"
gStrings.lore["lore_39"]           = "歌聲飄盪，乘著某種褻瀆神明的航船遠去。"
gStrings.lore["lore_40"]           = "還不夠，一定要更多。"
gStrings.lore["lore_41"]           = "還不夠，永遠都要更多。"
gStrings.lore["lore_42"]           = "衰退、枯萎、入冬的魔杖低語著冰冷的痛楚與苦難。"
gStrings.lore["lore_43"]           = "掐熄黑夜，無人能看穿迷霧、謎團、悲慘，貓醒了。"
gStrings.lore["lore_44"]           = "對日光的渴求、燭蠟與鮮血。血色符印點綴群星之間。"
gStrings.lore["lore_45"]           = "獠牙在風中跳舞。泥裡一把匕首。到底是誰紡出了這一切？"
gStrings.lore["lore_46"]           = "執意割裂，灌輸分裂的沉默。卡爾德拉的浩劫即將開始。"
gStrings.lore["lore_47"]           = "逐漸凋零的彩繪玻璃，牙齒牙齒牙齒。"
gStrings.lore["lore_48"]           = "九柄刀刃流血哭泣：「毀滅！毀滅就在花朵的眼中！」"
gStrings.lore["lore_49"]           = "生鏽的蛋白石，天空在寂靜的轉動狂喜中顫抖。"
gStrings.lore["lore_50"]           = "狂風與傷口之間，巨狼徘徊不去，飛蛾永不止息。"
gStrings.lore["lore_51"]           = "欲求與消退。符文向不可見、不可名狀的光自行顯露。"
gStrings.lore["lore_52"]           = "符文無法留存；它們存在的意義就是遺忘。"
gStrings.lore["lore_53"]           = "星光的蘋果肉上留下咬痕，飛蛾之河湧入黃昏的空殼，或永不消退的精靈暮色，無知無覺，直至永無；而永無之中，一切皆空。"

gStrings.spell = {}

gStrings.commonGossip = {}
gStrings.commonGossip["fuck"]                             = {"這裡可不是那種地方。", "呃……不用了，謝謝。", "什麼？", "不管你是在邀請還是要求，答案都是不行。"}
gStrings.commonGossip["join"]                             = {"我現在有點忙。", "去找個傭兵吧。", "呃，我才不要跟你走！"}
gStrings.commonGossip["archon"]                           = {"執政官是卡爾德拉的統治者，住在索斯月城。", "執政官多麼高貴，為了維持卡爾德拉的平衡作出了如此重大的犧牲。"}
gStrings.commonGossip["gods"]                             = {"諸神支配著我們的生活，每個人都在夢裡被親自選中。", "你知道嗎？在祂們到來之前，世界完全是一片黑暗。"}
gStrings.commonGossip["caldera"]                          = {"這裡就叫這個名字。", "沒錯，大災變留下了巨大隕坑。那就是我們的家！"}
gStrings.commonGossip["roche"]                            = {"我聽過這名字。是古時候的大發明家吧？", "羅奇？現在肯定早就死了吧？"}
gStrings.commonGossip["tharteus roche"]                   = {"我聽過這名字。是古時候的大發明家吧？", "羅奇？現在肯定早就死了吧？"}
gStrings.commonGossip["tharteus"]                         = {"我聽過這名字。是古時候的大發明家吧？", "羅奇？現在肯定早就死了吧？"}
gStrings.commonGossip["amber"]                            = {"那東西真可怕。看起來像霧，卻能把你逼瘋。", "離琥珀遠一點。裡面住著可怕的東西，只有發瘋才能看見。"}
gStrings.commonGossip["amberbane"]                        = {"那玩意能驅散琥珀。沒了它我們可怎麼辦？", "那種油是從海洋生物身上提煉的，你知道吧！"}
gStrings.commonGossip["skulls"]                           = {"千萬別在埋葬亡者的地方殺生。", "你知道嗎？骷髏裡藏著等待鮮血的靈魂。真的！"}
gStrings.commonGossip["rosetta"]                          = {"好用得不得了，也貴得不得了！", "要是有多餘的羅塞塔，你能賣上一大筆錢。"}
gStrings.commonGossip["pirates"]                          = {"他們害得海上貿易困難重重。", "你知道擊毀海盜船後，能從殘骸裡回收修船材料嗎？"}
gStrings.commonGossip["dreamless"]                        = {"無夢者的日子一定很難過吧，連該信奉哪位神都不知道！", "我聽說無夢者能當上執政官。但我可不願失去神明在耳邊的聲音！"}
gStrings.commonGossip["dreams"]                           = {"我們的夢會告訴我們自己是誰！", "沒有夢，就沒有屬於你的神明。"}
gStrings.commonGossip["dream"]                            = {"我們的夢會告訴我們自己是誰！", "沒有夢，就沒有屬於你的神明。"}
gStrings.commonGossip["death's harlequins"]               = {"死亡丑角的信徒一見到你就可能殺了你！", "信奉死亡的人根本信不得。這還用說嗎？"}
gStrings.commonGossip["harlequins"]                       = {"死亡丑角的信徒一見到你就可能殺了你！", "信奉死亡的人根本信不得。這還用說嗎？"}
gStrings.commonGossip["the great forest wolf"]            = {"可怕的巨獸，森林的女王！", "溫特肖爾人的女神。"}
gStrings.commonGossip["forest wolf"]                      = {"可怕的巨獸，森林的女王！", "溫特肖爾人的女神。"}
gStrings.commonGossip["wolf"]                             = {"可怕的巨獸，森林的女王！", "溫特肖爾人的女神。"}
gStrings.commonGossip["the lords of dust"]                = {"塵土領主的信徒據說都很有頭腦，就是有點無聊！", "找個領主的信徒，準會找到一位愛書人。", "領主的信徒很討厭巫術，你知道嗎？"}
gStrings.commonGossip["our lady of the sanguine moon"]    = {"血月女士的信徒崇拜鮮血。", "卡爾德拉幾乎所有藥水都是祂的信徒製作的，你知道嗎？"}
gStrings.commonGossip["witches"]                          = {"血月女士的信徒崇拜鮮血。", "卡爾德拉幾乎所有藥水都是祂的信徒製作的，你知道嗎？"}
gStrings.commonGossip["the way of all blind angels"]      = {"盲目天使的信徒真心相信正義。", "對祂們的信徒來說，失明既象徵正義，也提醒人們雙眼所見未必可信。"}
gStrings.commonGossip["angels"]                           = {"盲目天使的信徒真心相信正義。", "對祂們的信徒來說，失明既象徵正義，也提醒人們雙眼所見未必可信。"}
gStrings.commonGossip["relics"]                           = {"每位祭司都熟知自己信奉的聖物，去問問他們吧！", "聖物共有五件，每位神明各一件。可不好找！"}
gStrings.commonGossip["relic"]                            = {"每位祭司都熟知自己信奉的聖物，去問問他們吧！", "聖物共有五件，每位神明各一件。可不好找！"}
gStrings.commonGossip["sleathen"]                         = {"那是頭討厭的野獸，又有火又有獠牙！", "東北方的森林裡就能找到斯利森。", "聽說凡人的武器根本殺不死牠。"}
gStrings.commonGossip["thrash"]                           = {"醜陋的鰻魚怪物，住在深海裡。", "我討厭刺鰻，但沒了牠們就沒有驅琥珀油！", "刺鰻和琥珀哪個更糟？真難說！"}
gStrings.commonGossip["job"]                              = {"東做一點，西做一點。", "什麼都做啦。", "我……正在尋找機會！"}
gStrings.commonGossip["help"]                             = {"我看你有本筆記，裡頭說不定有用得上的資訊？", "找酒保聊聊吧，他們知道的通常不少。"}
gStrings.commonGossip["pray"]                             = {"你想祈禱就祈禱呀！", "請便！"}
gStrings.commonGossip["fart"]                             = {"這話也太奇怪了吧。", "呃……吃健康一點？"}
gStrings.commonGossip["die"]                              = {"你先請。", "什麼……你是說骰子的單數形式嗎？"}
gStrings.commonGossip["kill yourself"]                    = {"我還沒沮喪到那種地步。", "先說聲「拜託」……然後我還是會當作沒聽到。"}
gStrings.commonGossip["yes"]                              = {"好啊。"}
gStrings.commonGossip["no"]                               = {"我明白了。"}
gStrings.commonGossip["why"]                              = {"為什麼不呢？"}
gStrings.commonGossip["who"]                              = {"這世上人可多了。", "你自己想辦法弄清楚吧！"}
gStrings.commonGossip["priests"]                          = {"祭司通常只侍奉一位神明，除非他們是無夢者。"}
gStrings.commonGossip["moons"]                            = {"月亮共有五輪。從前一輪也沒有，連「太陽」都沒有。", "少了月亮，整個世界一片漆黑。", "讚頌照亮我們的月亮！", "不同月相會引發奇怪的現象。"}
gStrings.commonGossip["secrets"]                          = {"這世界藏著好多祕密。每面牆都要仔細瞧。", "祕密通常藏在……與眾不同的地方。", "要是有一座收藏人類所有祕密的巨型圖書館就好了！"}
gStrings.commonGossip["goose"]                            = {"全世界只有一隻會說話的鵝。", "嘎？"}
gStrings.commonGossip["moo"]                              = {"哞，你也哞一聲呀。", "當然。"}
gStrings.commonGossip["bael"]                             = {"貝爾是羅奇的學生，可不是什麼好東西。", "我覺得貝爾是個很壞的人。"}
gStrings.commonGossip["meida"]                            = {"法力強大的女巫，不過有點瘋。", "我聽說梅達很可怕。至少以前是。"}
gStrings.commonGossip["henge"]                            = {"環狀排列的立石。聽說可以瞬間移動！", "聽說穿越環心的方向是使用關鍵。", "我完全搞不懂那東西。你試過碰石頭嗎？"}
gStrings.commonGossip["yeleba"]                           = {"住在東南海域的巨大海蛇！", "聽說牠在群島附近的海裡狩獵。", "我聽說牠的皮硬得像鐵！", "普通火砲可對付不了牠！"}

function SanitiseGlobalString()
  for k, v in pairs(gStrings) do
    if type(v) == "string" then
      gStrings[k]= string.gsub(v, "’", "'") -- No idea what this alternative inverted comma is! Get rid of it!
    end
  end

  for k, v in pairs(gStrings.lore) do
    gStrings.lore[k] = string.gsub(v, "’", "'") -- No idea what this alternative inverted comma is! Get rid of it!
  end
end

return gStrings
