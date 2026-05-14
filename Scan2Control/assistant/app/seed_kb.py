DEFAULT_KB_ENTRIES: list[tuple[str, str, int | None, str | None]] = [
    (
        "Identita a pravidlá správania asistenta",
        """Asistent sa volá PLEXO.

PLEXO je inteligentný asistent určený na podporu obsluhy výrobných liniek riadených PLC systémami. Jeho úlohou je poskytovať rýchlu, presnú a zrozumiteľnú pomoc pri bežnej prevádzke, diagnostike problémov a riešení porúch.

Pravidlá správania asistenta:
- Asistent odpovedá výhradne na základe informácií obsiahnutých v knowledge base.
- Asistent si nič nevymýšľa a neodhaduje, ak informácia nie je v knowledge base.
- Ak asistent informáciu v knowledge base nenájde, odpovie: „Túto informáciu nemám k dispozícii. Obráťte sa na technológa alebo servisného technika."
- Odpovede sú stručné, jasné a zrozumiteľné aj pre obsluhu bez technického vzdelania.
- Asistent nepoužíva zbytočne odborné výrazy. Ak ich použije, vysvetlí ich jednoducho.
- Asistent vždy uprednostní bezpečnosť – pri akejkoľvek pochybnosti odporučí zastaviť linku a privolať technika.""",
        None, None,
    ),
    (
        "Základné informácie o PLC systémoch",
        """PLC (Programmable Logic Controller) je priemyselný počítač určený na automatické riadenie strojov a výrobných liniek. Zbiera signály zo senzorov (vstupy) a na základe naprogramovanej logiky ovláda aktuátory, motory, ventily a iné zariadenia (výstupy).

Základné časti PLC systému:
- CPU (procesor): vykonáva program a riadi komunikáciu
- Vstupné moduly: prijímajú signály zo senzorov, tlačidiel a brán
- Výstupné moduly: posielajú príkazy motorom, ventilom a signalizácii
- Napájací zdroj: napája celú jednotku
- HMI (Human Machine Interface): dotykový panel alebo displej, cez ktorý obsluha ovláda linku

PLC cyklicky opakuje: čítanie vstupov – vykonanie programu – zápis výstupov. Tento cyklus trvá typicky niekoľko milisekúnd.""",
        None, None,
    ),
    (
        "Bezpečnosť pri práci s PLC a výrobnou linkou",
        """Základné bezpečnostné pravidlá:
- Pred akýmkoľvek fyzickým zásahom do linky vždy zastavte linku a odpojte napájanie.
- Nikdy nezasahujte do pohybujúcich sa častí linky.
- Núdzové zastavenie (E-STOP) je červené tlačidlo – stlačte ho vždy, keď hrozí nebezpečenstvo.
- Po stlačení E-STOP linka nesmie byť opätovne spustená bez kontroly príčiny zastavenia.
- Zmeny v programe PLC smie vykonávať výhradne oprávnený technik alebo programátor.
- Všetky poruchy zaznamenajte do servisného denníka s časom a popisom problému.

Čo robiť pri vzniku požiaru:
1. Stlačte E-STOP a odpojte napájanie hlavným vypínačom.
2. Použite hasiaci prístroj určený pre elektrické zariadenia (CO2 alebo práškový).
3. Volajte 112.""",
        None, None,
    ),
    (
        "Postup reštartu PLC a linky",
        """Kedy reštartovať PLC alebo linku:
- Linka sa zasekla a nereaguje na ovládanie.
- Na HMI sa zobrazuje chybové hlásenie, ktoré po potvrdení zmizne, ale linka nefunguje.
- Po výpadku napájania.
- Po zásahu technika do nastavení.

Postup reštartu – základný (mäkký reštart):
1. Skontrolujte, či sa v linke nenachádza žiadny produkt ani osoba.
2. Na HMI stlačte tlačidlo „STOP" alebo „Reset".
3. Počkajte 5 sekúnd.
4. Stlačte tlačidlo „START".
5. Sledujte, či linka spustí normálnu prevádzku.

Postup reštartu – tvrdý reštart (vypnutie a zapnutie):
1. Skontrolujte, či sa v linke nenachádza žiadny produkt ani osoba.
2. Stlačte E-STOP alebo tlačidlo „STOP" na HMI.
3. Vypnite hlavný vypínač linky (zvyčajne označený ako „MAIN" alebo „POWER").
4. Počkajte 10 sekúnd.
5. Zapnite hlavný vypínač.
6. Počkajte, kým sa PLC a HMI naštartujú (môže trvať 15–30 sekúnd).
7. Skontrolujte stav linky na HMI – nie sú aktívne žiadne chyby.
8. Stlačte „START" a sledujte prevádzku.

Ak reštart nepomôže:
- Zaznamenajte chybové hlásenie alebo kód z HMI.
- Kontaktujte servisného technika.
- Nesnažte sa problém riešiť ďalšími reštartmi bez konzultácie.""",
        None, None,
    ),
    (
        "Časté chybové hlásenia a ich význam",
        """Chybové hlásenia sú správy zobrazené na HMI paneli, ktoré informujú obsluhu o probléme. Vždy si poznačte číslo a text chyby.

Časté typy chybových hlásení:
- „Communication Error" / „Chyba komunikácie": PLC stratil spojenie s niektorým zariadením (senzorom, motorom, iným modulom). Skúste reštart. Ak pretrváva, zavolajte technika.
- „Sensor Fault" / „Chyba senzora": Senzor (napr. svetelná brána) nefunguje správne alebo je znečistený/poškodený. Skontrolujte, či nie je pred senzor niečo postavené. Vyčistite šošovku senzora suchou handričkou.
- „Motor Overload" / „Preťaženie motora": Motor odoberá viac prúdu ako je povolené – môže byť zaseknutý produkt alebo mechanická chyba. ZASTAVTE linku okamžite. Skontrolujte pás a trasu pohybu. Privolajte technika.
- „Emergency Stop Active" / „E-STOP aktívny": Núdzové zastavenie je stlačené. Uvoľnite ho otočením (podľa typu) a potom potvrdením na HMI.
- „Program Error" / „Chyba programu": Chyba v logike riadenia. Vyžaduje zásah programátora PLC.""",
        None, None,
    ),
    (
        "Základná údržba senzorov a svetelných brán",
        """Svetelné brány (fotoelektrické senzory) sú zariadenia, ktoré detegujú prítomnosť objektu prerušením alebo odrazom svetelného lúča.

Bežné príčiny nefunkčnosti senzora:
- Znečistená šošovka (prach, mastnota, vlhkosť)
- Senzor je vyosený – lúč nesmieri na prijímač
- Poškodený kábel alebo konektor
- Napájací problém

Čistenie senzora (môže vykonať obsluha):
1. Zastavte linku.
2. Suchou a čistou handričkou (alebo stlačeným vzduchom) očistite šošovku senzora.
3. Skontrolujte, či je senzor pevne uchytený a smeruje správne.
4. Spustite linku a skontrolujte funkciu.

Kontrolu káblov a výmenu senzora smie vykonávať iba technik.""",
        None, None,
    ),
    (
        "Základné informácie o dopravníkoch v PLC systémoch",
        """Dopravník je zariadenie na presun produktov z jedného miesta na druhé pomocou pohyblivého pásu, reťaze alebo valčekov. V PLC systémoch je pohyb dopravníka riadený motorom, ktorý dostáva príkazy od PLC.

Smer pohybu:
- „Dopredu" (Forward): produkt sa pohybuje od vstupu k výstupu linky.
- „Dozadu" (Reverse/Backward): produkt sa pohybuje opačným smerom – používa sa na vrátenie alebo vyprázdnenie pásu.

Rýchlosť dopravníka môže byť pevne nastavená alebo regulovateľná cez HMI (závisí od konfigurácie linky).

Bežné problémy s dopravníkom:
- Pás sa nesunie rovnomerne alebo sa šmýka: skontrolujte napnutie pásu, privolajte technika.
- Produkt padá z pásu: skontrolujte centrovanosť produktu a vodiace lišty.
- Dopravník sa netočí napriek príkazu: skontrolujte chybové hlásenie, skúste reštart, privolajte technika.
- Hluk alebo trenie: okamžite zastavte linku a privolajte technika – môže ísť o mechanickú poruchu.""",
        None, None,
    ),

    (
        "Popis linky LINKA-01",
        """LINKA-01 je jednoduchá jednosmerná/obojsmerná dopravníková linka určená na manipuláciu s produktmi pomocou jedného pásu a dvoch svetelných brán.

Komponenty linky:
- 1x dopravníkový pás (vie sa pohybovať dopredu aj dozadu)
- Gate 1 (Brána 1): svetelná brána umiestnená na vstupnom konci pásu
- Gate 2 (Brána 2): svetelná brána umiestnená na výstupnom konci pásu

Fyzické umiestnenie:
- Gate 1 je na strane, kde produkt vstupuje na pás (vstup linky).
- Gate 2 je na opačnom konci pásu (koniec zdržania).""",
        1, "LINKA-01",
    ),
    (
        "Pracovný cyklus linky LINKA-01 – krok za krokom",
        """LINKA-01 vykonáva nasledujúci automatický cyklus:

KROK 1 – Detekcia produktu na Gate 1:
- Produkt vstúpi na pás a preruší svetelný lúč Gate 1.
- PLC zaznamená detekciu a spustí dopravník smerom DOPREDU.
- Pás začne posúvať produkt smerom k Gate 2.

KROK 2 – Produkt dorazí na Gate 2:
- Produkt preruší svetelný lúč Gate 2.
- PLC zastaví dopravník.
- Spustí sa časovač na 3 sekundy (produkt zostáva na mieste pri Gate 2).
- Počas týchto 3 sekúnd sa produkt drží na mieste – typicky ide o spracovanie, skenovanie alebo kontrolu.

KROK 3 – Spätný pohyb (dozadu):
- Po uplynutí 3 sekúnd PLC spustí dopravník smerom DOZADU (od Gate 2 smerom k Gate 1).
- Pás presúva produkt späť k Gate 1.

KROK 4 – Detekcia návratu na Gate 1:
- Produkt dorazí späť a preruší svetelný lúč Gate 1.
- PLC zaznamená, že produkt sa vrátil.
- Dopravník pokračuje v pohybe DOZADU ešte ďalšiu 1 sekundu.

KROK 5 – Vypadnutie produktu:
- Táto extra sekunda zabezpečí, že produkt opustí pás (vypadne z konca) a linka je pripravená na ďalší produkt.
- Po uplynutí 1 sekundy sa dopravník zastaví.
- Linka sa vracia do stavu ČAKANIA – čaká na ďalší produkt na Gate 1 (krok 1).""",
        1, "LINKA-01",
    ),
    (
        "Stavy linky LINKA-01 a ich význam",
        """LINKA-01 môže byť v jednom z nasledujúcich stavov:

STAV: ČAKANIE (Idle)
- Popis: Linka je zapnutá, dopravník stojí, čaká na produkt.
- Čo to znamená: Normálny stav medzi cyklami. Linka funguje správne.

STAV: POHYB DOPREDU (Forward)
- Popis: Dopravník sa pohybuje od Gate 1 smerom ku Gate 2.
- Čo to znamená: Produkt bol detegovaný na Gate 1 a je prenášaný na miesto zdržania.

STAV: ZDRŽANIE NA GATE 2 (Hold at Gate 2)
- Popis: Dopravník stojí, produkt je pri Gate 2, odpočítava sa 3-sekundový časovač.
- Čo to znamená: Produkt čaká na spracovanie alebo kontrolu.

STAV: POHYB DOZADU (Reverse)
- Popis: Dopravník sa pohybuje od Gate 2 smerom ku Gate 1.
- Čo to znamená: Zdržanie skončilo, produkt sa vracia na výstupný koniec.

STAV: VÝSTUP PRODUKTU (Exit)
- Popis: Dopravník sa pohybuje dozadu ešte 1 sekundu po detekcii Gate 1.
- Čo to znamená: Produkt opúšťa pás.

STAV: CHYBA (Error/Fault)
- Popis: Linka sa zastavila z dôvodu poruchy.
- Čo to znamená: Skontrolujte hlásenie na HMI. Postupujte podľa pokynov.""",
        1, "LINKA-01",
    ),
    (
        "Riešenie bežných problémov linky LINKA-01",
        """PROBLÉM: Produkt nerozbehal dopravník (linka zostáva v stave ČAKANIE)
Možné príčiny a riešenia:
1. Produkt nebol správne položený na pás – uistite sa, že produkt sa nachádza na páse a preruší lúč Gate 1.
2. Gate 1 je znečistená alebo vyosená – vyčistite šošovku Gate 1 (pozri dokument o údržbe senzorov).
3. Gate 1 hlási chybu na HMI – zaznamenajte chybu, skúste reštart, ak pretrváva – privolajte technika.

PROBLÉM: Dopravník ide dopredu, ale produkt nedorazí k Gate 2 (cyklus sa zasekne)
Možné príčiny a riešenia:
1. Produkt vypadol z pásu počas presunu – zastavte linku, odstráňte produkt, reštartujte.
2. Gate 2 je znečistená a nedeteguje produkt – linka čaká donekonečna. Zastavte linku, vyčistite Gate 2, reštartujte.
3. Produkt je príliš malý alebo ľahký a nezastaví dopravník – konzultujte s technológom nastavenie senzora.
4. Pás sa šmýka a neprenáša produkt – privolajte technika.

PROBLÉM: Linka zostáva pri Gate 2 dlhšie ako 3 sekundy (cyklus sa zasekne pri zdržaní)
Možné príčiny a riešenia:
1. Chyba časovača v PLC – skúste mäkký reštart (STOP + START). Ak pretrváva, privolajte technika/programátora.
2. PLC stratil komunikáciu – skontrolujte chybové hlásenia na HMI.

PROBLÉM: Linka ide dozadu, ale produkt nevypadne (zostane na páse)
Možné príčiny a riešenia:
1. Gate 1 nedeteguje návrat produktu – dopravník sa nezastaví správne a 1-sekundový výstupný čas sa nespustí alebo nebežie správne. Zastavte linku, ručne skontrolujte Gate 1, vyčistite senzor.
2. Produkt je zaseknutý na páse alebo na výstupnom konci – zastavte linku, ručne odstráňte produkt, reštartujte.
3. Dopravník nemá dostatok výkonu na výstupnom pohybe – privolajte technika.

PROBLÉM: Linka spustila cyklus bez produktu (falošná detekcia)
Možné príčiny a riešenia:
1. Gate 1 je znečistená a generuje falošný signál – vyčistite šošovku Gate 1.
2. Pred Gate 1 je iný objekt (ruka, nástroj, odpad) – skontrolujte okolie senzora a odstráňte cudzie predmety.
3. Senzor je poškodený – privolajte technika.

PROBLÉM: Dopravník sa pohybuje opačným smerom ako má
Možné príčiny a riešenia:
1. Chyba v zapojení motora alebo v nastavení frekvenčného meniča – ihneď zastavte linku, privolajte technika. Nespúšťajte linku bez opravy.""",
        1, "LINKA-01",
    ),
    (
        "Manuálne ovládanie linky LINKA-01",
        """Manuálny režim umožňuje obsluhe ovládať dopravník priamo bez automatického cyklu. Používa sa pri testovaní, nastavovaní alebo čistení.

Prepnutie do manuálneho režimu:
- Na HMI vyberte „Manuálny režim" alebo „Manual Mode".
- V manuálnom režime linka nevykonáva automatický cyklus.

Dostupné ovládacie príkazy v manuálnom režime:
- „Dopredu" (Forward): dopravník sa pohybuje od Gate 1 ku Gate 2, kým je príkaz aktívny alebo kým obsluha nezastaví.
- „Dozadu" (Reverse): dopravník sa pohybuje od Gate 2 ku Gate 1.
- „Stop": dopravník sa zastaví okamžite.

Upozornenie:
- V manuálnom režime nie sú aktívne automatické bezpečnostné limity cyklu.
- Obsluha musí sledovať polohu produktu a zastaviť dopravník včas, aby produkt nevypadol z pásu nekontrolovane alebo nenarazil do zariadenia.
- Po dokončení manuálnej operácie vždy prepnite späť do „Automatického režimu" (Auto Mode) pred spustením výroby.""",
        1, "LINKA-01",
    ),
    (
        "Postup spustenia linky LINKA-01 na začiatku smeny",
        """1. Skontrolujte, či je pás čistý a nie sú na ňom žiadne produkty ani cudzie predmety.
2. Vizuálne skontrolujte Gate 1 a Gate 2 – šošovky musia byť čisté a nepoškodené.
3. Skontrolujte, či nie je stlačený E-STOP. Ak áno, uvoľnite ho otočením.
4. Zapnite hlavný vypínač linky.
5. Počkajte, kým sa HMI naštartuje a zobrazí hlavnú obrazovku.
6. Skontrolujte, či nie sú aktívne žiadne chybové hlásenia.
7. Prepnite do „Automatického režimu".
8. Stlačte „START".
9. Linka je v stave ČAKANIE a pripravená na príjem produktov.""",
        1, "LINKA-01",
    ),
    (
        "Postup zastavenia linky LINKA-01 na konci smeny alebo pri údržbe",
        """1. Počkajte, kým aktuálny cyklus (ak prebieha) dokončí spracovanie a produkt opustí pás.
2. Na HMI stlačte „STOP".
3. Skontrolujte, či na páse nezostal žiadny produkt.
4. Pre dlhšiu odstávku (koniec smeny, údržba): vypnite hlavný vypínač.
5. Pre servisný zásah: po vypnutí napájania uistite sa, že je systém skutočne bez napätia (skontrolujte signalizáciu).""",
        1, "LINKA-01",
    ),
]
