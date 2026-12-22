import Foundation

/// A well-known payment that fills in the add form. The user still types the price and date.
struct CommonPayment: Identifiable {
    let name: String
    let type: PaymentType
    let category: PaymentCategory
    /// The company's page for cancelling. Nil when it depends on who the user pays, such as a landlord.
    let cancelURL: URL?

    var id: String { name }

    init(_ name: String, _ type: PaymentType, _ category: PaymentCategory, cancel: String? = nil) {
        self.name = name
        self.type = type
        self.category = category
        self.cancelURL = cancel.flatMap { CancelLink.parse($0) }
    }

    /// The payments whose name contains the search text, or all of them when it is empty.
    static func matching(_ searchText: String) -> [CommonPayment] {
        let text = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? all : all.filter { $0.name.localizedStandardContains(text) }
    }

    /// In alphabetical order within each category.
    static let all: [CommonPayment] = [
        CommonPayment("Council tax", .directDebit, .housing),
        CommonPayment("Mortgage", .directDebit, .housing),
        CommonPayment("Rent", .standingOrder, .housing),

        CommonPayment("Electricity", .directDebit, .utilities),
        CommonPayment("Gas", .directDebit, .utilities),
        CommonPayment("Water", .directDebit, .utilities),

        CommonPayment("BT", .directDebit, .phoneAndInternet, cancel: "www.bt.com/broadband/stay-with-us"),
        CommonPayment(
            "EE", .directDebit, .phoneAndInternet,
            cancel: "ee.co.uk/help/profile/leaving-ee/leaving-ee-what-you-need-to-know"
        ),
        CommonPayment(
            "giffgaff", .subscription, .phoneAndInternet,
            cancel: "help.giffgaff.com/en/articles/243836-how-to-cancel-your-giffgaff-mobile-account"
        ),
        CommonPayment(
            "O2", .directDebit, .phoneAndInternet,
            cancel: "www.o2.co.uk/help/account/joining-and-leaving-o2/leaving-o2"
        ),
        CommonPayment(
            "Sky Broadband", .directDebit, .phoneAndInternet,
            cancel: "www.sky.com/help/articles/cancel-sky-broadband"
        ),
        CommonPayment(
            "Three", .directDebit, .phoneAndInternet,
            cancel: "www.three.co.uk/support/switching/leave-three/more-information-about-leaving-three.html"
        ),
        CommonPayment("Virgin Media", .directDebit, .phoneAndInternet, cancel: "www.virginmedia.com/help/leaving/"),
        CommonPayment("Vodafone", .directDebit, .phoneAndInternet),

        CommonPayment("Car insurance", .directDebit, .insurance),
        CommonPayment("Home insurance", .directDebit, .insurance),
        CommonPayment("Life insurance", .directDebit, .insurance),
        CommonPayment("Pet insurance", .directDebit, .insurance),
        CommonPayment("Phone insurance", .directDebit, .insurance),

        CommonPayment("Breakdown cover", .directDebit, .transport),
        CommonPayment("Car finance", .directDebit, .transport),
        CommonPayment("Car tax", .directDebit, .transport),

        CommonPayment(
            "Amazon Prime", .subscription, .entertainment,
            cancel: "www.amazon.co.uk/gp/help/customer/display.html?nodeId=GTJQ7QZY7QL2HK4Y"
        ),
        CommonPayment("Apple Music", .subscription, .entertainment, cancel: appleSubscriptions),
        CommonPayment("Apple TV", .subscription, .entertainment, cancel: appleSubscriptions),
        CommonPayment("Disney+", .subscription, .entertainment, cancel: "www.disneyplus.com/account"),
        CommonPayment("Netflix", .subscription, .entertainment, cancel: "www.netflix.com/cancelplan"),
        CommonPayment("NOW", .subscription, .entertainment, cancel: "help.nowtv.com/article/how-do-i-cancel-now"),
        CommonPayment(
            "PlayStation Plus", .subscription, .entertainment,
            cancel: "www.playstation.com/en-gb/support/store/cancel-ps-store-subscription/"
        ),
        CommonPayment("Sky TV", .directDebit, .entertainment, cancel: "www.sky.com/help/articles/cancel-sky-tv"),
        CommonPayment(
            "Spotify", .subscription, .entertainment, cancel: "support.spotify.com/uk/article/cancel-premium/"
        ),
        CommonPayment("TV Licence", .directDebit, .entertainment, cancel: "www.tvlicensing.co.uk/cancel"),
        CommonPayment("Xbox Game Pass", .subscription, .entertainment, cancel: microsoftSubscriptions),
        CommonPayment(
            "YouTube Premium", .subscription, .entertainment, cancel: "support.google.com/youtube/answer/6308278"
        ),

        CommonPayment("Dentist plan", .directDebit, .health),
        CommonPayment("Gym membership", .directDebit, .health),
        CommonPayment(
            "PureGym", .directDebit, .health,
            cancel: "www.puregym.com/help-centre/freezing-or-ending/how-do-i-cancel-my-monthly-membership/"
        ),
        CommonPayment("Strava", .subscription, .health, cancel: "www.strava.com/account"),
        CommonPayment(
            "The Gym Group", .directDebit, .health,
            cancel: "support.thegymgroup.com/support/solutions/articles/44002527835"
        ),

        CommonPayment("Credit card", .directDebit, .finance),
        CommonPayment("Loan", .directDebit, .finance),
        CommonPayment("Savings", .standingOrder, .finance),

        CommonPayment("Charity donation", .directDebit, .giving),

        CommonPayment("Adobe Creative Cloud", .subscription, .other, cancel: "account.adobe.com/plans"),
        CommonPayment("ChatGPT", .subscription, .other, cancel: "help.openai.com/en/articles/7232927"),
        CommonPayment("Childcare", .standingOrder, .other),
        CommonPayment("Claude", .subscription, .other, cancel: "support.claude.com/en/articles/8325617"),
        CommonPayment(
            "Dropbox", .subscription, .other, cancel: "help.dropbox.com/plans/downgrade-dropbox-individual-plans"
        ),
        CommonPayment("Google One", .subscription, .other, cancel: "one.google.com/settings"),
        CommonPayment("iCloud+", .subscription, .other, cancel: appleSubscriptions),
        CommonPayment("Microsoft 365", .subscription, .other, cancel: microsoftSubscriptions),
    ]

    private static let appleSubscriptions = "apps.apple.com/account/subscriptions"
    private static let microsoftSubscriptions =
        "support.microsoft.com/en-us/accounts-billing/subscriptions/cancel-your-microsoft-subscription"
}
