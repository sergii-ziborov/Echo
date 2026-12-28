import SwiftUI

/// Offline copies of the 2.0 release documents. Keep the in-app edition
/// available before the owner publishes the updated support website.
struct WinterPolicy: View {
    let back: () -> Void
    let book: FlightBook
    let privacy: Bool

    private var title: String {
        privacy ? book.text("Privacy policy", "Конфиденциальность") : book.text("Terms of use", "Условия использования")
    }

    private var paragraphs: [String] {
        let source = privacy ? book.text(Self.privacyEN, Self.privacyRU) : book.text(Self.termsEN, Self.termsRU)
        return source.components(separatedBy: "\n\n")
    }

    var body: some View {
        StoryPage(title, backLabel: book.text("Settings", "Настройки"), back: back) {
            StoryPanel(paper: true, frost: false) {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, paragraph in
                        if paragraph.hasPrefix("## ") {
                            Text(String(paragraph.dropFirst(3)))
                                .font(.system(.title2, design: .serif, weight: .bold))
                                .foregroundStyle(Color.holly).accessibilityAddTraits(.isHeader)
                        } else if let markup = try? AttributedString(markdown: paragraph) {
                            Text(markup).font(.body).lineSpacing(4)
                        } else {
                            Text(paragraph)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled).tint(.spruce)
            }.frame(maxWidth: 680)
        }
    }

    private static let privacyEN = """
    28 December 2026 · Version 2.0 · Sergii Ziborov

    ## Playing the game

    You can play without a game account. City progress, records and preferences are stored locally. On update, the app keeps a local backup of compatible earlier ECHO progress and preferences. Version 2.0 has no in-app advertising, purchase prompts or ad tracking. Removing the app may delete local saves. The clock uses your device’s calendar and time zone. It does not need your location.

    The game records the sleigh’s positions in memory to replay the flight and rewind collisions. A short outline of your best clean route can be saved on the device with the postcard. Resetting the journey clears the new journey records while retaining preferences and earlier ECHO history. With a paired Apple Watch, Apple’s WatchConnectivity carries controls, game state and results between your devices. The developer does not receive your flight path or operate a server to store your saves.

    ## Apple services

    If you choose to open Game Center, Apple handles authentication and may show your profile and historical results according to your settings. The app can store a Game Center player identifier and pending best scores locally to keep accounts separate. The 2.0 build has new leaderboard submissions disabled. You can manage Game Center in device settings. Apple handles App Store ratings and reviews. See [Apple’s privacy policy](https://www.apple.com/legal/privacy/).

    ## Contact and website

    If you email [sergii.ziborov@gmail.com](mailto:sergii.ziborov@gmail.com), the developer receives your address and the information you choose to send. These details are used for support. Please leave out payment information and passwords. You can use the same address to ask about your information or request deletion of a support message.

    The website has no advertising scripts or analytics of its own. Its hosting provider may process technical information such as your IP address and browser type to serve and protect the site.

    ## Earlier versions

    This policy covers Santa’s Time Loop 2.0. Some older versions of ECHO used advertising, purchase verification and privacy controls.
    """

    private static let privacyRU = """
    28 декабря 2026 года · Версия 2.0 · Sergii Ziborov

    ## Во время игры

    Играть можно без учётной записи в игре. Прогресс по городам, рекорды и настройки хранятся локально. При обновлении приложение сохраняет на устройстве резервную копию совместимых данных о прогрессе и настройках ECHO. В версии 2.0 нет рекламы, предложений о покупке и рекламного отслеживания. При удалении приложения локальные данные могут исчезнуть. Часы используют календарь и часовой пояс устройства. Геолокация им не нужна.

    Во время полёта игра держит в памяти положения саней, чтобы повторять маршрут и отматывать время после столкновения. Вместе с открыткой на устройстве может сохраняться краткая схема лучшего маршрута без отмотки. При сбросе путешествия удаляются его записи, а настройки и история ECHO остаются. Если вы используете Apple Watch, служба Apple WatchConnectivity передаёт команды, состояние игры и результаты между сопряжёнными устройствами. Разработчик не получает маршруты полётов и не хранит ваши сохранения на сервере.

    ## Сервисы Apple

    Если вы открываете Game Center, Apple отвечает за вход и может показывать ваш профиль и прежние результаты в соответствии с настройками. Для разделения записей приложение может сохранять на устройстве идентификатор игрока Game Center и лучшие результаты, ожидающие отправки. Отправка результатов в новые таблицы в этой сборке 2.0 отключена. Параметры Game Center доступны в настройках устройства. Оценки и отзывы в App Store обрабатывает Apple. Подробнее в [политике конфиденциальности Apple](https://www.apple.com/legal/privacy/).

    ## Связь и сайт

    Если вы пишете на [sergii.ziborov@gmail.com](mailto:sergii.ziborov@gmail.com), разработчик получает ваш адрес и сведения, которые вы решили отправить. Они нужны для помощи с игрой. Не присылайте платёжные данные и пароли. По этому же адресу можно задать вопрос о своих данных или попросить удалить письмо в поддержку.

    На сайте нет собственной аналитики и рекламных скриптов. Хостинг может обрабатывать технические сведения, например IP-адрес и тип браузера, для работы и защиты сайта.

    ## Прежние версии

    Эта политика относится к Santa’s Time Loop 2.0. В некоторых прежних версиях ECHO были реклама, проверка покупок и настройки конфиденциальности.
    """

    private static let termsEN = """
    28 December 2026 · Version 2.0 · Sergii Ziborov

    ## Using the app

    Your use of an App Store copy is governed by [Apple’s standard licensed application end user agreement](https://www.apple.com/legal/internet-services/itunes/dev/stdeula/) where applicable. TestFlight builds are subject to Apple’s beta terms. The App Store shows the applicable download terms for your storefront.

    Santa’s Time Loop is an update to ECHO. All players can play without ads or in-app purchases in version 2.0. No purchase restoration is required to access these flights. Previous purchases remain associated with the original Apple Account under Apple’s terms.

    ## Game progress

    This update starts a new campaign. Earlier maps cannot be played in 2.0. A summary of compatible earlier results is available on the device in Settings → ECHO history. Progress is stored locally and may be lost when you remove the app or change devices. Game Center rankings are optional and carry no cash value or prize.

    ## Creative work

    The cities and flights are fictional interpretations. Landmarks do not imply endorsement by a city, operator or institution. Rights to use the app do not confer rights to redistribute its source, artwork or audio. Statutory rights remain unaffected.

    ## Contact

    Questions about access, support or licensing can be sent to [sergii.ziborov@gmail.com](mailto:sergii.ziborov@gmail.com).
    """

    private static let termsRU = """
    28 декабря 2026 года · Версия 2.0 · Sergii Ziborov

    ## Использование приложения

    К копии из App Store в применимых случаях относится [стандартное лицензионное соглашение Apple](https://www.apple.com/legal/internet-services/itunes/dev/stdeula/). Для сборок TestFlight действуют условия бета-тестирования Apple. Условия загрузки для вашего региона указаны в App Store.

    Santa’s Time Loop выходит как обновление ECHO. В версии 2.0 все играют без рекламы и покупок. Для доступа к полётам восстанавливать покупку не требуется. Прежние покупки сохраняются за исходной учётной записью Apple на условиях Apple.

    ## Прогресс

    В этом обновлении начинается новая кампания. Прежние карты больше недоступны для игры. Сводка совместимых прежних результатов доступна на устройстве в настройках в разделе «История ECHO». Прогресс хранится локально и может быть утрачен при удалении приложения или смене устройства. Участие в рейтингах Game Center добровольное. За место в таблице не предусмотрены денежные награды или призы.

    ## Авторские права

    Города и полёты изображены в сказочной форме. Присутствие достопримечательностей не означает одобрения игры городами, организациями или владельцами объектов. Право пользоваться приложением не даёт права распространять исходный код, графику или звук. Ваши законные права сохраняются.

    ## Контакт

    Если у вас есть вопросы о доступе, поддержке или лицензиях, напишите на [sergii.ziborov@gmail.com](mailto:sergii.ziborov@gmail.com).
    """

}
