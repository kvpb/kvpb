# The site's own words — its navigation and the page about him — each written once, in English as the pages write them, with their French, German and Japanese where the language has a word of its own (Karl,
# 2026-12-22: "some kind of library of functions and routines that we can call from the ERB files", "as optimized, as dry, as short as possible"). A word with none ("Zeitgeist") is left as written.
# Each language as its highest authority writes it: the Académie française's dictionary, and for computing the French terms the Journal officiel publishes; Duden and the spelling rules of the Rat für
# deutsche Rechtschreibung (Karl, 2026-12-22: "Double-check tout en fonction des normes des highest authorities de chaque langue."). The journal's own articles are not translated here, only what is said round them (each has a file for each of its languages); the gallery takes its dates, the header's name of the part, the words of its buttons and the name of its page of pictures with no date from here, and what he writes in it stays as he wrote it.
# Japanese has no academy: its norms are the Agency for Cultural Affairs' (文化庁), for the spelling of borrowed words and for the honorifics among others.
module ManualTranslation
  # adding a language: its tag here, its words below
  # LANGUAGES = %w[ en fr de ].freeze
  LANGUAGES = %w[ en fr de ja ].freeze

  MONTHS = {
    fr: %w[ janvier février mars avril mai juin juillet août septembre octobre novembre décembre ],
    de: %w[ Januar Februar März April Mai Juni Juli August September Oktober November Dezember ],
    ja: %w[ 1月 2月 3月 4月 5月 6月 7月 8月 9月 10月 11月 12月 ]
  }.freeze

  # the table as it was before Japanese came (Karl, 2026-12-22, asking for Japanese "just for the fun of it"), kept
  # WORDS = {
  #   # the navigation: French writes these without a capital, German capitalizes its nouns, and the CSS capitalizes them all on screen
  #   "journal" => { de: "Zeitung" },
  #   "gallery" => { fr: "galerie", de: "Galerie" },
  #   "records" => { fr: "disques", de: "Schallplatten" },
  #   "videos" => { fr: "vidéos", de: "Videos" },
  #   "code" => { de: "Code" },
  #   "map" => { fr: "carte", de: "Karte" },
  #   "search" => { fr: "recherche", de: "Suche" },
  #
  #   # the page about him: the heading typed over itself, then the contact form
  #   "Wanna reach out to me?" => { fr: "Vous souhaitez me contacter\u00A0?", de: "Möchten Sie mich kon\u00ADtak\u00ADtie\u00ADren?" },
  #   "I may or may not get back to you." => { fr: "Je vous répondrai… ou\u00A0pas.", de: "Vielleicht melde ich mich, vielleicht auch\u00A0nicht." },
  #   "What’s your name?" => { fr: "Quel est votre nom\u00A0?", de: "Wie heißen Sie?" },
  #   "name" => { fr: "nom", de: "Name" },
  #   "What’s your number?" => { fr: "Quel est votre numéro de téléphone\u00A0?", de: "Wie lautet Ihre Telefon\u00ADnummer?" },
  #   "phone number" => { fr: "numéro de téléphone", de: "Telefonnummer" },
  #   "What’s your email address?" => { fr: "Quel est votre courriel\u00A0?", de: "Wie lautet Ihre E-Mail-Adresse?" },
  #   "email address" => { fr: "courriel", de: "E-Mail-Adresse" },
  #   "What do you wanna tell me?" => { fr: "Qu’avez-vous à me dire\u00A0?", de: "Was möchten Sie mir sagen?" },
  #   "message" => { de: "Nachricht" },
  #   "Send" => { fr: "Envoyer", de: "Senden" },
  #   "Sent" => { fr: "Envoyé", de: "Gesendet" },
  #   "Try again later." => { fr: "Réessayez plus tard.", de: "Versuchen Sie es später noch einmal." },
  #
  #   # its lists' headings (Skill::CATEGORY_LABELS). "frameworks": the Académie's dictionary has no French word for it, so it stays; German's is the same noun (Duden)
  #   "languages" => { fr: "langues", de: "Sprachen" },
  #   "programming languages" => { fr: "langages de programmation", de: "Programmier\u00ADsprachen" },
  #   "frameworks" => { de: "Frameworks" },
  #   "software development software" => { fr: "logiciels de développement", de: "Entwicklungs\u00ADsoftware" },
  #   "operating systems" => { fr: "systèmes d’exploitation", de: "Betriebs\u00ADsysteme" },
  #   "licenses" => { fr: "permis", de: "Führer\u00ADscheine" },
  #   "degrees" => { fr: "diplômes", de: "Abschlüsse" },
  #
  #   # the spoken languages and the driving licences, by their names in the back end: a renamed one shows as written until its name here follows
  #   "US English" => { fr: "anglais US", de: "US Englisch" },
  #   "FR French" => { fr: "français FR", de: "FR Französisch" },
  #   "DE German" => { fr: "allemand DE", de: "DE Deutsch" },
  #   "🇪🇺🇫🇷 A (unrestricted motorcycles)" => { fr: "🇪🇺🇫🇷 A (toutes les motos)", de: "🇪🇺🇫🇷 A (Motorräder ohne Leistungsbeschränkung)" },
  #   "🇪🇺🇫🇷 B (automatic car)" => { fr: "🇪🇺🇫🇷 B78 (boîte automatique)", de: "🇪🇺🇫🇷 B78 (Automatik)" },
  #
  #   # the timeline
  #   "timeline" => { fr: "chronologie", de: "Zeitleiste" },
  #   "from %{from} to\u00A0%{to}" => { fr: "de %{from} à\u00A0%{to}", de: "von %{from} bis\u00A0%{to}" },
  #   "now" => { fr: "aujourd’hui", de: "heute" }
  # }.merge( Date::MONTHNAMES.drop( 1 ).each_with_index.to_h { |month, number| [ month, MONTHS.transform_values { |names| names[ number ] } ] } ).freeze
  WORDS = {
    # the navigation: French writes these without a capital, German capitalizes its nouns, and the CSS capitalizes them all on screen
    # the journal is "journal" in English and stays so, research papers being meant for it too (Karl, 2026-12-22: "Keep 'journal' in English too then. Because I may end up publishing my own research papers in there.",
    # and "If 'ジャーナル' fits the bill better than '新聞', go for it too."): Duden's "Journal" is also a scientific journal, and 大辞泉's ジャーナル any periodical, where 新聞 is a newspaper only
    # "journal" => { de: "Zeitung", ja: "新聞" },
    "journal" => { de: "Journal", ja: "ジャーナル" },
    "gallery" => { fr: "galerie", de: "Galerie", ja: "ギャラリー" },
    # "records" => { fr: "disques", de: "Schallplatten", ja: "レコード" },
    # no discs are sold here: what there is to hear is on Bandcamp and SoundCloud (Karl, 2026-12-22: "This isn't 2002 anymore, brother. I'm not selling discs. Find a better word for 'records'."). The better word is the
    # translations' alone: the English stays "records" (Karl, the same night: "'records' in English was 'records'")
    # "records" => { fr: "musique", de: "Musik", ja: "音楽" },
    # in French, sounds (Karl, 2026-12-22: "In French translate 'records' into 'sons', if the dictionnaire allows that."): the Académie's "son" is the sound itself, and, for film and broadcast, the music, words and noises recorded
    "records" => { fr: "sons", de: "Musik", ja: "音楽" },
    "videos" => { fr: "vidéos", de: "Videos", ja: "動画" },
    # the easter egg of the status codes' pages, in the two lines the game prints it in (ErrorRewrite). The Japanese is Nintendo's own, letter for letter, all in katakana, its last three characters periods and no ellipsis (Karl, 2026-12-25: "Actually translate the easter egg into Japanese from Nintendo's translation")
    "I am\nError." => { ja: "オレノナハ\nエラー ダ..." },
    # the name of the part, and the word above the number of a status code's page (StatusLabel)
    "code" => { de: "Code", ja: "コード" },
    "map" => { fr: "carte", de: "Karte", ja: "地図" },

    # the map's pages. Places are called anything, so what is translated is what each was to Karl, in Karl's own words: "tous mes voyages, toutes mes visites, toutes mes explorations, toutes mes découvertes". 訪問 is a visit to a person, 見学 to a place. No authority gives "zoomer"; a map is enlarged, as a photograph is (Académie), and so says OpenStreetMap's own site in German and Japanese
    "travel" => { fr: "voyage", de: "Reise", ja: "旅行" },
    "visit" => { fr: "visite", de: "Besuch", ja: "見学" },
    "exploration" => { de: "Erkundung", ja: "探検" },
    "discovery" => { fr: "découverte", de: "Entdeckung", ja: "発見" },
    "zoom in" => { fr: "agrandir", de: "vergrößern", ja: "拡大" },
    "zoom out" => { fr: "réduire", de: "verkleinern", ja: "縮小" },
    "close" => { fr: "fermer", de: "schließen", ja: "閉じる" },
    "Move the map with two fingers." => { fr: "Déplacez la carte avec deux doigts.", de: "Verschieben Sie die Karte mit zwei Fingern.", ja: "地図は２本の指で動かしてください。" },
    "© OpenStreetMap contributors" => { fr: "© les contributeurs d’OpenStreetMap", de: "© OpenStreetMap-Mitwirkende", ja: "© OpenStreetMapの貢献者" },

    # the code part's pages: the interface alone, the code being nobody's to translate. "commit" has no French nor German word that an authority gives, nor "branch" and "tag" a German one, so they stay as they are; "contributeur"
    # not being in the Académie's dictionary, they are "collaborateurs" in French
    "source" => { fr: "source", de: "Quelltext", ja: "ソース" },
    "commits" => { ja: "コミット" },
    "commit" => { ja: "コミット" },
    "branches" => { fr: "branches", ja: "ブランチ" },
    "branch" => { fr: "branche", ja: "ブランチ" },
    "tags" => { fr: "étiquettes", ja: "タグ" },
    "tag" => { fr: "étiquette", ja: "タグ" },
    "contributors" => { fr: "collaborateurs", de: "Mitwirkende", ja: "貢献者" },
    "history" => { fr: "historique", de: "Verlauf", ja: "履歴" },
    "text" => { fr: "texte", de: "Text", ja: "文章" },
    "raw" => { fr: "brut", de: "Rohdaten", ja: "原文" },
    "copy" => { fr: "copier", de: "kopieren", ja: "コピーする" },
    "parent" => { fr: "parent", de: "Vorgänger", ja: "親" },
    "fork of %{name}" => { fr: "fork de %{name}", de: "Fork von %{name}", ja: "%{name}のフォーク" },
    "older commits" => { fr: "commits plus anciens", de: "ältere Commits", ja: "以前のコミット" },
    "newer commits" => { fr: "commits plus récents", de: "neuere Commits", ja: "以後のコミット" },
    "older repositories" => { fr: "dépôts plus anciens", de: "ältere Repositorys", ja: "以前のリポジトリー" },
    "newer repositories" => { fr: "dépôts plus récents", de: "neuere Repositorys", ja: "以後のリポジトリー" },
    "%{count} commit" => { ja: "コミット%{count}件" },
    "%{count} commits" => { ja: "コミット%{count}件" },
    "%{count} line" => { fr: "%{count} ligne", de: "%{count} Zeile", ja: "%{count}行" },
    "%{count} lines" => { fr: "%{count} lignes", de: "%{count} Zeilen", ja: "%{count}行" },
    "%{count} file" => { fr: "%{count} fichier", de: "%{count} Datei", ja: "ファイル%{count}件" },
    "%{count} files" => { fr: "%{count} fichiers", de: "%{count} Dateien", ja: "ファイル%{count}件" },
    "%{count} second ago" => { fr: "il y a %{count} seconde", de: "vor %{count} Sekunde", ja: "%{count}秒前" },
    "%{count} seconds ago" => { fr: "il y a %{count} secondes", de: "vor %{count} Sekunden", ja: "%{count}秒前" },
    "%{count} minute ago" => { fr: "il y a %{count} minute", de: "vor %{count} Minute", ja: "%{count}分前" },
    "%{count} minutes ago" => { fr: "il y a %{count} minutes", de: "vor %{count} Minuten", ja: "%{count}分前" },
    "%{count} hour ago" => { fr: "il y a %{count} heure", de: "vor %{count} Stunde", ja: "%{count}時間前" },
    "%{count} hours ago" => { fr: "il y a %{count} heures", de: "vor %{count} Stunden", ja: "%{count}時間前" },
    "%{count} day ago" => { fr: "il y a %{count} jour", de: "vor %{count} Tag", ja: "%{count}日前" },
    "%{count} days ago" => { fr: "il y a %{count} jours", de: "vor %{count} Tagen", ja: "%{count}日前" },
    "%{count} week ago" => { fr: "il y a %{count} semaine", de: "vor %{count} Woche", ja: "%{count}週間前" },
    "%{count} weeks ago" => { fr: "il y a %{count} semaines", de: "vor %{count} Wochen", ja: "%{count}週間前" },
    "%{count} month ago" => { fr: "il y a %{count} mois", de: "vor %{count} Monat", ja: "%{count}か月前" },
    "%{count} months ago" => { fr: "il y a %{count} mois", de: "vor %{count} Monaten", ja: "%{count}か月前" },
    "%{count} year ago" => { fr: "il y a %{count} an", de: "vor %{count} Jahr", ja: "%{count}年前" },
    "%{count} years ago" => { fr: "il y a %{count} ans", de: "vor %{count} Jahren", ja: "%{count}年前" },
    # the Japanese addresses the visitor in whole sentences, at the ordinary desu/masu level of his "vous" and "Sie", with no humble or honorific forms (Karl, 2026-12-22: "I want syntactically, grammatically and orthographically correct formal, normative Japanese from the highest
    # authorities; I don't need to speak like an intern to the CEO.", then "I want whole sentences. I'm not sending SMSes."). Kanji and their readings as in the Agency for Cultural Affairs' table. The former, deferential lines are kept, commented out
    # "search" => { fr: "rechercher", de: "suchen", ja: "探す" },
    "search" => { fr: "rechercher", de: "suchen", ja: "検索する" },

    # the page about him: the heading typed over itself, then the contact form
    # his French: the question inverted, and a person asked how they are called (Karl, 2026-12-22: "That will be souhaitez-vous", "Ça devrait être comment vous appelez-vous?")
    # before a question mark the Imprimerie nationale sets a narrow no-break space (\u202F); and an address is asked for as "courriel", the Académie's word (Karl, 2026-12-22, against "adresse électronique")
    # "Wanna reach out to me?" => { fr: "Souhaitez-vous me contacter\u202F?", de: "Möchten Sie mich kon\u00ADtak\u00ADtie\u00ADren?", ja: "ご連絡をご希望ですか？" },
    # his French again (Karl, 2026-12-22: "'Voulez-vous me contacter ?', pas 'Souhaitez-vous me contacter ?'.")
    # "Wanna reach out to me?" => { fr: "Souhaitez-vous me contacter\u202F?", de: "Möchten Sie mich kon\u00ADtak\u00ADtie\u00ADren?", ja: "私に連絡したいですか？" },
    "Wanna reach out to me?" => { fr: "Voulez-vous me contacter\u202F?", de: "Möchten Sie mich kon\u00ADtak\u00ADtie\u00ADren?", ja: "私に連絡したいですか？" },
    # "I may or may not get back to you." => { fr: "Je vous répondrai… ou\u00A0pas.", de: "Vielleicht melde ich mich, vielleicht auch\u00A0nicht.", ja: "お返事するかもしれませんし、しないかもしれません。" },
    "I may or may not get back to you." => { fr: "Je vous répondrai… ou\u00A0pas.", de: "Vielleicht melde ich mich, vielleicht auch\u00A0nicht.", ja: "返事をするかもしれませんし、しないかもしれません。" },
    # "What’s your name?" => { fr: "Comment vous appelez-vous\u202F?", de: "Wie heißen Sie?", ja: "お名前は何とおっしゃいますか？" },
    "What’s your name?" => { fr: "Comment vous appelez-vous\u202F?", de: "Wie heißen Sie?", ja: "名前は何ですか？" },
    # "name" => { fr: "nom", de: "Name", ja: "お名前" },
    "name" => { fr: "nom", de: "Name", ja: "名前" },
    # "What’s your number?" => { fr: "Quel est votre numéro de téléphone\u202F?", de: "Wie lautet Ihre Telefon\u00ADnummer?", ja: "お電話番号を教えていただけますか？" },
    # Karl, 2026-12-22, with Deutsche Welle's lesson on asking for a telephone number: "Rewrite the two German Fragen accordingly": "Wie ist …?", formally
    # "What’s your number?" => { fr: "Quel est votre numéro de téléphone\u202F?", de: "Wie lautet Ihre Telefon\u00ADnummer?", ja: "電話番号は何番ですか？" },
    "What’s your number?" => { fr: "Quel est votre numéro de téléphone\u202F?", de: "Wie ist Ihre Telefon\u00ADnummer?", ja: "電話番号は何番ですか？" },
    "phone number" => { fr: "numéro de téléphone", de: "Telefonnummer", ja: "電話番号" },
    # "What’s your email address?" => { fr: "Quelle est votre adresse électronique\u202F?", de: "Wie lautet Ihre E-Mail-Adresse?", ja: "メールアドレスを教えていただけますか？" },
    # "What’s your email address?" => { fr: "Quelle est votre adresse électronique\u202F?", de: "Wie lautet Ihre E-Mail-Adresse?", ja: "メールアドレスは何ですか？" },
    # Karl, 2026-12-22, with Deutsche Welle's lesson on asking for a telephone number: "Rewrite the two German Fragen accordingly": "Wie ist …?", formally
    # "What’s your email address?" => { fr: "Quel est votre courriel\u202F?", de: "Wie lautet Ihre E-Mail-Adresse?", ja: "メールアドレスは何ですか？" },
    "What’s your email address?" => { fr: "Quel est votre courriel\u202F?", de: "Wie ist Ihre E-Mail-Adresse?", ja: "メールアドレスは何ですか？" },
    # "email address" => { fr: "adresse électronique", de: "E-Mail-Adresse", ja: "メールアドレス" },
    "email address" => { fr: "courriel", de: "E-Mail-Adresse", ja: "メールアドレス" },
    # "What do you wanna tell me?" => { fr: "Qu’avez-vous à me dire\u202F?", de: "Was möchten Sie mir sagen?", ja: "どのようなご用件でしょうか？" },
    "What do you wanna tell me?" => { fr: "Qu’avez-vous à me dire\u202F?", de: "Was möchten Sie mir sagen?", ja: "私に何を伝えたいですか？" },
    "message" => { de: "Nachricht", ja: "メッセージ" },
    "Send" => { fr: "Envoyer", de: "Senden", ja: "送信" },
    "Sent" => { fr: "Envoyé", de: "Gesendet", ja: "送信済み" },
    # no longer printed: a refused message is answered with the error page (ContactsController)
    # "Try again later." => { fr: "Réessayez plus tard.", de: "Versuchen Sie es später noch einmal.", ja: "しばらくしてから、もう一度お試しください。" },

    # its lists' headings (Skill::CATEGORY_LABELS). "frameworks": the Journal officiel (16 September 2014) gives French "environnement de développement", for this and for an integrated development environment
    # alike; German writes the noun itself (Duden). Japanese "degrees": 学位 is only a university's, and the list holds a baccalauréat, so it is 学歴, schooling, as on the résumé form of the labour ministry
    "languages" => { fr: "langues", de: "Sprachen", ja: "言語" },
    "programming languages" => { fr: "langages de programmation", de: "Programmier\u00ADsprachen", ja: "プログラミング言語" },
    "frameworks" => { fr: "environnements de développement", de: "Frameworks", ja: "フレームワーク" },
    "software development software" => { fr: "logiciels de développement", de: "Entwicklungs\u00ADsoftware", ja: "開発ソフトウェア" },
    "operating systems" => { fr: "systèmes d’exploitation", de: "Betriebs\u00ADsysteme", ja: "オペレーティングシステム" },
    "licenses" => { fr: "permis", de: "Führer\u00ADscheine", ja: "免許" },
    "degrees" => { fr: "diplômes", de: "Abschlüsse", ja: "学歴" },

    # the spoken languages and the driving licences, by their names in the back end: a renamed one shows as written until its name here follows
    # Japanese writes these Latin initials and their digits full width (Karl, 2026-12-22: "use the wide Japanese, UTF-8 characters"), as the Agency's guide does its own initials
    # German hyphenates a compound with an abbreviation ("Ein Bindestrich wird gesetzt in Zusammensetzungen mit Einzelbuchstaben, Abkürzungen oder Ziffern.")
    "US English" => { fr: "anglais US", de: "US-Englisch", ja: "英語ＵＳ" },
    "FR French" => { fr: "français FR", de: "FR-Französisch", ja: "フランス語ＦＲ" },
    "DE German" => { fr: "allemand DE", de: "DE-Deutsch", ja: "ドイツ語ＤＥ" },
    # the two licences worded as the law words them (Karl, 2026-12-22: "Word these exactly like the European Union"): Directive 2006/126/EC, as consolidated on 1 November 2020, names
    # category A's vehicles in article 4 ("motocycles", "Krafträder"; it holds tricycles over 15 kW too, left out of the label) and the restriction by its code 78 in annex I; the Union has no
    # Japanese text, so the Japanese takes Japan's own words: the Road Traffic Act's for a motorcycle, and the condition as the police print it, ＡＴ車に限る. The English stays as he wrote it
    # "🇪🇺🇫🇷 A (unrestricted motorcycles)" => { fr: "🇪🇺🇫🇷 A (toutes les motos)", de: "🇪🇺🇫🇷 A (Motorräder ohne Leistungsbeschränkung)", ja: "🇪🇺🇫🇷 Ａ（すべての二輪車）" },
    # "🇪🇺🇫🇷 B (automatic car)" => { fr: "🇪🇺🇫🇷 B78 (boîte automatique)", de: "🇪🇺🇫🇷 B78 (Automatik)", ja: "🇪🇺🇫🇷 Ｂ７８（ＡＴ限定）" },
    "🇪🇺🇫🇷 A (unrestricted motorcycles)" => { fr: "🇪🇺🇫🇷 A (motocycles)", de: "🇪🇺🇫🇷 A (Krafträder)", ja: "🇪🇺🇫🇷 Ａ（自動二輪車）" },
    # in French the parenthesis keeps the vehicles only, without their "limité aux" (Karl, 2026-12-22)
    # "🇪🇺🇫🇷 B (automatic car)" => { fr: "🇪🇺🇫🇷 B78 (limité aux véhicules à changement de vitesse automatique)", de: "🇪🇺🇫🇷 B78 (nur Fahrzeuge mit Automatikgetriebe)", ja: "🇪🇺🇫🇷 Ｂ７８（ＡＴ車に限る）" },
    "🇪🇺🇫🇷 B (automatic car)" => { fr: "🇪🇺🇫🇷 B78 (véhicules à changement de vitesse automatique)", de: "🇪🇺🇫🇷 B78 (nur Fahrzeuge mit Automatikgetriebe)", ja: "🇪🇺🇫🇷 Ｂ７８（ＡＴ車に限る）" },

    # the timeline, and a month with its year in the order the language writes them: Japanese puts the year first
    "%{month} %{year}" => { ja: "%{year}年%{month}" },
    "timeline" => { fr: "chronologie", de: "Zeitleiste", ja: "年表" },
    "from %{from} to\u00A0%{to}" => { fr: "de %{from} à\u00A0%{to}", de: "von %{from} bis\u00A0%{to}", ja: "%{from}から%{to}まで" },
    "now" => { fr: "aujourd’hui", de: "heute", ja: "現在" },
    # a photograph's day, in the language's own order (Karl, 2026-12-22: "Neither the date format."): 31 juillet 2018, 31. Juli 2018 (Duden), 2018年7月31日; the English stays as it was, July 31, 2018
    "%{month} %{day}, %{year}" => { fr: "%{day} %{month} %{year}", de: "%{day}. %{month} %{year}", ja: "%{year}年%{month}%{day}日" },
    # the span of an album's days, another phrase than the span of months on the timeline: "du 5 mars 2024 au…", "vom 5. März 2024 bis zum…"
    "from %{first} to %{last}" => { fr: "du %{first} au\u00A0%{last}", de: "vom %{first} bis\u00A0zum\u00A0%{last}", ja: "%{first}から%{last}まで" },

    # the gallery's buttons, and the page and the square of the pictures with no date (Karl, 2026-12-25: "also translate the buttons.", "also translate it in the site map."). The next and the previous year are counted from the page's year, not from today's: the Académie's "suivante"
    # and "précédente", never "prochaine", 翌年 and 前年, never 来年; German has the same words for both. The last year is the newest there is, "dernière" in the Académie's sense of "le plus récent" and set before its noun, "l’année dernière" being the one before this one; so 最新の年, not 去年
    # in French the two of them go without their noun, and they alone (Karl, 2026-12-25: "In the previous-year and next-year but not current-year buttons in French just don't print 'année'.")
    # "next year" => { fr: "année suivante", de: "nächstes Jahr", ja: "翌年" },
    "next year" => { fr: "suivante", de: "nächstes Jahr", ja: "翌年" },
    # "previous year" => { fr: "année précédente", de: "vorheriges Jahr", ja: "前年" },
    "previous year" => { fr: "précédente", de: "vorheriges Jahr", ja: "前年" },
    "last year" => { fr: "dernière année", de: "letztes Jahr", ja: "最新の年" },
    "this year" => { fr: "cette année", de: "dieses Jahr", ja: "今年" },
    # in French his own words (Karl, 2026-12-25: "Translate 'sometime' as 'sans date' in French"), which the Académie says of a document; いつか is said of the past as well as of the future
    "sometime" => { fr: "sans date", de: "irgendwann", ja: "いつか" },

    # the journal: what an article may be. The Académie's "critique", "enquête" and "journal de bord", Duden's "Rezension", "Recherche" and "Logbuch", 大辞泉's 批評, 調査 and 日誌
    "opinion" => { fr: "opinion", de: "Meinung", ja: "意見" },
    "analysis" => { fr: "analyse", de: "Analyse", ja: "分析" },
    "review" => { fr: "critique", de: "Rezension", ja: "批評" },
    "research" => { fr: "recherche", de: "Forschung", ja: "研究" },
    "investigation" => { fr: "enquête", de: "Recherche", ja: "調査" },
    "log" => { fr: "journal de bord", de: "Logbuch", ja: "日誌" },
    # what it says round them. "Rectificatif" is the Académie's "texte qui vient réparer une erreur, une omission ou une inexactitude"
    "no title" => { fr: "sans titre", de: "ohne Titel", ja: "無題" },
    "By %{author}" => { fr: "Par %{author}", de: "Von %{author}", ja: "筆者：%{author}" },
    "Published on %{date}" => { fr: "Publié le %{date}", de: "Veröffentlicht am %{date}", ja: "公開日：%{date}" },
    "Updated on %{date}" => { fr: "Mis à jour le %{date}", de: "Aktualisiert am %{date}", ja: "更新日：%{date}" },
    "Correction" => { fr: "Rectificatif", de: "Berichtigung", ja: "訂正" },
    "continued" => { fr: "suite", de: "Fortsetzung", ja: "続き" },
    "older" => { fr: "plus anciens", de: "ältere", ja: "以前の記事" },
    "newer" => { fr: "plus récents", de: "neuere", ja: "以後の記事" },
    "latest" => { fr: "les plus récents", de: "die neuesten", ja: "最新の記事" },
    "Nothing has been published yet." => { fr: "Rien n’a encore été publié.", de: "Es wurde noch nichts veröffentlicht.", ja: "まだ何も掲載されていません。" },
    "volume %{volume}" => { de: "Jahrgang %{volume}", ja: "第%{volume}巻" },
    "number %{number}" => { fr: "numéro %{number}", de: "Nummer %{number}", ja: "第%{number}号" },
    "late edition" => { fr: "dernière édition", de: "Spätausgabe", ja: "夕刊" },
    # its comments
    "comments" => { fr: "commentaires", de: "Kommentare", ja: "コメント" },
    "comment" => { fr: "commentaire", de: "Kommentar", ja: "コメント" },
    "There are no comments yet." => { fr: "Il n’y a pas encore de commentaire.", de: "Es gibt noch keine Kommentare.", ja: "まだコメントはありません。" },
    "Comments are closed." => { fr: "Les commentaires sont fermés.", de: "Die Kommentare sind geschlossen.", ja: "コメントは受け付けていません。" },
    "Comments are read before they are published." => { fr: "Les commentaires sont lus avant d’être publiés.", de: "Kommentare werden vor der Veröffentlichung gelesen.", ja: "コメントは、公開する前に確認します。" },
    "Your comment will be published once it has been read." => { fr: "Votre commentaire sera publié une fois lu.", de: "Ihr Kommentar wird veröffentlicht, sobald er gelesen wurde.", ja: "コメントは、確認した後に公開します。" },
    # the bubbles of the second switches, in Karl's own words (2026-12-23: "En français, daltonien, espace, point d'interrogation.")
    "dyslexic?" => { fr: "dyslexique\u202F?", de: "legasthenisch?", ja: "ディスレクシアですか？" },
    "colorblind?" => { fr: "daltonien\u202F?", de: "farbenblind?", ja: "色覚異常がありますか？" },

    # the places of the timeline, as written in the back end (Karl, 2026-12-22: "Oh, I just noticed the countries haven't been translated."): Duden's Frankreich, and the country's name as the Japanese Foreign Ministry writes it. A place with no entry here is shown as written
    # "France" => { de: "Frankreich", ja: "フランス" },
    # the same word in French, and said so: language_of marks a place only in the languages its line holds
    "France" => { fr: "France", de: "Frankreich", ja: "フランス" },
    # "Internet" => { ja: "インターネット" }
    "Internet" => { fr: "Internet", de: "Internet", ja: "インターネット" },

    # the milestones he names, and no other (Karl, 2026-12-24: "I gotta translate properly these milestones.", "Everything must be translated according to the standards of the highest authorities.", "everything that I mention only"): the rest of the timeline is shown as he wrote it.
    # A title he wrote in French has its English here too, and its own French, so that the page marks it as French for a French guest. A German word wider than a phone's column carries the place it is divided at there.
    # "serveur et plongeur" is his French (Karl, 2026-08-19); a kitchen porter, Oxford's KP, is "plongeur" and "Küchenhilfe" in the European Union's list of occupations (ESCO); 大辞泉's 皿洗い is the work and whoever does it
    "waiter and KP" => { fr: "serveur et plongeur", de: "Kellner und Küchenhilfe", ja: "ウエーターと皿洗い" },
    # one title for two different trades, so the words are those of any trade: Oxford's "multi-skilled", "team member" for "équipier" at the Office québécois de la langue française; Duden's "vielseitig", which it says of a secretary who has several skills, and "Teammitglied"; 大辞泉's 多能 and 従業員
    # "équipier polyvalent" => { en: "multi-skilled team member", fr: "équipier polyvalent", de: "vielseitiges Teammitglied", ja: "多能な従業員" },
    # in English, his own words (Karl, 2026-12-24: "Translate 'équipier polyvalent' as 'jack of all trades' also by the way."), written as Oxford writes them
    "équipier polyvalent" => { en: "jack of all trades", fr: "équipier polyvalent", de: "vielseitiges Teammitglied", ja: "多能な従業員" },
    # an intern is Oxford's student getting practical experience and Duden's Praktikant; 心理実習 is the name Japan's law on psychologists gives such a placement, and 実習生 its ministries' word for who does one
    "stagiaire-psychologue" => { en: "psychology intern", fr: "stagiaire-psychologue", de: "Psychologie\u00ADpraktikant", ja: "心理実習生" },
    # only "stagiaire" is translated, unless the language has a formal word for the rest (Karl, 2026-12-24). German has "Webentwickler": the dictionary of the Berlin-Brandenburg Academy, the federal employment agency's list of occupations, and the Union's own (2009/824/EC, 2513); an occupation held as an intern is "im Praktikum" in federal law ("Arzt im Praktikum", Ärzte-ZV).
    # French has "développeur web", an anglicism, so it keeps the original: "Autant garder la VO." (Karl, 2026-12-24)
    # Japanese, written here without Latin letters, says it with ウェブサイト開発, as the government's Information-technology Promotion Agency does
    "web developer stagiaire" => { en: "web developer intern", fr: "web developer stagiaire", de: "Web\u00ADentwickler im Praktikum", ja: "ウェブサイト開発の実習生" },
    # in German alone, where the word is Duden's (Karl, 2026-12-24); everywhere else as he wrote it
    "web designer" => { de: "Webdesigner" },
    # Duden recommends "Neunzigerjahre", in one word; the Cabinet's instruction on kanji in official documents has 恐らく written in kanji
    "birth" => { fr: "naissance", de: "Geburt", ja: "誕生" },
    "nineties" => { fr: "années quatre-vingt-dix", de: "Neunziger\u00ADjahre", ja: "90年代" },
    "probable former life" => { fr: "probable vie antérieure", de: "wahrschein\u00ADliches früheres Leben", ja: "恐らく前世" },
    "probable former world" => { fr: "probable monde antérieur", de: "wahrscheinliche frühere Welt", ja: "恐らく前の世界" },
    "countless cycles of entropy ago" => { fr: "il y a d’innombrables cycles d’entropie", de: "vor unzähligen Entropie\u00ADzyklen", ja: "数え切れないほどのエントロピーの循環を遡る昔" }
  }.merge( Date::MONTHNAMES.drop( 1 ).each_with_index.to_h { |month, number| [ month, MONTHS.transform_values { |names| names[ number ] } ] } ).freeze

  # The header's title of a part — "Karl’s gallery" — is not a phrase manually_translate can write: the word mark is part of it, standing among its words, a mark or a word of its own is set apart from the name, and the name has a short form for want of room. So the header has its own routine and its own words (Karl, 2026-12-22: "code another such routine specifically for the header"): each part's name in each language, then its short form, the first of each of its spoken syllables, then, in French, its article
  HEADERS = {
    "journal" => { de: [ "Journal", "JN" ], fr: [ "journal", "JN", "le" ] },
    "gallery" => { de: [ "Galerie", "GLR" ], fr: [ "galerie", "GLR", "la" ] },
    "music" => { de: [ "Musik", "MS" ], fr: [ "sons", "S", "les" ] },
    "films" => { de: [ "Videos", "VDO" ], fr: [ "vidéos", "VDO", "les" ] },
    "code" => { de: [ "Code", "C" ], fr: [ "code", "C", "le" ] },
    "map" => { de: [ "Karte", "KT" ], fr: [ "carte", "C", "la" ] }
  }.freeze
  # and how each language sets them round the word mark: German writes the possessive s after it, without an apostrophe (Duden); French takes the poetic inversion of literary prose, "de Karl la galerie" (Karl, 2026-12-22), "de" before the word mark and the article where the s stands
  HEADER_FORMS = { de: { possessive: "s" }, fr: { preposition: "de" } }.freeze

  module_function

  # the words in this guest's language, or as written
  def manually_translate( words )
    WORDS.dig( words, Current.language.to_s.to_sym ) || words
  end

  # the capital ẞ written into the text itself, kept: capitalizing is the stylesheet's business, the word staying spelled as German spells it (capitalizable_eszett in ApplicationHelper; Karl, 2026-12-22:
  # "The upper-case Eszett is a result of the capitalization of the lower-case one by the CSS, unless the word starts with it, which I doubt.")
  # def keep_eszett( words )
  #   words.tr( "ß", "ẞ" )
  # end

  # the language the words are in, for lang="…": none for English, which the pages are written in
  def translation_language
    Current.language.presence unless Current.language == "en"
  end

  # the same, for words the table may not hold: none for those, since they are shown as written
  def language_of( words )
    # translation_language if WORDS.key?( words )
    # a line may be translated in some languages only, and is shown as written in the others
    translation_language if WORDS.dig( words, Current.language.to_s.to_sym )
  end

  # a day as the guest's language writes it, the first of a month being 1er in French, as the Académie française writes it
  def manually_translate_date( date )
    day = ( Current.language == "fr" && date.day == 1 ) ? "1er" : date.day
    manually_translate( "%{month} %{day}, %{year}" ) % { month: manually_translate( date.strftime( "%B" ) ), day: day, year: date.year }
  end

  # a part's header title in the guest's language, from the section as current_section_suffix gives it; it comes back untouched where HEADERS has no words: English, which the header is written in; Japanese, which has its own line under every header; the inbox and the back end
  def manually_translate_header( section )
    language = Current.language.to_s.to_sym
    name, short, article = HEADERS.dig( section[ :label ], language )
    return section unless name

    # the article stands in the place of the possessive mark
    section.merge( label: name, abbreviation: short, language: Current.language, **HEADER_FORMS.fetch( language ), **( article ? { possessive: article } : {} ) )
  end

  # The guest's language: the first of the browser's own that the site has words in, by its primary subtag ("de-AT" is German), English otherwise; never the country's, which a VPN moves
  def language_preferred( accept_language )
    wished = accept_language.to_s.split( "," ).each_with_index.filter_map do |entry, position|
      range, *parameters = entry.split( ";" ).map( &:strip )
      weight = parameters.filter_map { |parameter| parameter[ /\Aq\s*=\s*([01](?:\.\d{0,3})?)\z/i, 1 ] }.first
      weight = weight ? weight.to_f : 1.0
      next if range.blank? || weight.zero?

      [ -weight, position, range.split( "-" ).first.to_s.downcase ]
    end
    wished.sort.map( &:last ).find { |tag| LANGUAGES.include?( tag ) } || "en"
  end
end

#	manual_translation.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
