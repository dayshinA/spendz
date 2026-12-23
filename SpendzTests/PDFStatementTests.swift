import Foundation
import Testing
import UIKit
@testable import Spendz

/// Draws made-up statements as real PDF files, in the kinds of layout banks print, then reads them back.
@MainActor
struct PDFStatementTests {
    private let calendar = Calendar.london

    /// The payments behind every layout: day of the month, how it was paid, who was paid, and how much.
    private let payments: [(day: Int, type: String, name: String, amount: String)] = [
        (1, "Standing order", "J LANDLORD RENT", "1,250.00"),
        (3, "Direct debit", "THAMES WATER 99123456", "31.50"),
        (3, "Card payment", "CAFE", "4.20"),
        (5, "Card payment", "NETFLIX.COM", "9.99"),
        (14, "Direct debit", "ACME INSURANCE", "28.00"),
    ]
    private let months = ["Jan", "Feb", "Mar"]

    @Test func findsTheSamePaymentsAsTheCSV() throws {
        var csv = ["Date,Type,Description,Paid out,Paid in,Balance"]
        let pdfs = months.indices.map { month in
            page { page in
                page.write("Your statement: 1 \(months[month]) 2026 to 28 \(months[month]) 2026", x: 40)
                page.write("Account number 12345678  Sort code 11-22-33", x: 40)
                page.row("Date", "Description", out: "Paid out", in: "Paid in", balance: "Balance")
                page.row("01 \(months[month])", "Balance brought forward", balance: "2,000.00")
                for payment in payments {
                    let day = String(format: "%02d", payment.day)
                    page.row("\(day) \(months[month])", "\(payment.type) \(payment.name)", out: payment.amount, balance: "1,000.00")
                    csv.append("\(day)/0\(month + 1)/2026,\(payment.type),\(payment.name),\"\(payment.amount)\",,")
                }
                page.row("28 \(months[month])", "WAGES", in: "1,500.00", balance: "2,500.00")
                csv.append("28/0\(month + 1)/2026,Credit,WAGES,,1500.00,")
                page.write("Total paid out  1,323.69", x: 40)
            }
        }
        let fromPDF = try found(in: pdfs)
        #expect(fromPDF == (try found(in: [Data(csv.joined(separator: "\n").utf8)])))
        #expect(fromPDF == [
            "Acme Insurance 28 monthly directDebit 2026-03-14",
            "J Landlord Rent 1250 monthly standingOrder 2026-03-01",
            "Netflix 9.99 monthly subscription 2026-03-05",
            "Thames Water 31.5 monthly directDebit 2026-03-03",
        ])
    }

    @Test func readsAmountsOnTheLastLineAndDatesPrintedOnce() throws {
        let statement = try read([page { page in
            page.write("1 February to 28 February 2026", x: 40)
            page.row("Date", "Payment type and details", out: "Paid out", in: "Paid in", balance: "Balance")
            page.row("03 Feb 26", "DD   ACME WATER")
            page.row("", "LEEDS", out: "31.50")
            page.row("", "VIS   NETFLIX.COM")
            page.row("", "AMSTERDAM", out: "9.99", balance: "958.51")
            page.row("05 Feb 26", "CR   WAGES")
            page.row("", "ACME LTD", in: "1,500.00", balance: "2,458.51")
        }])
        #expect(lines(statement) == [
            "2026-02-03 31.5 DD ACME WATER LEEDS", "2026-02-03 9.99 VIS NETFLIX.COM AMSTERDAM",
            "2026-02-05 -1500 CR WAGES ACME LTD",
        ])
        #expect(statement.transactions.first?.type == .directDebit)
    }

    @Test func readsUSSectionsWithNoSigns() throws {
        let statement = try read([page { page in
            page.write("January 14, 2026 through February 13, 2026", x: 40)
            page.write("DEPOSITS AND ADDITIONS", x: 40)
            page.row("DATE", "DESCRIPTION", balance: "AMOUNT")
            page.row("01/30", "Payroll", balance: "$2,000.00")
            page.write("Total Deposits and Additions  $2,000.00", x: 40)
            page.write("ELECTRONIC WITHDRAWALS", x: 40)
            page.row("DATE", "DESCRIPTION", balance: "AMOUNT")
            page.row("01/20", "Acme Power 5551234", balance: "$85.20")
            page.row("02/02", "Acme Internet", balance: "60.00")
        }], country: .unitedStates)
        #expect(statement.doubts.isEmpty)
        #expect(lines(statement) == [
            "2026-01-20 85.2 Acme Power 5551234", "2026-01-30 -2000 Payroll", "2026-02-02 60 Acme Internet",
        ])
    }

    @Test func readsAGhanaianStatementWithTwoDates() throws {
        let statement = try read([page { page in
            page.write("Currency: GHS", x: 40)
            page.row("Trans date", "Value date  Narration", out: "Debit", in: "Credit", balance: "Balance")
            page.row("03-Feb-2026", "04-Feb-2026  SALARY", out: "0.00", in: "2,000.00", balance: "2,000.00")
            page.row("27-Feb-2026", "27-Feb-2026  ACME INTERNET", out: "1,250.00", in: "0.00", balance: "750.00")
        }], country: .ghana)
        #expect(lines(statement) == ["2026-02-03 -2000 SALARY", "2026-02-27 1250 ACME INTERNET"])
    }

    /// A statement that runs over new year prints no year beside its dates.
    @Test func worksOutTheYear() throws {
        let statement = try read([page { page in
            page.write("Statement period 15 December 2025 - 14 January 2026", x: 40)
            page.row("Date", "Description", out: "Money out", in: "Money in", balance: "Balance")
            page.row("20 Dec", "ACME GYM", out: "20.00", balance: "80.00")
            page.row("05 Jan", "ACME FILMS", out: "9.99", balance: "70.01")
        }])
        #expect(lines(statement) == ["2025-12-20 20 ACME GYM", "2026-01-05 9.99 ACME FILMS"])
    }

    @Test func takesTheNameFromTheNextLineWhenNeeded() throws {
        let statement = try read([page { page in
            page.row("Date", "Description", out: "Money out", in: "Money in", balance: "Balance")
            page.row("03/02/2026", "DIRECT DEBIT", out: "20.00", balance: "80.00")
            page.row("", "ACME GYM")
            page.row("13/02/2026", "ACME FILMS", out: "9.99", balance: "70.01")
            page.row("", "On 12 Feb")
        }])
        #expect(lines(statement) == ["2026-02-03 20 DIRECT DEBIT ACME GYM", "2026-02-13 9.99 ACME FILMS"])
    }

    @Test func explainsAPDFWithNoText() {
        let scan = page { $0.drawPicture() }
        #expect(throws: StatementProblem.noText) { try read([scan]) }
    }

    @Test func rejectsAPDFThatIsntAStatement() {
        let letter = page { $0.write("Dear Sam, thank you for your letter of 3 February 2026.", x: 40) }
        #expect(throws: StatementProblem.notAStatement) { try read([letter]) }
    }

    @Test func opensALockedPDFWithItsPassword() throws {
        let locked = page(password: "made-up") { page in
            page.row("Date", "Description", out: "Money out", in: "Money in", balance: "Balance")
            page.row("03/02/2026", "ACME GYM", out: "20.00", balance: "80.00")
            page.row("13/02/2026", "ACME FILMS", out: "9.99", balance: "70.01")
        }
        #expect(throws: StatementProblem.locked) { try StatementReader.files(from: [locked]) }
        #expect(throws: StatementProblem.locked) { try StatementReader.files(from: [locked], password: "wrong") }
        #expect(try read([locked], password: "made-up").transactions.count == 2)
    }

    @Test func rejectsACSVAndAPDFTogether() {
        let pdf = page { page in
            page.row("03/02/2026", "ACME GYM", out: "20.00")
            page.row("13/02/2026", "ACME FILMS", out: "9.99")
        }
        let csv = Data("Date,Description,Amount\n01/02/2026,ACME,-1\n02/02/2026,ACME,-1".utf8)
        #expect(throws: StatementProblem.differentLayouts) { try read([pdf, csv]) }
    }

    // MARK: - Reading

    private func read(
        _ contents: [Data], country: Country = .unitedKingdom, password: String? = nil
    ) throws -> Statement {
        try StatementFinder.statement(
            in: StatementReader.files(from: contents, password: password),
            country: country, calendar: calendar, today: calendar.day("2026-04-01")
        )
    }

    private func lines(_ statement: Statement) -> [String] {
        statement.transactions.map { "\(calendar.text($0.date)) \($0.amountOut) \($0.description)" }
    }

    private func found(in contents: [Data]) throws -> [String] {
        RecurringPayments(transactions: try read(contents).transactions, existing: [], calendar: calendar).items
            .filter { $0.name != "Cafe" }
            .map { item in
                let day = item.paymentDate.map(calendar.text) ?? "-"
                return "\(item.name) \(item.amount) \(item.frequency.map { "\($0)" } ?? "-") \(item.type) \(day)"
            }
    }

    // MARK: - Drawing

    private func page(password: String? = nil, draw: (inout PageWriter) -> Void) -> Data {
        let format = UIGraphicsPDFRendererFormat()
        if let password {
            format.documentInfo = [
                kCGPDFContextUserPassword as String: password, kCGPDFContextOwnerPassword as String: password,
            ]
        }
        let bounds = CGRect(x: 0, y: 0, width: 595, height: 842)
        return UIGraphicsPDFRenderer(bounds: bounds, format: format).pdfData { context in
            context.beginPage()
            var writer = PageWriter()
            draw(&writer)
        }
    }
}

/// Writes a statement line by line, with amounts lined up on the right as banks do.
@MainActor
private struct PageWriter {
    private var y: CGFloat = 60
    private let attributes: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 9)]

    mutating func write(_ text: String, x: CGFloat) {
        text.draw(at: CGPoint(x: x, y: y), withAttributes: attributes)
        y += 14
    }

    mutating func row(_ date: String, _ text: String, out: String = "", in moneyIn: String = "", balance: String = "") {
        for (value, right) in [(out, 400.0), (moneyIn, 470), (balance, 550)] {
            let width = value.size(withAttributes: attributes).width
            value.draw(at: CGPoint(x: right - width, y: y), withAttributes: attributes)
        }
        date.draw(at: CGPoint(x: 40, y: y), withAttributes: attributes)
        write(text, x: 110)
    }

    func drawPicture() {
        UIColor.gray.setFill()
        UIRectFill(CGRect(x: 40, y: 40, width: 200, height: 200))
    }
}
