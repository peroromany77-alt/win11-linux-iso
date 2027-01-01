import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_showEmoji: emoji.checked
    property alias cfg_showKeyboard: keyboard.checked
    property alias cfg_showLanguage: language.checked

    Kirigami.FormLayout {
        QQC2.CheckBox { id: emoji; text: "Emoji button / زر الإيموجي" }
        QQC2.CheckBox { id: keyboard; text: "Touch keyboard button / لوحة المفاتيح" }
        QQC2.CheckBox { id: language; text: "Language / اللغة" }
    }
}
