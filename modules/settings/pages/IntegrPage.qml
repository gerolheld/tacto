import QtQuick
import qs.core
import qs.ui
import qs.services
import ".."

Column {
    id: root
    width: parent ? parent.width : 600; spacing: Theme.l
    AutoPage { page: "integr"; base: 0; skip: ["Discord"] }
    Group {
        title: L.t("Вход в Spotify, по желанию"); order: 1; pad: Theme.m
        note: L.t("Нужны Premium и своё приложение на developer.spotify.com. Адрес возврата в нём: http://127.0.0.1:8000/callback. Ключ хранится в системном хранилище паролей.")
        Txt { width: parent.width; wrapMode: Text.Wrap; text: Spotify.linked ? L.t("Вход выполнен: работают «нравится», очередь, плейлисты, устройства и поиск из лаунчера") : L.t("Добавит «нравится», очередь, плейлисты, выбор устройства и поиск из лаунчера. Без входа работает всё остальное."); dim: true; bottomPadding: Theme.m }
        Row {
            width: parent.width; spacing: Theme.s; enabled: Spotify.on
            Field { width: parent.width - go.width - Theme.s; hint: L.t("Client ID, 32 знака"); icon: "link"; text: Settings.v.spotify_clientId; onEdited: t => Settings.set("spotify.clientId", t.trim()) }
            Btn { id: go; size: 40; text: Spotify.linked ? L.t("Выйти") : Spotify.busy ? L.t("Жду…") : L.t("Войти"); look: Spotify.linked ? "plain" : "solid"; enabled: Spotify.linked || Spotify.idOk && !Spotify.busy; onClicked: Spotify.linked ? Spotify.logout() : Spotify.login() }
        }
        Txt { visible: text !== ""; topPadding: Theme.s; width: parent.width; wrapMode: Text.Wrap; text: Spotify.said || (Spotify.clientId !== "" && !Spotify.idOk ? L.t("Это не похоже на Client ID: нужны 32 знака, цифры и буквы a–f") : ""); font.pixelSize: Theme.tS; dim: true }
    }
    AutoPage { page: "integr"; base: 2; skip: ["Spotify"] }
    Group {
        title: L.t("Как работает Discord"); order: 3; pad: Theme.m
        Txt { width: parent.width; wrapMode: Text.Wrap; dim: true; text: L.t("Сейчас: ") + Discord.state + L.t(".\n\nРазговор виден по звуковым потокам, сообщения по обычным уведомлениям. Кнопка микрофона глушит звук, который пишет Discord: собеседники тебя не слышат, но значок внутри Discord не меняется.\n\nОболочка не входит в аккаунт, не читает и не отправляет сообщения.") }
    }
}
