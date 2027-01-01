import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_city: city.text
    property string cfg_resolvedName
    property double cfg_latitude
    property double cfg_longitude
    property string cfg_units
    property string cfg_language
    property alias cfg_weatherOnTaskbar: onBar.checked
    property alias cfg_showCalendar: cal.checked
    property alias cfg_showSystem: sys.checked
    property string cfg_apiBase
    property string cfg_geoBase

    Kirigami.FormLayout {
        QQC2.TextField {
            id: city
            Kirigami.FormData.label: "City / المدينة:"
            placeholderText: "Cairo, Alexandria, القاهرة ..."
            // a new city is looked up again
            onTextEdited: { cfg_latitude = 0; cfg_longitude = 0; cfg_resolvedName = "" }
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: "Temperature / الحرارة:"
            model: ["°C", "°F"]
            currentIndex: cfg_units === "fahrenheit" ? 1 : 0
            onActivated: cfg_units = currentIndex === 1 ? "fahrenheit" : "celsius"
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: "Language / اللغة:"
            model: ["العربية", "English"]
            currentIndex: cfg_language === "en" ? 1 : 0
            onActivated: cfg_language = currentIndex === 1 ? "en" : "ar"
        }
        QQC2.CheckBox { id: onBar; Kirigami.FormData.label: "Taskbar:"; text: "Show weather on the taskbar / إظهار الطقس" }
        QQC2.CheckBox { id: cal; Kirigami.FormData.label: "Board:"; text: "Calendar / التقويم" }
        QQC2.CheckBox { id: sys; text: "System usage / استخدام الجهاز" }
        QQC2.Label {
            text: "Weather data: open-meteo.com. Only the city name and its position are sent."
            wrapMode: Text.WordWrap
            opacity: 0.7
        }
    }
}
