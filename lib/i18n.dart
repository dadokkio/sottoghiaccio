/// Lingue dell'app. Le scritte stanno accanto al codice che le usa:
/// tr('italiano', 'english').
enum Lang { it, en }

Lang lang = Lang.it;

String tr(String it, String en) => lang == Lang.en ? en : it;
