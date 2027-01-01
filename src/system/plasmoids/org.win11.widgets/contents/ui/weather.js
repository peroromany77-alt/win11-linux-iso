.pragma library
// WMO weather codes -> words and icon
function info(code, day) {
    const night = day ? "" : "-night"
    const t = [
        [[0], "صحو", "Clear", "weather-clear" + night],
        [[1], "صحو غالباً", "Mostly clear", "weather-few-clouds" + night],
        [[2], "غائم جزئياً", "Partly cloudy", "weather-clouds" + night],
        [[3], "غائم غالباً", "Cloudy", "weather-many-clouds"],
        [[45, 48], "ضباب", "Fog", "weather-fog"],
        [[51, 53, 55, 56, 57], "رذاذ", "Drizzle", "weather-showers-scattered"],
        [[61, 63, 66, 80, 81], "أمطار", "Rain", "weather-showers"],
        [[65, 67, 82], "أمطار غزيرة", "Heavy rain", "weather-showers"],
        [[71, 73, 75, 77, 85, 86], "ثلوج", "Snow", "weather-snow"],
        [[95, 96, 99], "عواصف رعدية", "Thunderstorm", "weather-storm"]
    ]
    for (const row of t)
        if (row[0].indexOf(code) >= 0)
            return { ar: row[1], en: row[2], icon: row[3] }
    return { ar: "", en: "", icon: "weather-none-available" }
}
function get(url, done) {
    const x = new XMLHttpRequest()
    x.onreadystatechange = function () {
        if (x.readyState !== XMLHttpRequest.DONE)
            return
        let data = null
        if (x.status === 200) {
            try { data = JSON.parse(x.responseText) } catch (e) {}
        }
        done(data)
    }
    x.open("GET", url)
    x.send()
}
