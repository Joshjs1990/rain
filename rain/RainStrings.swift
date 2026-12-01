import Foundation

// MARK: - Localisation

enum RainStrings {
    /// [language: (show clock, done, scene, heavy rain)] — every language macOS can be set to.
    private static let table: [String: (String, String, String, String)] = [
        "en": ("Show clock", "Done", "Scene", "Heavy rain"),
        "ar": ("إظهار الساعة", "تم", "المشهد", "مطر غزير"),
        "bg": ("Показвай часовник", "Готово", "Сцена", "Силен дъжд"),
        "bn": ("ঘড়ি দেখান", "সম্পন্ন", "দৃশ্য", "ভারী বৃষ্টি"),
        "ca": ("Mostra el rellotge", "Fet", "Escena", "Pluja intensa"),
        "cs": ("Zobrazovat hodiny", "Hotovo", "Scéna", "Silný déšť"),
        "da": ("Vis ur", "Færdig", "Scene", "Kraftig regn"),
        "de": ("Uhr anzeigen", "Fertig", "Szene", "Starker Regen"),
        "el": ("Εμφάνιση ρολογιού", "Τέλος", "Σκηνή", "Έντονη βροχή"),
        "es": ("Mostrar reloj", "OK", "Escena", "Lluvia intensa"),
        "et": ("Kuva kell", "Valmis", "Stseen", "Tugev vihm"),
        "fi": ("Näytä kello", "Valmis", "Näkymä", "Rankkasade"),
        "fr": ("Afficher l’horloge", "OK", "Scène", "Pluie intense"),
        "gu": ("ઘડિયાળ બતાવો", "થઈ ગયું", "દૃશ્ય", "ભારે વરસાદ"),
        "he": ("הצגת שעון", "סיום", "סצנה", "גשם כבד"),
        "hi": ("घड़ी दिखाएँ", "पूर्ण", "दृश्य", "तेज़ बारिश"),
        "hr": ("Prikaži sat", "Gotovo", "Scena", "Jaka kiša"),
        "hu": ("Óra megjelenítése", "Kész", "Jelenet", "Erős eső"),
        "id": ("Tampilkan jam", "Selesai", "Adegan", "Hujan lebat"),
        "it": ("Mostra orologio", "Fine", "Scena", "Pioggia intensa"),
        "ja": ("時計を表示", "完了", "シーン", "強い雨"),
        "kk": ("Сағатты көрсету", "Дайын", "Көрініс", "Нөсер жаңбыр"),
        "kn": ("ಗಡಿಯಾರ ತೋರಿಸಿ", "ಮುಗಿದಿದೆ", "ದೃಶ್ಯ", "ಭಾರೀ ಮಳೆ"),
        "ko": ("시계 표시", "완료", "장면", "강한 비"),
        "lt": ("Rodyti laikrodį", "Atlikta", "Scena", "Smarkus lietus"),
        "lv": ("Rādīt pulksteni", "Gatavs", "Aina", "Stiprs lietus"),
        "ml": ("ക്ലോക്ക് കാണിക്കുക", "പൂർത്തിയായി", "ദൃശ്യം", "കനത്ത മഴ"),
        "mr": ("घड्याळ दाखवा", "पूर्ण झाले", "दृश्य", "मुसळधार पाऊस"),
        "ms": ("Tunjukkan jam", "Selesai", "Adegan", "Hujan lebat"),
        "nb": ("Vis klokke", "Ferdig", "Scene", "Kraftig regn"),
        "nl": ("Toon klok", "Gereed", "Scène", "Hevige regen"),
        "or": ("ଘଣ୍ଟା ଦେଖାନ୍ତୁ", "ହୋଇଗଲା", "ଦୃଶ୍ୟ", "ପ୍ରବଳ ବର୍ଷା"),
        "pa": ("ਘੜੀ ਦਿਖਾਓ", "ਹੋ ਗਿਆ", "ਦ੍ਰਿਸ਼", "ਭਾਰੀ ਮੀਂਹ"),
        "pl": ("Wyświetlaj zegar", "Gotowe", "Scena", "Intensywny deszcz"),
        "pt": ("Mostrar relógio", "OK", "Cena", "Chuva intensa"),
        "ro": ("Afișează ceasul", "Gata", "Scenă", "Ploaie torențială"),
        "ru": ("Показывать часы", "Готово", "Сцена", "Сильный дождь"),
        "sk": ("Zobrazovať hodiny", "Hotovo", "Scéna", "Silný dážď"),
        "sl": ("Prikaži uro", "Končano", "Prizor", "Močan dež"),
        "sr": ("Прикажи сат", "Готово", "Сцена", "Јака киша"),
        "sv": ("Visa klocka", "Klar", "Scen", "Kraftigt regn"),
        "ta": ("கடிகாரத்தைக் காட்டு", "முடிந்தது", "காட்சி", "கனமழை"),
        "te": ("గడియారం చూపించు", "పూర్తయింది", "దృశ్యం", "భారీ వర్షం"),
        "th": ("แสดงนาฬิกา", "เสร็จสิ้น", "ฉาก", "ฝนตกหนัก"),
        "tr": ("Saati göster", "Bitti", "Sahne", "Şiddetli yağmur"),
        "uk": ("Показувати годинник", "Готово", "Сцена", "Сильний дощ"),
        "ur": ("گھڑی دکھائیں", "ہو گیا", "منظر", "تیز بارش"),
        "vi": ("Hiển thị đồng hồ", "Xong", "Cảnh", "Mưa lớn"),
        "zh-Hans": ("显示时钟", "完成", "场景", "大雨"),
        "zh-Hant": ("顯示時鐘", "完成", "場景", "大雨"),
    ]

    private static var entry: (String, String, String, String) {
        for id in Locale.preferredLanguages {
            let locale = Locale(identifier: id)
            let language = locale.language.languageCode?.identifier ?? id
            if language == "zh" {
                let script = locale.language.script?.identifier
                let region = locale.region?.identifier
                let traditional = script == "Hant" || (script == nil && ["TW", "HK", "MO"].contains(region ?? ""))
                return table[traditional ? "zh-Hant" : "zh-Hans"]!
            }
            if language == "no" || language == "nn" { return table["nb"]! }
            if let e = table[language] { return e }
        }
        return table["en"]!
    }

    /// [language: (Street, River, Skyscrapers, Landing, Airport)] — "Tokyo" stays the same everywhere.
    private static let sceneNames: [String: (String, String, String, String, String)] = [
        "ar": ("الشارع", "النهر", "ناطحات السحاب", "الهبوط", "المطار"),
        "bg": ("Улица", "Река", "Небостъргачи", "Кацане", "Летище"),
        "bn": ("রাস্তা", "নদী", "গগনচুম্বী", "অবতরণ", "বিমানবন্দর"),
        "ca": ("Carrer", "Riu", "Gratacels", "Aterratge", "Aeroport"),
        "cs": ("Ulice", "Řeka", "Mrakodrapy", "Přistání", "Letiště"),
        "da": ("Gade", "Flod", "Skyskrabere", "Landing", "Lufthavn"),
        "de": ("Straße", "Fluss", "Wolkenkratzer", "Landung", "Flughafen"),
        "el": ("Δρόμος", "Ποτάμι", "Ουρανοξύστες", "Προσγείωση", "Αεροδρόμιο"),
        "en": ("Street", "River", "Skyscrapers", "Landing", "Airport"),
        "es": ("Calle", "Río", "Rascacielos", "Aterrizaje", "Aeropuerto"),
        "et": ("Tänav", "Jõgi", "Pilvelõhkujad", "Maandumine", "Lennujaam"),
        "fi": ("Katu", "Joki", "Pilvenpiirtäjät", "Laskeutuminen", "Lentokenttä"),
        "fr": ("Rue", "Rivière", "Gratte-ciel", "Atterrissage", "Aéroport"),
        "gu": ("શેરી", "નદી", "ગગનચુંબી ઇમારતો", "ઉતરાણ", "હવાઈ મથક"),
        "he": ("רחוב", "נהר", "גורדי שחקים", "נחיתה", "שדה תעופה"),
        "hi": ("सड़क", "नदी", "गगनचुंबी इमारतें", "लैंडिंग", "हवाई अड्डा"),
        "hr": ("Ulica", "Rijeka", "Neboderi", "Slijetanje", "Zračna luka"),
        "hu": ("Utca", "Folyó", "Felhőkarcolók", "Leszállás", "Repülőtér"),
        "id": ("Jalan", "Sungai", "Gedung pencakar langit", "Pendaratan", "Bandara"),
        "it": ("Strada", "Fiume", "Grattacieli", "Atterraggio", "Aeroporto"),
        "ja": ("通り", "川", "高層ビル", "着陸", "空港"),
        "kk": ("Көше", "Өзен", "Зәулім ғимараттар", "Қону", "Әуежай"),
        "kn": ("ರಸ್ತೆ", "ನದಿ", "ಗಗನಚುಂಬಿ ಕಟ್ಟಡಗಳು", "ಇಳಿಯುವಿಕೆ", "ವಿಮಾನ ನಿಲ್ದಾಣ"),
        "ko": ("거리", "강", "고층 빌딩", "착륙", "공항"),
        "lt": ("Gatvė", "Upė", "Dangoraižiai", "Nusileidimas", "Oro uostas"),
        "lv": ("Iela", "Upe", "Debesskrāpji", "Nolaišanās", "Lidosta"),
        "ml": ("തെരുവ്", "നദി", "അംബരചുംബികൾ", "ലാൻഡിംഗ്", "വിമാനത്താവളം"),
        "mr": ("रस्ता", "नदी", "गगनचुंबी इमारती", "लँडिंग", "विमानतळ"),
        "ms": ("Jalan", "Sungai", "Pencakar langit", "Pendaratan", "Lapangan terbang"),
        "nb": ("Gate", "Elv", "Skyskrapere", "Landing", "Flyplass"),
        "nl": ("Straat", "Rivier", "Wolkenkrabbers", "Landing", "Luchthaven"),
        "or": ("ରାସ୍ତା", "ନଦୀ", "ଗଗନଚୁମ୍ବୀ ଅଟ୍ଟାଳିକା", "ଅବତରଣ", "ବିମାନବନ୍ଦର"),
        "pa": ("ਗਲੀ", "ਨਦੀ", "ਗਗਨਚੁੰਬੀ ਇਮਾਰਤਾਂ", "ਲੈਂਡਿੰਗ", "ਹਵਾਈ ਅੱਡਾ"),
        "pl": ("Ulica", "Rzeka", "Wieżowce", "Lądowanie", "Lotnisko"),
        "pt": ("Rua", "Rio", "Arranha-céus", "Pouso", "Aeroporto"),
        "ro": ("Stradă", "Râu", "Zgârie-nori", "Aterizare", "Aeroport"),
        "ru": ("Улица", "Река", "Небоскрёбы", "Посадка", "Аэропорт"),
        "sk": ("Ulica", "Rieka", "Mrakodrapy", "Pristátie", "Letisko"),
        "sl": ("Ulica", "Reka", "Nebotičniki", "Pristanek", "Letališče"),
        "sr": ("Улица", "Река", "Небодери", "Слетање", "Аеродром"),
        "sv": ("Gata", "Flod", "Skyskrapor", "Landning", "Flygplats"),
        "ta": ("தெரு", "நதி", "வானளாவிகள்", "தரையிறக்கம்", "விமான நிலையம்"),
        "te": ("వీధి", "నది", "ఆకాశహర్మ్యాలు", "ల్యాండింగ్", "విమానాశ్రయం"),
        "th": ("ถนน", "แม่น้ำ", "ตึกระฟ้า", "การลงจอด", "สนามบิน"),
        "tr": ("Sokak", "Nehir", "Gökdelenler", "İniş", "Havalimanı"),
        "uk": ("Вулиця", "Річка", "Хмарочоси", "Посадка", "Аеропорт"),
        "ur": ("گلی", "دریا", "فلک بوس عمارتیں", "لینڈنگ", "ہوائی اڈہ"),
        "vi": ("Đường phố", "Dòng sông", "Nhà chọc trời", "Hạ cánh", "Sân bay"),
        "zh-Hans": ("街道", "河流", "摩天大楼", "着陆", "机场"),
        "zh-Hant": ("街道", "河流", "摩天大樓", "降落", "機場"),
    ]

    /// The best match for the user's languages (Chinese script by region, Norwegian → Bokmål).
    private static func lookup<T>(_ t: [String: T]) -> T {
        for id in Locale.preferredLanguages {
            let locale = Locale(identifier: id)
            let language = locale.language.languageCode?.identifier ?? id
            if language == "zh" {
                let script = locale.language.script?.identifier
                let region = locale.region?.identifier
                let traditional = script == "Hant" || (script == nil && ["TW", "HK", "MO"].contains(region ?? ""))
                if let e = t[traditional ? "zh-Hant" : "zh-Hans"] { return e }
            }
            if language == "no" || language == "nn", let e = t["nb"] { return e }
            if let e = t[language] { return e }
        }
        return t["en"]!
    }

    static var street: String { lookup(sceneNames).0 }
    static var river: String { lookup(sceneNames).1 }
    static var towers: String { lookup(sceneNames).2 }
    static var landing: String { lookup(sceneNames).3 }
    static var airport: String { lookup(sceneNames).4 }

    static var showClock: String { entry.0 }
    static var done: String { entry.1 }
    static var scene: String { entry.2 }
    static var heavyRain: String { entry.3 }
}

